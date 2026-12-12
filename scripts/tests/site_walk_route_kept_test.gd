extends SceneTree
## Timetable walks (a resident walking home, a team member walking to his cart) follow the route their last search found
## and search again only when they must (SitePersonActions._job_walk_route, 2026-12-12): every half-second check searched
## the whole way again before, ~15 ms a cell on a 70-cell walk home. Fixture as site_resident_home_crowd_test: a new
## world's crowd Site, a cadre standing apart in his own team. Checks:
## - begin_cart_walk searches once and keeps that route from the walker's cell; a route of the second try (through the
##   cells beside people) is never kept;
## - with the walker at the kept route's first cell, the rest of it comes back with no search; standing elsewhere, sent
##   somewhere else, or with his next cell walled off (static_blocked), he searches again, and the new route keeps off
##   the wall;
## - on the running Site he walks the whole way to the cell with a third as many searches as cells at most (two or three
##   on a 14-cell walk), where he searched once a cell.
## Output: SITE_WALK_ROUTE_KEPT_PASS on success; quit(1) on any failure or the deadline.
## `--patch=<res script>|<file>` loads a staged copy of a script first (the red run: HEAD's site_person_actions.gd has no
## kept route).

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const START := Vector2i(1170, 13252)

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: _fail("300-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("SITE_WALK_ROUTE_KEPT_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_WALK_ROUTE_KEPT OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _team_of(lab: TerrainLab, person: int) -> Dictionary:
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("SITE_WALK_ROUTE_KEPT patched %s with %s" % [pair[0], pair[1]])
	if not _check(RegionEntry.request_new_world(START, {}, "路線沿用世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "found", "name": "甲國"}), "a world is requested", RegionEntry.menu_message): return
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
	if not _check("walk_route_searches" in actions and actions.has_method("_job_walk_route"), "route searches are counted and a walk keeps its route"): return
	var player := int(lab.controlled_person_id())
	var defenders: Dictionary = _team_of(lab, player)
	var walker := -1
	for person: Variant in defenders.person_ids:
		if int(person) != player and (walker < 0 or int(person) < walker): walker = int(person)
	if not _check(walker > 0, "the player has a cadre", defenders.person_ids): return
	var apart: Dictionary = lab.crowd_site.detach_to_new_team(walker, int(defenders.faction))
	if not _check(apart.ok, "the cadre stands apart in his own team", apart): return
	for _frame: int in range(3): await process_frame
	var person: Dictionary = actions._person(walker, false)
	var from: Vector2i = person.cell

	# A destination 12 to 30 cells of walking away.
	var destination := Vector2i(-1, -1)
	var length := 0
	for radius: int in range(10, 24):
		for offset: Vector2i in [Vector2i(radius, 0), Vector2i(-radius, 0), Vector2i(0, radius), Vector2i(0, -radius), Vector2i(radius, radius), Vector2i(-radius, -radius)]:
			var candidate: Vector2i = from + offset
			if not lab.terrain.contains(candidate) or not lab.terrain.is_walkable(candidate): continue
			var route: Array[Vector2i] = actions.walk_route(person, candidate)
			if route.size() >= 12 and route.size() <= 30:
				destination = candidate
				length = route.size()
				break
		if length > 0: break
	if not _check(length > 0, "a destination 12 to 30 cells away", from): return

	# The kept route, asked directly.
	var searches := int(actions.walk_route_searches)
	var job := {}
	var first: Array[Vector2i] = actions._job_walk_route(job, person, destination)
	if not _check(int(actions.walk_route_searches) == searches + 1 and first.size() == length and first.back() == destination, "a walk without a kept route searches", [first.size(), length]): return
	actions._keep_walk_route(job, from, first, false)
	if not _check(job.get("walk_route") is Array and Vector2i(job.walk_route[0]) == from and job.walk_route.size() == length + 1, "the route is kept from the walker's cell", job.get("walk_route")): return
	var squeezed := {}
	actions._keep_walk_route(squeezed, from, first, true)
	if not _check(not squeezed.has("walk_route"), "a route through the cells beside people (the second try) is not kept: such walks search at every cell"): return
	var at_next := person.duplicate()
	at_next["cell"] = first[0]
	var stored: Array = job.walk_route.duplicate()
	actions._keep_walk_route(job, first[0], first.slice(1), false)
	searches = int(actions.walk_route_searches)
	var rest: Array[Vector2i] = actions._job_walk_route(job, at_next, destination)
	var expected: Array[Vector2i] = []
	expected.assign(stored.slice(2))
	if not _check(int(actions.walk_route_searches) == searches and rest == expected, "one cell on, the rest of the kept route comes back with no search", [rest.size(), expected.size()]): return
	if not _check(not job.has("walk_route"), "a route handed out is no longer kept until its step is ordered"): return
	actions._keep_walk_route(job, first[0], first.slice(1), false)
	var elsewhere := person.duplicate()
	elsewhere["cell"] = from
	var again: Array[Vector2i] = actions._job_walk_route(job, elsewhere, destination)
	if not _check(int(actions.walk_route_searches) == searches + 1 and again.size() == length, "a walker not where his last step took him searches again", again.size()): return
	actions._keep_walk_route(job, from, first, false)
	var other_place: Vector2i = first[first.size() - 2]
	var other: Array[Vector2i] = actions._job_walk_route(job, person, other_place)
	if not _check(int(actions.walk_route_searches) == searches + 2 and not other.is_empty() and other.back() == other_place, "sent somewhere else he searches again", other.size()): return

	# The next cell walled off: he searches again, around it.
	actions._keep_walk_route(job, from, first, false)
	var wall: Vector2i = first[0]
	var restore_blocked := lab.terrain.static_blocked.is_empty()
	if restore_blocked: lab.terrain.static_blocked.resize(lab.terrain.size.x * lab.terrain.size.y)
	var was: int = lab.terrain.static_blocked[lab.terrain.index(wall)]
	lab.terrain.static_blocked[lab.terrain.index(wall)] = 1
	var around: Array[Vector2i] = actions._job_walk_route(job, person, destination)
	lab.terrain.static_blocked[lab.terrain.index(wall)] = was
	if restore_blocked: lab.terrain.static_blocked.clear()
	if not _check(int(actions.walk_route_searches) == searches + 3 and not around.is_empty() and not around.has(wall) and around.back() == destination, "with his next cell walled off he searches again and keeps off the wall", [wall, around.size()]): return

	# The real walk on the running Site.
	searches = int(actions.walk_route_searches)
	var begun: Dictionary = actions.begin_cart_walk(walker, destination, player)
	if not _check(begun.ok and int(actions.walk_route_searches) == searches + 1, "the walk begins with one search", begun): return
	var live: Dictionary = actions._jobs.get(str(walker), {})
	if not _check(live.get("walk_route") is Array and Vector2i(live.walk_route[0]) == from, "and keeps that route from his cell", live.get("walk_route")): return
	# At x1, a thirtieth of a second a frame: a walker whose walk has ended goes back to his team's place within the same
	# frame at x16, and the frame that saw him arrive was then missed.
	lab.simulation_speed = 1.0
	var arrived := false
	var trail: Array = []
	for frame: int in range(9000):
		await process_frame
		if _finished: return
		lab._reset_action_elapsed_input()
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		var now: Dictionary = actions._person(walker, false)
		var state: Dictionary = actions._jobs.get(str(walker), {})
		var note := "%s %s %s %s" % [str(now.cell), str(state.get("paused", "-")), str(state.get("reason", "-")), str(actions.walk_route_searches - searches)]
		if trail.is_empty() or str(trail.back()).get_slice("@", 0) != note: trail.append("%s@%d" % [note, frame])
		if now.cell == destination:
			arrived = true
			break
		if state.is_empty() and trail.size() > 40: break
	var used := int(actions.walk_route_searches) - searches
	var end: Dictionary = actions._person(walker, false)
	var job_end: Dictionary = actions._jobs.get(str(walker), {})
	if not _check(arrived, "he arrives", {"from": from, "to": destination, "at": end.get("cell"), "moving": end.get("moving"), "searches": used,
		"job": {"kind": job_end.get("kind"), "paused": job_end.get("paused"), "cancelled": job_end.get("cancelled"), "reason": job_end.get("reason"), "kept": job_end.get("walk_route")},
		"busy": actions.is_busy(walker), "trail": trail.slice(0, 40)}): return
	# One search to begin; another wherever somebody passing stood on his next cell. A third of the cells at most.
	if not _check(used * 3 <= length, "%d cells with %d searches (one a cell before)" % [length, used], used): return
	_finished = true
	print("SITE_WALK_ROUTE_KEPT_PASS: ", checks, " checks; a walk of %d cells took %d route searches" % [length, used])
	quit(0)
