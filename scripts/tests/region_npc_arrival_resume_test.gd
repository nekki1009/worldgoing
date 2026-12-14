extends SceneTree
## The game is closed right after a team arrived at a Site nobody stands in (2026-12-08). The arrival's commit stores the
## destination as it was bound: its own arrival still listed, effects incomplete. In the running game the bound owner goes
## on in memory and the next save writes it complete; a world loaded again opens that file at the Site's next evaluation,
## was refused REGION_RECOVERY_REQUIRED and stood still for good (found in a 20-day run continued from its day-16 save).
## A new 落草 world: two cadres walk to the neighbouring wild Site; with no save after their arrival the world is loaded
## again from the menu (a player who falls in a fight loads exactly such a save: nothing is saved while one goes on). Checks:
## - the loaded world goes on for more than an hour, past the destination's next evaluation, with no step fault;
## - the destination is bound as a cold owner again, the two cadres stand there in one team, the civilian still one;
## - the teams of the loaded Sites hold whole ids of type int, so person_ids.has(<int>) answers as before the load (they
##   came back from the file as floats: found the same day, by this test's first run);
## - the world saves.
## Output: REGION_NPC_ARRIVAL_RESUME_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const RegionTravelSite = preload("res://scripts/region_lab/region_travel_site.gd")
const Grid = preload("res://scripts/region_lab/region_grid.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")

var checks := 0
var _finished := false
var lab: TerrainLab
var slot: RegionSaveSlot
## The game is closed before its next automatic save: none is written while this is set.
var no_automatic_save := false

