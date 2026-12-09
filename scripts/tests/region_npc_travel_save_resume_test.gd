extends SceneTree
## A save made while a team of non-player characters is on the road between two Sites (2026-12-10). The party's clock
## goes on in memory at every step of the world; a region checkpoint writes it again, but the game's own save (the
## automatic one every two minutes, the day's save, the player's) kept the party's older file. A world loaded from such a
## save stood still for good: at every step the party was behind the world clock (UNSETTLED_PARTY). Found in a 60-day run
## continued from its day-59 save, made one game minute after a band's raid had left.
## A new 落草 world: two cadres leave for the neighbouring Site; once they have been on the road for a while (and no
## region checkpoint has written their party since they left) the game saves and is loaded again from the menu. Checks:
## - before the save, the party's file in the newest commit is behind the world clock (the premise);
## - the save writes the party's file at the world clock;
## - the loaded world goes on with no step fault and no standstill, and the two cadres arrive.
## `--patch=<res script>|<file>` for the red run (a region_save_slot.gd whose save_site does not collect the parties fails
## "the save writes the party's file at the world clock").
## Output: REGION_NPC_TRAVEL_SAVE_RESUME_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const RegionTravelSite = preload("res://scripts/region_lab/region_travel_site.gd")
const Grid = preload("res://scripts/region_lab/region_grid.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const TOKEN := "road_out"

var checks := 0
var _finished := false
var lab: TerrainLab
var slot: RegionSaveSlot
## No automatic save is written while this is set (the test saves by itself).
var no_automatic_save := false

func _initialize() -> void:
	create_timer(840.0).timeout.connect(func() -> void: _fail("840-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	push_error("REGION_NPC_TRAVEL_SAVE_RESUME_FAIL: %s %s" % [message, str(detail)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_NPC_TRAVEL_SAVE_RESUME OK ", checks, ": ", message)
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

func _team_of(where: TerrainLab, person: int) -> Dictionary:
	if where.crowd_site == null or not where.crowd_site.active: return {}
	for team: Dictionary in where.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

func _phase() -> String:
	return str(slot.region_registry().parties.get(TOKEN, {}).get("phase", ""))

## The game second of the party as its file in the newest commit stores it (-1 when it cannot be read).
func _file_at() -> float:
	var reference: Dictionary = slot.region_registry().parties.get(TOKEN, {})
	var document: Dictionary = slot._travel_document(str(reference.get("party_path", "")), str(reference.get("party_sha256", "")), {})
	if not document.get("ok", false) or not document.payload.get("party") is String: return -1.0
	var party: Variant = bytes_to_var(Marshalls.base64_to_raw(str(document.payload.party)))
	return float(party.get("upkeep", {}).get("at", -1.0)) if party is Dictionary else -1.0

## The whole team of `person` leaves for `target`; asked again while somebody is still busy.
func _send(person: int, target: Vector2i) -> bool:
	var last: Dictionary = {}
	for attempt: int in range(900):
		var team := _team_of(lab, person)
		if team.is_empty(): return _fail("#%d stands in no team" % person)
		var here: Dictionary = slot._coordinate(lab.terrain)
		var component: int = RegionTravelSite.start_component(slot, here.site, lab.crowd_site.combat_target(person).cell, lab.terrain)
		if lab._region_point_pending.is_empty() and not lab._region_point_consuming and not lab._region_point_dispatching:
			last = slot.prepare_npc_region_dispatch(lab, "captain:band", int(team.team_id), target, component, [], TOKEN)
			if last.get("ok", false):
				var committed: Dictionary = slot.commit_npc_region_dispatch(last)
				return _ok(committed.get("ok", false), "%s left" % TOKEN, committed)
		if not await _frame(): return false
	return _fail("%s could not leave" % TOKEN, last)

## The world goes on until `done` says so or `seconds` have passed; a clock that stays put for 600 frames or 90 seconds of
## the test's own time is a failure.
func _go_on(seconds: float, done: Callable) -> bool:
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
			print("REGION_NPC_TRAVEL_SAVE_RESUME STANDS now %.4f phase %s file at %.4f" % [float(slot.control.logical_game_seconds), _phase(), _file_at()])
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
	# Stepped by _frame alone: one step a frame.
	lab.set_process(false)
	slot = lab.site_controller.region_slot
	return true

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _ok(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _ok(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_NPC_TRAVEL_SAVE_RESUME patched %s with %s" % [pair[0], pair[1]])
	var start := Vector2i(1170, 13252)
	if not _ok(RegionEntry.request_new_world(start, {}, "在途存檔", "", RegionData.DEFAULT_MANIFEST, {"mode": "bandit", "name": "老寨"}), "a 落草 world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	if not _ok(await _open_world(0), "the new world opens", RegionEntry.menu_message): return
	lab.simulation_speed = 4.0
	if not await _go_on(600.0, func() -> bool: return false): return
	var player := int(lab.controlled_person_id())
	var cadres: Array[int] = []
	for person: Variant in _team_of(lab, player).person_ids:
		if int(person) != player: cadres.append(int(person))
	cadres.sort()
	if not _ok(cadres.size() >= 3, "the player's band has cadres", cadres): return
	var band := int(_team_of(lab, player).faction)
	var trip: Dictionary = lab.crowd_site.detach_to_new_team(cadres[0], band)
	if not _ok(trip.ok and lab.crowd_site.join_team(cadres[1], int(trip.team_id)).ok, "two cadres form a team of their own", trip): return
	for frame: int in range(10):
		if not await _frame(): return
	var here: Dictionary = slot._coordinate(lab.terrain)
	var target := Vector2i.ZERO
	for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		var next: Vector2i = here.site + step
		var summary: Dictionary = slot.source.get_site_summary(next.x, next.y)
		if not summary.get("ok", false) or str(summary.get("status", "")) not in ["land", "mixed"]: continue
		if slot._marker.sites.has("%d:%d" % [next.x, next.y]): continue
		target = next
		break
	if not _ok(target != Vector2i.ZERO, "a neighbouring land Site nobody has visited: %s" % str(target)): return
	var target_id := Grid.site_id(str(slot.pin.atlas_id), target)
	# As a band that moves its lair does: its people go to the new one and stay there.
	var moved: Dictionary = Bandit.move_lair(slot.control.faction_registry, band, target_id, Vector2i(50, 50), float(slot.control.logical_game_seconds))
	if not _ok(moved.ok and lab.site_controller._commit_diplomacy(moved, "").ok, "the band's lair is there now", moved): return

	no_automatic_save = true
	lab.site_controller._save_elapsed = 0.0
	if not await _send(cadres[0], target): return
	var left_at := float(slot.control.logical_game_seconds)
	# On the road for a while: the newest commit's file of the party is behind the world clock.
	if not await _go_on(3600.0, func() -> bool: return _phase() != "travelling" or float(slot.control.logical_game_seconds) - left_at >= 90.0 and _file_at() >= 0.0 and _file_at() < float(slot.control.logical_game_seconds) - 30.0): return
	var now := float(slot.control.logical_game_seconds)
	if not _ok(_phase() == "travelling", "the party is still on the road %.1f game seconds after it left" % (now - left_at), _phase()): return
	var before_save := _file_at()
	if not _ok(before_save >= 0.0 and before_save < now - 30.0, "the premise: the newest commit's file of the party is behind the world clock", [before_save, now]): return

	# The game's own save, as the automatic one calls it.
	var saved: Dictionary = {}
	for attempt: int in range(300):
		saved = lab.site_controller.save_to(lab.site_controller.save_path)
		if saved.get("ok", false) or str(saved.get("code", "")) != "BUSY": break
		if not await _frame(): return
	if not _ok(saved.get("ok", false), "the game saves while the party is on the road", saved): return
	var saved_at := float(slot.control.logical_game_seconds)
	if not _ok(_phase() == "travelling" and absf(_file_at() - saved_at) <= 0.0000001, "the save writes the party's file at the world clock", [_file_at(), saved_at]): return
	var saved_generation := int(slot._marker.generation)

	# Loaded again from the menu.
	RegionEntry.menu_message = ""
	if not _ok(RegionEntry.request_resume(), "the saved world is asked for again", RegionEntry.menu_message): return
	TerrainArmy.release_contact_source()
	var before := int(lab.get_instance_id())
	change_scene_to_file(SITE)
	await process_frame
	if not _ok(await _open_world(before), "the world is loaded", RegionEntry.menu_message): return
	if not _ok(int(slot._marker.generation) >= saved_generation and _phase() == "travelling", "the newest commit opened, with the party on the road", [int(slot._marker.generation), saved_generation, _phase()]): return
	lab.simulation_speed = 4.0
	if not await _go_on(3600.0, func() -> bool: return _phase() in ["entered", ""]): return
	if not _ok(float(slot.control.logical_game_seconds) > saved_at and _phase() in ["entered", ""], "the loaded world goes on and the party arrives", [float(slot.control.logical_game_seconds) - saved_at, _phase()]): return
	if not await _go_on(120.0, func() -> bool: return false): return
	TerrainArmy.release_contact_source()
	await process_frame
	_finished = true
	print("REGION_NPC_TRAVEL_SAVE_RESUME_PASS: ", checks, " checks")
	quit(0)
