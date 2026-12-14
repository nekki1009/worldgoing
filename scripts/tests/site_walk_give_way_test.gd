extends SceneTree
## Two timetable walks that meet head on in a one-cell lane: one gives way (SitePersonActions._give_way, 2026-12-12).
## The captain's village stood on a plateau that one cell of ramp joined to its depot below; on day 307 two residents
## walking home met on that ramp, one going down and one going up, and each waited for the other's cell for good. From
## then on nobody crossed: the carriers could not reach the depot, every one of them searched the whole Site once a game
## minute, and a game day took 370-440 s of work-team planning instead of 5.
## Fixture as site_walk_route_kept_test: a new world's crowd Site, two cadres standing apart in their own teams. A wall of
## static_blocked columns six cells wide crosses the map with one open lane through it; one cadre starts west of it and
## walks east, the other starts east and walks west. Checks:
## - both walks begin and both meet in the lane (each is refused his way at least once);
## - the walker with the larger person id steps aside, off the other's way, then walks on;
## - both arrive. At HEAD they stood in the lane for good (fails "the two walkers stand in the lane for good").
## `--case=stuck_ahead` (2026-12-13; the same ramp on day 335: a resident stood at its top waiting for his door's slot,
## which a worker held, and the two behind him could not pass): both start west and walk east, the smaller person id
## ahead; once he is in the lane his destination is walled off (static_blocked), so he waits there for good. Checks: both
## are refused, the one ahead (the smaller id: this is not a head-on meeting) gives way out of the lane, and the one behind
## arrives. At dc2f0764 they stood in and before the lane for good.
## Output: SITE_WALK_GIVE_WAY_PASS on success; quit(1) on any failure or the deadline.
## `--patch=<res script>|<file>` loads a staged copy of a script first.

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const START := Vector2i(1170, 13252)
const LANE := 6

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: _fail("300-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("SITE_WALK_GIVE_WAY_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_WALK_GIVE_WAY OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _team_of(lab: TerrainLab, person: int) -> Dictionary:
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

## A flat open patch, nobody and nothing on or near it: x from origin.x - 7 to origin.x + LANE + 6, y within 2 of origin.y.
func _open_patch(lab: TerrainLab, origin: Vector2i, blocker: Callable) -> bool:
	for y: int in range(origin.y - 3, origin.y + 4):
		for x: int in range(origin.x - 8, origin.x + LANE + 8):
			var cell := Vector2i(x, y)
			if not lab.terrain.contains(cell) or not lab.terrain.is_walkable(cell) or bool(blocker.call(cell)): return false
			if absi(y - origin.y) > 2 or x < origin.x - 7 or x > origin.x + LANE + 6: continue
			for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var next := cell + direction
				if absi(next.y - origin.y) > 2 or next.x > origin.x + LANE + 6: continue
				if not lab.terrain.can_step(cell, next) or not lab.terrain.can_step(next, cell): return false
	return true

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("SITE_WALK_GIVE_WAY patched %s with %s" % [pair[0], pair[1]])
	if not _check(RegionEntry.request_new_world(START, {}, "讓路世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "found", "name": "甲國"}), "a world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	for _frame: int in range(900):
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if not _check(lab != null, "the new world opens", RegionEntry.menu_message): return
	for _frame: int in range(5): await process_frame
	var controller: SiteController = lab.site_controller
	var actions: RefCounted = controller.person_actions
	var player := int(lab.controlled_person_id())
	var defenders: Dictionary = _team_of(lab, player)
	var cadres: Array[int] = []
	for person: Variant in defenders.person_ids:
		if int(person) != player: cadres.append(int(person))
	cadres.sort()
	if not _check(cadres.size() >= 2, "the player has two cadres", defenders.person_ids): return
	var west := cadres[0]
	var east := cadres[1]
	var stuck_ahead := OS.get_cmdline_user_args().has("--case=stuck_ahead")

	# An open patch near the player's people, nobody on or beside it.
	var none: Array[Dictionary] = []
	var blocker: Callable = actions.prison_route_blocker([west, east], none, true)
	var home: Vector2i = actions._person(player, false).cell
	var origin := Vector2i(-1, -1)
	var tried := 0
	for y: int in range(3, lab.terrain.size.y - 3):
		for x: int in range(8, lab.terrain.size.x - LANE - 8):
			var candidate := Vector2i(x, y)
			if origin.x >= 0 and candidate.distance_squared_to(home) >= origin.distance_squared_to(home): continue
			if candidate.distance_squared_to(home) < 36: continue
			tried += 1
			if _open_patch(lab, candidate, blocker): origin = candidate
	if not _check(origin.x >= 0, "an open flat patch for the lane", [home, lab.terrain.size, tried]): return

	# The wall: columns origin.x .. origin.x + LANE - 1 closed over the whole map but for the lane's row.
	if lab.terrain.static_blocked.is_empty(): lab.terrain.static_blocked.resize(lab.terrain.size.x * lab.terrain.size.y)
	for x: int in range(origin.x, origin.x + LANE):
		for y: int in range(lab.terrain.size.y):
			if y != origin.y: lab.terrain.static_blocked[lab.terrain.index(Vector2i(x, y))] = 1
	var lane: Array[Vector2i] = []
	for x: int in range(origin.x, origin.x + LANE): lane.append(Vector2i(x, origin.y))

	# Both cadres placed on the lane's row, one on each side, and sent to the other side.
	# Eight steps from each end of the lane, so both enter it at once, and away from each other's way at the start, so
	# each sets out on the careful route he then keeps (the route through the cells beside people is searched at every
	# cell, and a walker searching the whole way waits outside the lane while the other is in it).
	var starts := {west: Vector2i(origin.x - 6, origin.y - 2), east: Vector2i(origin.x + LANE + 5, origin.y - 2)}
	var goals := {west: Vector2i(origin.x + LANE + 5, origin.y + 2), east: Vector2i(origin.x - 6, origin.y + 2)}
	if stuck_ahead:
		# Both west of the lane, the one behind a step further from it; the one ahead's end is walled off once he is in it.
		starts = {west: Vector2i(origin.x - 6, origin.y - 2), east: Vector2i(origin.x - 7, origin.y + 2)}
		goals = {west: Vector2i(origin.x + LANE + 4, origin.y - 2), east: Vector2i(origin.x + LANE + 5, origin.y + 2)}
	var walled := false
	# Placed first, then each stands apart in his own team, whose place is then where he stands (a team member placed
	# away from his team's place walks back to it).
	for walker: int in [west, east]:
		var index := int(lab.crowd_site.crowd.soldier_index(walker))
		var cell: Vector2i = starts[walker]
		if not _check(lab.crowd_site.set_soldier_fields(index, {"px": float(cell.x) + 0.5, "py": float(cell.y) + 0.5}), "cadre %d is placed at %s" % [walker, cell]): return
		var apart: Dictionary = lab.crowd_site.detach_to_new_team(walker, int(defenders.faction))
		if not _check(apart.ok, "cadre %d stands apart in his own team" % walker, apart): return
	for _frame: int in range(3): await process_frame
	for walker: int in [west, east]:
		if not _check(Vector2i(actions._person(walker, false).cell) == starts[walker], "cadre %d stands at %s" % [walker, starts[walker]], actions._person(walker, false).cell): return
	for walker: int in [west, east]:
		var begun: Dictionary = actions.begin_cart_walk(walker, goals[walker], player)
		if not _check(begun.ok, "cadre %d's walk to %s begins" % [walker, goals[walker]], begun): return

	lab.simulation_speed = 1.0
	var arrived := {}
	var refused := {}
	var aside := {}
	var stuck := 0
	var trail: Array = []
	for frame: int in range(9000):
		await process_frame
		if _finished: return
		lab._reset_action_elapsed_input()
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		var ahead: Vector2i = actions._person(west, false).cell
		if stuck_ahead and not walled and ahead.y == origin.y and ahead.x >= origin.x + 2 and ahead.x < origin.x + LANE:
			lab.terrain.static_blocked[lab.terrain.index(goals[west])] = 1
			walled = true
			trail.append("walled %s@%d" % [str(goals[west]), frame])
		var both_waiting := true
		var notes: Array = []
		for walker: int in [west, east]:
			var now: Dictionary = actions._person(walker, false)
			var job: Dictionary = actions._jobs.get(str(walker), {})
			if Vector2i(now.cell) == goals[walker]: arrived[walker] = frame
			if str(job.get("paused", "")) == "WAIT_OCCUPANCY": refused[walker] = true
			if job.has("aside"): aside[walker] = lab.terrain.cell_from_index(int(job.aside))
			if arrived.has(walker) or bool(now.moving) or str(job.get("paused", "")) != "WAIT_OCCUPANCY": both_waiting = false
			notes.append("%d:%s %s%s" % [walker, str(now.cell), str(job.get("paused", "-")), " aside" if job.has("aside") else ""])
		var note := " | ".join(notes)
		if trail.is_empty() or str(trail.back()).get_slice("@", 0) != note: trail.append("%s@%d" % [note, frame])
		stuck = stuck + 1 if both_waiting else 0
		if arrived.size() == 2 or stuck_ahead and arrived.has(east): break
		if stuck >= 300:
			_fail("the two walkers stand in the lane for good", {"lane": [lane[0], lane.back()], "trail": trail.slice(maxi(0, trail.size() - 12))})
			return
	if not _check(refused.has(west) and refused.has(east), "both walkers met: each was refused his way at least once", {"refused": refused.keys(), "trail": trail.slice(0, 30)}): return
	if stuck_ahead:
		if not _check(walled, "the one ahead's end was walled off while he was in the lane", trail.slice(0, 30)): return
		if not _check(aside.has(west) and not aside.has(east), "the one ahead (the smaller person id) gave way", {"aside": aside, "trail": trail.slice(0, 30)}): return
		if not _check(not lane.has(aside[west]), "he stepped out of the lane", aside[west]): return
		if not _check(arrived.has(east) and not arrived.has(west), "the one behind arrives; the one ahead still waits for his walled-off end", {"arrived": arrived, "trail": trail.slice(maxi(0, trail.size() - 20))}): return
		_finished = true
		print("SITE_WALK_GIVE_WAY_PASS: ", checks, " checks (stuck_ahead); the one behind arrived at frame %d, the one ahead stepped aside to %s" % [int(arrived[east]), aside[west]])
		quit(0)
		return
	if not _check(aside.has(east) and not aside.has(west), "the larger person id gave way", {"aside": aside, "trail": trail.slice(0, 30)}): return
	var stepped: Vector2i = aside[east]
	if not _check(not lane.has(stepped), "he stepped aside out of the lane", stepped): return
	if not _check(arrived.size() == 2, "both arrive", {"arrived": arrived, "trail": trail.slice(maxi(0, trail.size() - 20))}): return
	_finished = true
	print("SITE_WALK_GIVE_WAY_PASS: ", checks, " checks; west arrived at frame %d, east at frame %d, east stepped aside to %s" % [int(arrived[west]), int(arrived[east]), stepped])
	quit(0)
