extends SceneTree
## SitePersonActions.prison_route_blocker gives every cell the same answer as prison_blocked, and a route search the same
## route, in a real town: a 選現成人物 captain birth of demo A (`--role=`, `--index=`, default captain 0) run at x16; every
## `--every=` game minutes (default 60) for `--hours=` hours (default 3) each housed resident is checked over the whole
## Site (ignoring himself, and ignoring nobody), and his route home and to three fixed far cells is searched both ways.
## The memo reads the vehicles' claimed cells, the crowd's occupancy mask and the crowd-owned teams once per search
## (2026-11-29: a town's housing return read them again for each of ~1,000 searched cells).
## The work team's search test (SiteWorkTeam._search_occupied: one work selection or travel route) is checked the same
## way for the first workers against the per-step `occupied` test: every cell, the routes to the far cells, and the
## zone choice (SiteRuntime.choose_task) each worker would make.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const ScenarioPeople = preload("res://scripts/main_menu/scenario_people.gd")
const PACKAGE := "res://assets/scenarios/demo_a/demo_a.json"
const RESIDENTS_A_CHECK := 4

var _checks := 0
var _cells := 0
var _routes := 0
var _found := 0
var _workers := 0
var _choices := 0
var _plain_usec := 0
var _memo_usec := 0
var _failed := false

