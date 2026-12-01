extends SceneTree
## An NPC party reaches a settlement nobody has opened while the people of the player's own settlement have field work
## (found 2026-12-01: a village head's world stood still for good on day 11, when a band's raid party reached such a
## settlement). The arrival's joint publication captures the active Site too, inside that Site's own open Region point;
## the point's unfinished endpoint keeps the step's checked prefixes, and a work team's entries there hold that step's
## own occupancy lambda, which no owner snapshot can hold: the capture was refused UNBOUND_REGION_REFERENCE, nothing
## closed the point, and the arrival was tried again on every frame. RegionSaveSlot.prepare_npc_region_arrival now
## closes the active Site's point on that refusal too, as it does for INVALID_FIRE_BARRIER, and publishes again.
## A small generated scenario world (6 settlements, 3 bands, 1 town) is born for a settlement head (選現成人物), whose
## households work their fields. One of his settlement's own teams is sent to the nearest other settlement Site. Checks:
## - his settlement's work team holds jobs before the team leaves, and on the way (the team sent is one that does
##   not work);
## - the party enters the other Site and the world's clock keeps moving (a clock that stands five minutes fails);
## - ten more game minutes pass after the arrival;
## - with `-- --replay-trace` (the manifest passes it): the refused capture was really met on the way.
## `-- --patch=<res script>|<file>` runs that script with the source of <file> in this process only (nothing is
## written): with RegionSaveSlot as it was before the fix the test fails, the world standing still.
## Output: REGION_NPC_ARRIVAL_WORK_POINT_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const ScenarioPeople = preload("res://scripts/main_menu/scenario_people.gd")
const Generator = preload("res://scripts/scenarios/demo_a_generator.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const Settlement = preload("res://scripts/terrain_lab/site_settlement.gd")
const OwnerSnapshot = preload("res://scripts/terrain_lab/site_region_owner_snapshot.gd")

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(1700.0).timeout.connect(func() -> void: _fail("1700-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	push_error("REGION_NPC_ARRIVAL_WORK_POINT_FAIL: %s %s" % [message, str(detail)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_NPC_ARRIVAL_WORK_POINT OK ", checks, ": ", message)
		return true
	return _fail(message, detail)

## The people the Site's work team holds a job for (a household on its field; they stay listed while they rest).
func _workers(lab: TerrainLab) -> Array:
	return lab.site_controller.work_team.active_ids()

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _ok(patched != null and not candidate.is_empty(), "the patch is read: %s" % argument): return
		patched.source_code = candidate
		if not _ok(patched.reload(true) == OK, "the patched script compiles"): return
	var folder := "user://arrival_work_point_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if not _ok(DirAccess.make_dir_recursive_absolute(folder.path_join("demo_a")) == OK, "scratch folder"): return
	var natural := RegionData.new()
	if not _ok(bool(natural.load_manifest(RegionData.DEFAULT_MANIFEST).ok), "the Taiwan source loads"): return
	var built: Dictionary = Generator.generate(natural, folder.path_join("demo_a"), "demo_a.json", 6, 3, 1, 20261122)
	if not _ok(built.get("ok", false), "the generator builds a small world", built): return
	var listed := ScenarioPeople.people(str(built.path))
	if not _ok(listed.get("ok", false), "the package's people are read", listed): return
	var person: Dictionary = {}
	for wanted: String in ["head", "leader"]:
		for row: Dictionary in listed.people:
			if person.is_empty() and str(row.role) == wanted: person = row
	if not _ok(not person.is_empty(), "a settlement head is listed"): return
	var record := {"free_points": false, "template": "", "scenario": {"id": "arrival_work_point", "version": 1}}
	if not _ok(RegionEntry.request_new_world(person.site, {"name": str(person.name)}, "到站測試", "", str(built.path), {"mode": "neutral"}, {"surname": str(person.name).left(1)}, record, [], {"name": str(person.name)}),
		"a new world as %s of %s is requested" % [str(person.name), str(person.site)], RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	var open_deadline := Time.get_ticks_msec() + 900000
	while Time.get_ticks_msec() < open_deadline:
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
		if not str(RegionEntry.menu_message).is_empty():
			_fail("the world was refused", RegionEntry.menu_message)
			return
	if not _ok(lab != null, "the world is born and opens"): return
	for _frame: int in range(5): await process_frame
	var controller: SiteController = lab.site_controller
	var slot: RegionSaveSlot = controller.region_slot
	var here := str(lab.terrain.site.id)
	var player := int(lab.controlled_person_id())
	var home: Dictionary = Settlement.record(lab.terrain)
	if not _ok(not home.is_empty() and not lab.terrain.site.get("households", {}).is_empty(), "he stands in his settlement, which has households", home.keys()): return
	# Where it goes: the nearest other settlement Site (nobody has opened any of them).
	var target := ""
	for site: Variant in slot._marker.sites:
		var parts: PackedStringArray = str(site).split(":")
		if parts.size() != 2: continue
		var at := Vector2i(int(parts[0]), int(parts[1]))
		var id := "%s:%d:%d" % [str(slot.pin.atlas_id), at.x, at.y]
		if id == here or slot._region_original_labs.has(id): continue
		var loaded: Dictionary = slot._load_checked(slot.folder.path_join(str(slot._marker.sites[site].path)), at)
		if not loaded.ok or Settlement.record(loaded.data).is_empty(): continue
		if target.is_empty() or Bandit.site_distance(here, id) < Bandit.site_distance(here, target): target = id
	if not _ok(not target.is_empty() and Bandit.site_distance(here, target) >= 1, "it will go to %s" % target): return
	var target_parts: PackedStringArray = target.split(":")
	var goal := Vector2i(int(target_parts[target_parts.size() - 2]), int(target_parts[target_parts.size() - 1]))

	# The households go to work: time runs until the settlement's work team holds jobs.
	lab.simulation_speed = 16.0
	var began := float(slot.control.logical_game_seconds)
	var working := false
	for frame: int in range(200000):
		await process_frame
		if _finished: return
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			_fail("a frame fault before the work began", controller._original_step_fault)
			return
		if not _workers(lab).is_empty() and frame >= 30:
			working = true
			break
		if float(slot.control.logical_game_seconds) - began > 86400.0: break
	if not _ok(working, "the settlement's work team holds jobs for %d people after %.1f game hours" % [_workers(lab).size(), (float(slot.control.logical_game_seconds) - began) / 3600.0], lab.terrain.site.get("minute")): return
	# The team that travels: a team of the settlement's owner with at least two people, none of them the player or a
	# worker (the workers stay: their jobs are what this test is about); the smallest such team.
	var workers := _workers(lab)
	var sent_team := -1
	var sent_size := 0
	for team: Dictionary in lab.crowd_site.teams:
		if bool(team.get("departed", false)) or bool(team.get("solo", false)) or int(team.get("faction", -1)) != int(home.get("owner_faction", -2)): continue
		var members: Array = team.get("person_ids", [])
		if members.has(player) or members.size() < 2 or sent_team >= 0 and members.size() >= sent_size: continue
		var works := false
		for member: Variant in members: works = works or workers.has(int(member))
		if works: continue
		sent_team = int(team.team_id)
		sent_size = members.size()
	if not _ok(sent_team >= 0, "a team of the settlement's owner that does not work can be sent (%d people)" % sent_size, lab.crowd_site.teams.size()): return

	var token := "arrival_work_point"
	var here_at: Dictionary = slot._coordinate(lab.terrain)
	var dispatched: Dictionary = {}
	for attempt: int in range(31):
		var captain := int(controller.team_captain_of_team(sent_team))
		var body: Dictionary = lab.crowd_site.combat_target(captain) if captain > 0 else {}
		if not body.is_empty():
			var component: int = RegionTravelSite.start_component(slot, here_at.site, body.cell, lab.terrain)
			dispatched = slot.prepare_npc_region_dispatch(lab, "captain:trade", sent_team, goal, component, [], token)
			if dispatched.get("ok", false): dispatched = slot.commit_npc_region_dispatch(dispatched)
			if dispatched.get("ok", false): break
		for _frame: int in range(60):
			await process_frame
			if _finished: return
			lab._process(1.0 / 30.0)
			controller.person_actions.settle_after_contacts()
	if not _ok(dispatched.get("ok", false), "the team of %d leaves for %s" % [sent_size, target], dispatched): return

	# On the road and in: the clock must keep moving. Before the fix it stood for good, every frame trying the arrival
	# again (a frame took seconds). The arrival itself may hold the clock for a while (the other Site catches up and
	# binds), so only five minutes of real time without a moving clock count as standing still.
	var started_clock := float(slot.control.logical_game_seconds)
	var last_clock := started_clock
	var last_moved := Time.get_ticks_msec()
	var work_seen := 0
	var frames := 0
	var entered := false
	var arrival_deadline := Time.get_ticks_msec() + 1200000
	while Time.get_ticks_msec() < arrival_deadline:
		await process_frame
		if _finished: return
		frames += 1
		var frame_began := Time.get_ticks_msec()
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		if Time.get_ticks_msec() - frame_began > 2000:
			print("REGION_NPC_ARRIVAL_WORK_POINT frame %d took %d ms at %.3f game hours; message %s" % [frames, Time.get_ticks_msec() - frame_began, (float(slot.control.logical_game_seconds) - started_clock) / 3600.0, str(controller.message.text) if controller.message != null else ""])
		if not controller._original_step_fault.is_empty():
			_fail("a frame fault on the way", controller._original_step_fault)
			return
		if not _workers(lab).is_empty(): work_seen += 1
		if str(slot.region_registry().parties.get(token, {}).get("phase", "")) == "entered":
			entered = true
			break
		var clock := float(slot.control.logical_game_seconds)
		if clock > last_clock:
			last_clock = clock
			last_moved = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - last_moved > 300000:
			_fail("the world stands still %.3f game hours after the team left" % ((clock - started_clock) / 3600.0), str(controller.message.text) if controller.message != null else "")
			return
	if not _ok(entered, "the party entered %s after %.2f game hours" % [target, (float(slot.control.logical_game_seconds) - started_clock) / 3600.0], slot.region_registry().parties.get(token, {}).get("phase", "")): return
	if not _ok(work_seen > 0, "the settlement's work team held jobs on the way (%d of %d frames)" % [work_seen, frames]): return
	# The world goes on after the arrival.
	var after := float(slot.control.logical_game_seconds)
	var after_deadline := Time.get_ticks_msec() + 300000
	while Time.get_ticks_msec() < after_deadline and float(slot.control.logical_game_seconds) - after < 600.0:
		await process_frame
		if _finished: return
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			_fail("a frame fault after the arrival", controller._original_step_fault)
			return
	if not _ok(float(slot.control.logical_game_seconds) - after >= 600.0, "ten more game minutes pass after the arrival", float(slot.control.logical_game_seconds) - after): return
	if "--replay-trace" in OS.get_cmdline_user_args():
		if not _ok(bool(OwnerSnapshot._unbound_traced), "the capture of the active Site was refused once on the way (the case this test is for), and the arrival went through"): return
	else:
		print("REGION_NPC_ARRIVAL_WORK_POINT note: run with -- --replay-trace to check that the refused capture was met")
	_finished = true
	TerrainArmy.release_contact_source()
	await process_frame
	print("REGION_NPC_ARRIVAL_WORK_POINT_PASS: ", checks, " checks")
	quit(0)
