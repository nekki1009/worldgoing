extends SceneTree
## TerrainData.path_between on the plain TerrainData (_path_between_plain, step rules read from the arrays) gives the same
## route as the generic search through can_step (_path_between_generic) and calls `blocked` / `step_blocked` for the
## same cells in the same order: random maps with heights, ramp bits and prohibitions, bridges, static blocks, walk
## surface overrides, many start/goal pairs, with and without both callables. A subclass that overrides a step rule
## still takes the generic search.
const SEARCHES_PER_MAP := 60
var checks := 0
var failed := false

class Overriding extends TerrainData:
	var plain_steps := 0
	func can_step(from: Vector2i, to: Vector2i) -> bool:
		plain_steps += 1
		return super.can_step(from, to)

func check(value: bool, message: String) -> void:
	checks += 1
	if not value and not failed:
		failed = true
		push_error("TERRAIN_PATH_FAST_PARITY_FAIL: " + message)

func _random_map(rng: RandomNumberGenerator, data: TerrainData) -> void:
	data.allocate(Vector2i(rng.randi_range(6, 40), rng.randi_range(6, 40)))
	var count := data.size.x * data.size.y
	var open := rng.randf_range(0.7, 0.97)
	for i: int in range(count):
		data.flags[i] = TerrainData.Flag.WALKABLE if rng.randf() < open else 0
		data.height_levels[i] = rng.randi_range(0, 3) if rng.randf() < 0.15 else 1
		var roll := rng.randf()
		data.ramp_edges[i] = rng.randi_range(0, 255) if roll < 0.06 else (rng.randi_range(0, 15) if roll < 0.3 else 0)
	if rng.randf() < 0.4:
		data.bridge_walkable.resize(count)
		for i: int in range(count): data.bridge_walkable[i] = 1 if rng.randf() < 0.1 else 0
	if rng.randf() < 0.6:
		data.static_blocked.resize(count)
		for i: int in range(count): data.static_blocked[i] = 1 if rng.randf() < 0.08 else 0
	if rng.randf() < 0.3:
		data.has_navigation_overrides = true
		data.walk_ramp_edges.resize(count)
		for i: int in range(count): data.walk_ramp_edges[i] = rng.randi_range(0, 255) if rng.randf() < 0.05 else (rng.randi_range(0, 15) if rng.randf() < 0.3 else 0)
	if rng.randf() < 0.3:
		data.has_raised_surfaces = true
		data.walk_height_levels.resize(count)
		for i: int in range(count): data.walk_height_levels[i] = rng.randi_range(0, 3) if rng.randf() < 0.15 else 1

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261129
	var plain_script: Script = load("res://scripts/terrain_lab/terrain_data.gd")
	var found := 0
	var searched := 0
	for map_index: int in range(120):
		var data := TerrainData.new()
		check(data.get_script() == plain_script, "A TerrainData.new() is the plain script")
		_random_map(rng, data)
		var salt := rng.randi()
		for search: int in range(SEARCHES_PER_MAP):
			# Mostly cells on the map; now and then one just off it.
			var start := Vector2i(rng.randi_range(-1, data.size.x), rng.randi_range(-1, data.size.y)) if rng.randf() < 0.05 else Vector2i(rng.randi_range(0, data.size.x - 1), rng.randi_range(0, data.size.y - 1))
			var goal := Vector2i(rng.randi_range(0, data.size.x - 1), rng.randi_range(0, data.size.y - 1))
			if rng.randf() < 0.1: goal = start
			var mode := search % 4
			var fast_calls: Array = []
			var generic_calls: Array = []
			var make_blocked := func(calls: Array) -> Callable:
				return func(cell: Vector2i) -> bool:
					calls.append(cell)
					return hash([cell, salt]) % 7 == 0
			var make_step := func(calls: Array) -> Callable:
				return func(from: Vector2i, to: Vector2i) -> bool:
					calls.append([from, to])
					return hash([from, to, salt]) % 11 == 0
			var fast: Array[Vector2i]
			var generic: Array[Vector2i]
			match mode:
				0:
					fast = data.path_between(start, goal)
					generic = data._path_between_generic(start, goal)
				1:
					fast = data.path_between(start, goal, make_blocked.call(fast_calls))
					generic = data._path_between_generic(start, goal, make_blocked.call(generic_calls))
				2:
					fast = data.path_between(start, goal, Callable(), make_step.call(fast_calls))
					generic = data._path_between_generic(start, goal, Callable(), make_step.call(generic_calls))
				_:
					fast = data.path_between(start, goal, make_blocked.call(fast_calls), make_step.call(fast_calls))
					generic = data._path_between_generic(start, goal, make_blocked.call(generic_calls), make_step.call(generic_calls))
			searched += 1
			if not generic.is_empty(): found += 1
			check(fast == generic, "map %d search %d mode %d from %s to %s: fast %s, generic %s" % [map_index, search, mode, str(start), str(goal), str(fast), str(generic)])
			check(fast_calls == generic_calls, "map %d search %d mode %d: callables called %d / %d times or in another order" % [map_index, search, mode, fast_calls.size(), generic_calls.size()])
			if failed: break
		if failed: break
	check(found > searched / 10, "Enough searches find a route (%d of %d)" % [found, searched])
	var overriding := Overriding.new()
	overriding.allocate(Vector2i(6, 6))
	for i: int in range(36): overriding.flags[i] = TerrainData.Flag.WALKABLE
	var route := overriding.path_between(Vector2i(0, 0), Vector2i(5, 5))
	check(route.size() == 10 and overriding.plain_steps > 0, "A subclass overriding can_step keeps the generic search (%d steps, %d can_step calls)" % [route.size(), overriding.plain_steps])
	if failed:
		quit(1)
		return
	print("TERRAIN_PATH_FAST_PARITY_PASS checks=%d searches=%d found=%d" % [checks, searched, found])
	quit(0)