func _arg(name: String, fallback: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--" + name + "="): return argument.get_slice("=", 1)
	return fallback

func _initialize() -> void:
	create_timer(1500.0).timeout.connect(func() -> void: print("ROUTE_BLOCKER_PARITY_FAIL deadline"); quit(1))
	_run.call_deferred()

func _fail(message: String) -> void:
	if not _failed: push_error("ROUTE_BLOCKER_PARITY_FAIL: " + message)
	_failed = true

func _compare(lab: TerrainLab, when: String) -> void:
	var actions: RefCounted = lab.site_controller.person_actions
	var terrain: TerrainData = lab.terrain
	var ids: Array = terrain.site.get("housing", {}).keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	var far: Array[Vector2i] = [Vector2i(2, 2), Vector2i(terrain.size.x - 3, terrain.size.y / 2), Vector2i(terrain.size.x / 2, terrain.size.y - 3)]
	for key: String in ids.slice(0, RESIDENTS_A_CHECK):
		var identity := int(key)
		var person: Dictionary = actions._person(identity, false)
		if person.is_empty(): continue
		_checks += 1
		for ignored: Array in [[identity], []]:
			var blocker: Callable = actions.prison_route_blocker(ignored)
			for y: int in range(terrain.size.y):
				for x: int in range(terrain.size.x):
					var cell := Vector2i(x, y)
					var expected: bool = actions.prison_blocked(cell, ignored)
					_cells += 1
					if bool(blocker.call(cell)) != expected:
						_fail("%s person %d ignoring %s: cell %s blocked %s, route blocker %s" % [when, identity, str(ignored), str(cell), str(expected), str(not expected)])
						return
		var home: Vector2i = terrain.cell_from_index(int(terrain.site.housing[key].cell))
		for goal: Vector2i in [home] + far:
			var old: Array[Vector2i] = terrain.path_between(person.cell, goal, func(cell: Vector2i) -> bool: return actions.prison_blocked(cell, [identity]))
			var new: Array[Vector2i] = terrain.path_between(person.cell, goal, actions.prison_route_blocker([identity]))
			_routes += 1
			if not old.is_empty(): _found += 1
			if old != new:
				_fail("%s person %d from %s to %s: route %d cells, route blocker %d cells" % [when, identity, str(person.cell), str(goal), old.size(), new.size()])
				return
	_compare_workers(lab, when)

func _compare_workers(lab: TerrainLab, when: String) -> void:
	var terrain: TerrainData = lab.terrain
	var far: Array[Vector2i] = [Vector2i(2, 2), Vector2i(terrain.size.x - 3, terrain.size.y / 2), Vector2i(terrain.size.x / 2, terrain.size.y - 3)]
	var wt: RefCounted = lab.site_controller.work_team
	for identity: int in wt.active_ids().slice(0, RESIDENTS_A_CHECK):
		var worker: Dictionary = wt._person(identity)
		if worker.is_empty(): continue
		_workers += 1
		var team: Variant = worker.owner
		var index := int(worker.unit)
		var threats := {}
		var occupied := func(cell: Vector2i) -> bool: return wt._occupied(cell, team, index) or bool(lab._fatigue_threat(cell, team.faction_id, team, index, threats))
		var searched: Callable = wt._search_occupied(team, index, threats)
		for y: int in range(terrain.size.y):
			for x: int in range(terrain.size.x):
				var cell := Vector2i(x, y)
				_cells += 1
				if bool(occupied.call(cell)) != bool(searched.call(cell)):
					_fail("%s worker %d: cell %s occupied %s, search %s" % [when, identity, str(cell), str(occupied.call(cell)), str(searched.call(cell))])
					return
		for goal: Vector2i in far:
			var old: Array[Vector2i] = terrain.path_between(worker.cell, goal, occupied)
			var new: Array[Vector2i] = terrain.path_between(worker.cell, goal, wt._search_occupied(team, index, threats))
			_routes += 1
			if not old.is_empty(): _found += 1
			if old != new:
				_fail("%s worker %d from %s to %s: route %d cells, search %d cells" % [when, identity, str(worker.cell), str(goal), old.size(), new.size()])
				return
		var task: Dictionary = worker.row.get("work_task", {}).duplicate(true)
		var claims: Dictionary = wt.reserved_targets(identity)
		var first: Dictionary = SiteRuntime.choose_task(terrain, worker.cell, occupied, task.duplicate(true), worker.row.cargo, claims, int(team.faction_id))
		var second: Dictionary = SiteRuntime.choose_task(terrain, worker.cell, wt._search_occupied(team, index, threats), task.duplicate(true), worker.row.cargo, claims, int(team.faction_id))
		_choices += 1
		if JSON.stringify(first) != JSON.stringify(second):
			_fail("%s worker %d chooses %s, with the search %s" % [when, identity, JSON.stringify(first), JSON.stringify(second)])
			return
		# The reach memo of one choice (SiteRuntime.choose_task, TerrainData.flood_reached) changes no choice: with every
		# claimed place excluded or not, and from a walled-in cell's point of view (an empty task far from every place).
		for excluded: Dictionary in [claims, {}]:
			SiteRuntime.reach_flood_test_enabled = false
			var t0 := Time.get_ticks_usec()
			var plain: Dictionary = SiteRuntime.choose_task(terrain, worker.cell, occupied, task.duplicate(true), worker.row.cargo, excluded, int(team.faction_id))
			var t1 := Time.get_ticks_usec()
			SiteRuntime.reach_flood_test_enabled = true
			var memoed: Dictionary = SiteRuntime.choose_task(terrain, worker.cell, occupied, task.duplicate(true), worker.row.cargo, excluded, int(team.faction_id))
			_plain_usec += t1 - t0
			_memo_usec += Time.get_ticks_usec() - t1
			_choices += 1
			if JSON.stringify(plain) != JSON.stringify(memoed):
				_fail("%s worker %d chooses %s, with the reach memo %s" % [when, identity, JSON.stringify(plain), JSON.stringify(memoed)])
				return
			# The pocket check (SiteRuntime._work_cell_pocket, 2026-12-09) changes no choice either, with the memo or without.
			for memo: bool in [false, true]:
				SiteRuntime.reach_flood_test_enabled = memo
				SiteRuntime.reach_pocket_test_enabled = false
				var searched_all: Dictionary = SiteRuntime.choose_task(terrain, worker.cell, occupied, task.duplicate(true), worker.row.cargo, excluded, int(team.faction_id))
				SiteRuntime.reach_pocket_test_enabled = true
				SiteRuntime.reach_flood_test_enabled = true
				_choices += 1
				if JSON.stringify(searched_all) != JSON.stringify(memoed):
					_fail("%s worker %d chooses %s without the pocket check (memo %s), with it %s" % [when, identity, JSON.stringify(searched_all), str(memo), JSON.stringify(memoed)])
					return

func _run() -> void:
	var role := _arg("role", "captain")
	var skip := int(_arg("index", "0"))
	var person: Dictionary = {}
	for row: Dictionary in ScenarioPeople.people(PACKAGE).get("people", []):
		if str(row.role) != role: continue
		if skip > 0:
			skip -= 1
			continue
		person = row
		break
	if person.is_empty() or not RegionEntry.request_new_world(person.site, {"name": str(person.name)}, "路線", "", PACKAGE, {"mode": "neutral"}, {"surname": str(person.name).left(1)}, {"free_points": false, "template": "", "scenario": {"id": "demo_a_kaiken", "version": 1}}, [], {"name": str(person.name)}):
		_fail("birth refused")
		quit(1)
		return
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	var deadline := Time.get_ticks_msec() + 600000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if lab == null:
		_fail("not born")
		quit(1)
		return
	for _frame: int in range(5): await process_frame
	if lab.terrain.site.get("housing", {}).is_empty(): _fail("the town has no housed residents (the test proves nothing)")
	_compare(lab, "at birth")
	lab.simulation_speed = 16.0
	var start := int(lab.terrain.site.minute)
	var every := int(_arg("every", "60"))
	var hours := int(_arg("hours", "3"))
	var next := start + every
	for frame: int in range(2000000):
		if _failed: break
		await process_frame
		lab._process(1.0 / 30.0)
		lab.site_controller.person_actions.settle_after_contacts()
		var elapsed := int(lab.terrain.site.minute) - start
		# The workers on duty depend on the run (a slower machine shifts the town's day); the first ones are checked as
		# soon as they start, and the run goes on (up to three times as long) until some were.
		if _workers == 0 and not lab.site_controller.work_team.active_ids().is_empty(): _compare_workers(lab, "minute %d, first workers" % elapsed)
		if elapsed >= hours * 60 and _workers > 0 or elapsed >= hours * 180: break
		if int(lab.terrain.site.minute) < next: continue
		next = int(lab.terrain.site.minute) + every
		_compare(lab, "minute %d" % elapsed)
	if _found == 0: _fail("no route was found (the test proves nothing)")
	if _workers == 0: _fail("no worker was checked (the test proves nothing)")
	TerrainArmy.release_contact_source()
	await process_frame
	if _failed:
		quit(1)
		return
	print("ROUTE_BLOCKER_PARITY_PASS %d resident checks, %d worker checks, %d cells, %d routes (%d found), %d work choices (reach memo off %.1f ms, on %.1f ms)" % [_checks, _workers, _cells, _routes, _found, _choices, _plain_usec / 1000.0, _memo_usec / 1000.0])
	quit(0)