func _initialize() -> void:
	create_timer(840.0).timeout.connect(func() -> void: _fail("840-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	push_error("REGION_NPC_ARRIVAL_RESUME_FAIL: %s %s" % [message, str(detail)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_NPC_ARRIVAL_RESUME OK ", checks, ": ", message)
		return true
	return _fail(message, detail)

func _frame() -> bool:
	await process_frame
	if _finished: return false
	if no_automatic_save: lab.site_controller._save_elapsed = 0.0
	lab._process(1.0 / 30.0)
	if no_automatic_save: lab.site_controller._save_elapsed = 0.0
	lab.site_controller.person_actions.settle_after_contacts()
	if not lab.site_controller._original_step_fault.is_empty(): return _fail("a step fault", lab.site_controller._original_step_fault)
	return true

## The Site ids of every Lab under `node` that is a journey's own frame ("travel:<token>").
func _journey_labs(node: Node, into: Array[String]) -> void:
	if node is TerrainLab and node.terrain != null and str(node.terrain.site.get("id", "")).begins_with("travel:"): into.append(str(node.terrain.site.id))
	for child: Node in node.get_children(): _journey_labs(child, into)

func _team_of(where: TerrainLab, person: int) -> Dictionary:
	if where.crowd_site == null or not where.crowd_site.active: return {}
	# Asked as the product asks it (site_militia, site_resident_exodus, site_bandit_rout and others).
	for team: Dictionary in where.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

## "" when every id of every team of `where` is a whole number of type int, as in a world that was never loaded.
func _team_ids_whole(where: TerrainLab) -> String:
	for team: Dictionary in where.crowd_site.teams:
		for field: String in ["slot", "team_id", "formation", "faction", "native_faction", "troop"]:
			if team.has(field) and typeof(team[field]) != TYPE_INT: return "team %s: %s is of type %d" % [str(team.get("team_id")), field, typeof(team[field])]
		for field: String in ["person_ids", "departed_person_ids"]:
			for member: Variant in team.get(field, []):
				if typeof(member) != TYPE_INT: return "team %s: %s holds %s of type %d" % [str(team.get("team_id")), field, str(member), typeof(member)]
	return ""

func _role(where: TerrainLab, person: int) -> String:
	return SiteOffices.body_military_role(where.site_controller.person_actions._person(person, false).get("body"))

## The whole team of `person` in `where` leaves for `target`; asked again while somebody is still busy.
func _send(where: TerrainLab, person: int, target: Vector2i, token: String) -> bool:
	var last: Dictionary = {}
	for attempt: int in range(900):
		var team := _team_of(where, person)
		if team.is_empty(): return _fail("#%d stands in no team" % person)
		var here: Dictionary = slot._coordinate(where.terrain)
		var component: int = RegionTravelSite.start_component(slot, here.site, where.crowd_site.combat_target(person).cell, where.terrain)
		if where._region_point_pending.is_empty() and not where._region_point_consuming and not where._region_point_dispatching:
			last = slot.prepare_npc_region_dispatch(where, "captain:band", int(team.team_id), target, component, [], token)
			if last.get("ok", false):
				var committed: Dictionary = slot.commit_npc_region_dispatch(last)
				return _ok(committed.get("ok", false), "%s left" % token, committed)
		if not await _frame(): return false
	return _fail("%s could not leave" % token, last)

## Why the world stands: the pending events, and what opening `wild` says now.
func _stands(wild: Vector2i, wild_id: String) -> void:
	var now := float(slot.control.logical_game_seconds)
	for event: Dictionary in slot.region_registry().events:
		if str(event.status) == "pending" and float(event.at) <= now + 60.0: print("REGION_NPC_ARRIVAL_RESUME STANDS event ", JSON.stringify(event).left(300))
	print("REGION_NPC_ARRIVAL_RESUME STANDS now %.4f point %d consuming %s dispatching %s bound %s file %s" % [now, lab._region_point_pending.size(), lab._region_point_consuming, lab._region_point_dispatching,
		slot._region_original_labs.keys(), slot._marker.sites.keys()])
	if not wild_id.is_empty() and not is_instance_valid(slot._region_original_labs.get(wild_id)):
		var opened: Dictionary = slot.open_site(wild, true)
		print("REGION_NPC_ARRIVAL_RESUME STANDS open ok=%s code=%s message=%s" % [str(opened.get("ok")), str(opened.get("code", "")), str(opened.get("message", ""))])

## The world goes on until `done` says so or `seconds` have passed; a clock that stays put for 600 frames or 90 seconds of
## the test's own time is a failure.
func _go_on(seconds: float, wild: Vector2i, wild_id: String, done: Callable) -> bool:
	var from := float(slot.control.logical_game_seconds)
	var moved_at := -1.0
	var still := 0
	var still_since := Time.get_ticks_msec()
	for frame: int in range(40000):
		if not await _frame(): return false
		if float(slot.control.logical_game_seconds) != moved_at:
			moved_at = float(slot.control.logical_game_seconds)
			still = 0
			still_since = Time.get_ticks_msec()
		still += 1
		if still == 600 or Time.get_ticks_msec() - still_since > 90000:
			_stands(wild, wild_id)
			return _fail("the world stands", moved_at - from)
		if done.call() or moved_at - from > seconds: return true
	return _fail("the world is too slow", float(slot.control.logical_game_seconds) - from)

## `before`: the instance id of the scene that is being left (0 for none).
func _open_world(before: int) -> bool:
	lab = null
	for frame: int in range(6000):
		await process_frame
		if _finished: return false
		var scene := current_scene as TerrainLab
		if scene != null and int(scene.get_instance_id()) != before and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
		if before != 0 and not str(RegionEntry.menu_message).is_empty(): break
	if lab == null: return false
	for frame: int in range(5): await process_frame
	# Stepped by _frame alone: one step a frame, so what a step commits is seen before the next one runs.
	lab.set_process(false)
	slot = lab.site_controller.region_slot
	return true

func _run() -> void:
	var start := Vector2i(1170, 13252)
	if not _ok(RegionEntry.request_new_world(start, {}, "到站後續玩", "", RegionData.DEFAULT_MANIFEST, {"mode": "bandit", "name": "老寨"}), "a 落草 world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	if not _ok(await _open_world(0), "the new world opens", RegionEntry.menu_message): return
	# The day's hooks run first (the band's day commits what it decides): none is due again before the game is closed.
	lab.simulation_speed = 4.0
	if not await _go_on(600.0, Vector2i.ZERO, "", func() -> bool: return false): return
	var player := int(lab.controlled_person_id())
	var cadres: Array[int] = []
	for person: Variant in _team_of(lab, player).person_ids:
		if int(person) != player: cadres.append(int(person))
	cadres.sort()
	if not _ok(cadres.size() >= 3, "the player's band has cadres", cadres): return
	var band := int(_team_of(lab, player).faction)
	var trip: Dictionary = lab.crowd_site.detach_to_new_team(cadres[0], band)
	if not _ok(trip.ok and lab.crowd_site.join_team(cadres[1], int(trip.team_id)).ok, "two cadres form a team of their own", trip): return
	if not _ok(lab.crowd_site.native_set_military_role(cadres[1], "civilian").ok and _role(lab, cadres[1]) == "civilian", "one of them is a civilian"): return
	for frame: int in range(10):
		if not await _frame(): return
	var here: Dictionary = slot._coordinate(lab.terrain)
	var wild := Vector2i.ZERO
	for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		var next: Vector2i = here.site + step
		var summary: Dictionary = slot.source.get_site_summary(next.x, next.y)
		if not summary.get("ok", false) or str(summary.get("status", "")) not in ["land", "mixed"]: continue
		if slot._marker.sites.has("%d:%d" % [next.x, next.y]): continue
		wild = next
		break
	if not _ok(wild != Vector2i.ZERO, "a neighbouring land Site nobody has visited: %s" % str(wild)): return
	var wild_id := Grid.site_id(str(slot.pin.atlas_id), wild)
	var wild_key := "%d:%d" % [wild.x, wild.y]
	# As a band that moves its lair does (SiteBanditDay.move_lair): its people go to the new one and stay there.
	var moved: Dictionary = Bandit.move_lair(slot.control.faction_registry, band, wild_id, Vector2i(50, 50), float(slot.control.logical_game_seconds))
	if not _ok(moved.ok and lab.site_controller._commit_diplomacy(moved, "").ok, "the band's lair is there now", moved): return
	lab.simulation_speed = 4.0

	# There, and the game is closed with no save after the arrival.
	no_automatic_save = true
	lab.site_controller._save_elapsed = 0.0
	if not await _send(lab, cadres[0], wild, "wild_out"): return
	if not await _go_on(3600.0, wild, wild_id, func() -> bool: return str(slot.region_registry().parties.get("wild_out", {}).get("phase", "")) in ["entered", ""]): return
	if not _ok(str(slot.region_registry().parties.get("wild_out", {}).get("phase", "")) in ["entered", ""], "wild_out has arrived", slot.region_registry().parties.get("wild_out", {})): return
	var field: TerrainLab = slot._region_original_labs.get(wild_id)
	if not _ok(is_instance_valid(field) and field != lab, "the wild Site is bound as a cold owner", slot._region_original_labs.keys()): return
	if not _ok(_team_of(field, cadres[0]).get("team_id", -1) == _team_of(field, cadres[1]).get("team_id", -2), "the two cadres stand there in one team", _team_of(field, cadres[0])): return
	if not _ok(slot._marker.sites.has(wild_key) and FileAccess.file_exists(slot.folder.path_join(str(slot._marker.sites[wild_key].path))), "it has a saved file of its own"): return
	# 旅途用的 Lab (2026-12-09): the journey's own hidden Lab is let go once its team has entered the destination (every
	# journey left one behind for good). Asked here directly: the world stands still until it is closed.
	if slot.has_method("release_ended_party_labs"):
		slot._party_labs_checked = -INF
		slot.release_ended_party_labs()
	await process_frame
	var journey_labs: Array[String] = []
	_journey_labs(root, journey_labs)
	if not _ok(journey_labs.is_empty() and not is_instance_valid(slot.get_meta(&"region_party_owner_labs", {}).get("wild_out")), "the journey's own Lab is let go once the team has entered", journey_labs): return
	if not _ok(is_instance_valid(slot._region_original_labs.get(wild_id)) and _team_of(field, cadres[0]).get("person_ids", []).size() == 2, "the destination and its two arrivals are as they were"): return
	var arrived_generation := int(slot._marker.generation)
	var arrived_file := str(slot._marker.sites[wild_key].path)
	var arrived_at := float(slot.control.logical_game_seconds)
	# The premise: the newest commit is the arrival's own, which stores the destination as it was bound, its arrival still
	# listed. (A later commit writes it complete, and then a loaded world has nothing to resolve.)
	var stored: Dictionary = slot._load_checked(slot.folder.path_join(arrived_file), wild)
	if not _ok(stored.get("ok", false), "the destination's file reads", stored.get("message", "")): return
	var stored_context: Dictionary = stored.data.site.get("region_snapshot", {}).get("context", {})
	if not _ok(str(stored_context.get("purpose", "")) == "region_dematerialize" and not bool(stored_context.get("effects_complete", true)) and stored_context.get("events", []).size() == 1,
		"no commit followed the arrival's: the destination's file still lists its arrival", JSON.stringify(stored_context).left(600)): return

	# Loaded again from the menu.
	RegionEntry.menu_message = ""
	if not _ok(RegionEntry.request_resume(), "the saved world is asked for again", RegionEntry.menu_message): return
	TerrainArmy.release_contact_source()
	var before := int(lab.get_instance_id())
	change_scene_to_file(SITE)
	await process_frame
	if not _ok(await _open_world(before), "the world is loaded", RegionEntry.menu_message): return
	# (Loading the world writes a commit of its own; the destination's file is still the one the arrival stored.)
	if not _ok(int(slot._marker.generation) >= arrived_generation and str(slot._marker.sites.get(wild_key, {}).get("path", "")) == arrived_file,
		"the newest commit opened, with the destination's file as the arrival stored it", [int(slot._marker.generation), arrived_generation, slot._marker.sites.get(wild_key, {}).get("path", ""), arrived_file]): return
	if not _ok(not slot._region_original_labs.has(wild_id), "the destination is not bound yet", slot._region_original_labs.keys()): return
	# A loaded team answers as a new one does: its ids are whole numbers of type int (they came back from the file as
	# floats, and person_ids.has(<int>) said no all over the product after every load).
	if not _ok(_team_ids_whole(lab) == "" and int(_team_of(lab, int(lab.controlled_person_id())).get("team_id", -1)) > 0, "the loaded Site's teams hold whole ids and the player's team is found",
		[_team_ids_whole(lab), lab.crowd_site.teams]): return
	no_automatic_save = false
	lab.simulation_speed = 4.0
	if not await _go_on(3700.0, wild, wild_id, func() -> bool: return false): return
	if not _ok(float(slot.control.logical_game_seconds) - arrived_at > 3700.0, "more than an hour goes on in the loaded world", float(slot.control.logical_game_seconds) - arrived_at): return
	field = slot._region_original_labs.get(wild_id)
	if not _ok(is_instance_valid(field) and field != lab, "the destination is bound as a cold owner again", slot._region_original_labs.keys()): return
	if not _ok(_team_ids_whole(field) == "", "the destination's teams hold whole ids", _team_ids_whole(field)): return
	var team := _team_of(field, cadres[0])
	if not _ok(not team.is_empty() and int(team.team_id) == int(_team_of(field, cadres[1]).get("team_id", -1)) and int(team.faction) == band, "the two cadres stand there in one team",
		[team, "crowd active", field.crowd_site != null and field.crowd_site.active, "teams", field.crowd_site.teams if field.crowd_site != null else [], "stored crowd", field.terrain.site.has("crowd")]): return
	if not _ok(_role(field, cadres[1]) == "civilian" and _role(field, cadres[0]) != "civilian", "the civilian is still one", [_role(field, cadres[0]), _role(field, cadres[1])]): return
	var saved: Dictionary = {}
	for attempt: int in range(300):
		saved = lab.site_controller._commit_diplomacy({"ok": true, "registry": slot.control.faction_registry}, "")
		if saved.get("ok", false): break
		if not await _frame(): return
	if not _ok(saved.get("ok", false), "the world saves", saved): return
	TerrainArmy.release_contact_source()
	await process_frame
	_finished = true
	print("REGION_NPC_ARRIVAL_RESUME_PASS: ", checks, " checks")
	quit(0)
