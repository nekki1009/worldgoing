extends SceneTree
## SitePersonActions.prison_route_blocker gives every cell the same answer as prison_blocked, and a route search the same
## route, in a real town: a 選現成人物 captain birth of demo A (`--role=`, `--index=`, default captain 0) run at x16; every
## `--every=` game minutes (default 60) for `--hours=` hours (default 3) each housed resident is checked over the whole
## Site (ignoring himself, and ignoring nobody), and his route home and to three fixed far cells is searched both ways.
## The memo reads the vehicles' claimed cells, the crowd's occupancy mask and the crowd-owned teams once per search
## (2026-11-29: a town's housing return read them again for each of ~1,000 searched cells).
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const ScenarioPeople = preload("res://scripts/main_menu/scenario_people.gd")
const PACKAGE := "res://assets/scenarios/demo_a/demo_a.json"
const RESIDENTS_A_CHECK := 4

var _checks := 0
var _cells := 0
var _routes := 0
var _found := 0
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
		if int(lab.terrain.site.minute) < next: continue
		next = int(lab.terrain.site.minute) + every
		_compare(lab, "minute %d" % (int(lab.terrain.site.minute) - start))
		if int(lab.terrain.site.minute) - start >= hours * 60: break
	if _found == 0: _fail("no route was found (the test proves nothing)")
	TerrainArmy.release_contact_source()
	await process_frame
	if _failed:
		quit(1)
		return
	print("ROUTE_BLOCKER_PARITY_PASS %d resident checks, %d cells, %d routes (%d found)" % [_checks, _cells, _routes, _found])
	quit(0)
