class_name TerrainData
extends RefCounted

enum Surface { GRASS, FOREST_GROUND, DIRT, ROCK, SAND, WETLAND, WATER }
enum Flag { WALKABLE = 1, CLIFF = 2, RAMP = 4, SHORE = 8, WET = 16, BLOCKED = 32 }
const SURFACE_NAMES: Array[String] = ["GRASS", "FOREST_GROUND", "DIRT", "ROCK", "SAND", "WETLAND", "WATER"]
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var size := Vector2i(100, 100)
var height_levels := PackedByteArray()
var surface_types := PackedByteArray()
var flags := PackedByteArray()
# Four positive high-to-low drops per cell, N/E/S/W. Zero does not mean a ramp.
var cliff_drops := PackedByteArray()
# Reciprocal N/E/S/W bits mark legal one-level crossings, independently of art.
var ramp_edges := PackedByteArray()
var detail_variation := PackedByteArray()
var spawn_cell := Vector2i(-1, -1)
var preset: int = 0
var seed_value: int = 0
var parameters: Dictionary = {}

# Generated environment and sparse Site changes share this map owner.
var fertility := PackedByteArray()
var moisture := PackedByteArray()
var drainage := PackedByteArray()
var foundation := PackedByteArray()
var groundwater := PackedByteArray()
var water_kind := PackedByteArray() # 0 none, 1 fresh, 2 sea, 3 brine, 4 mapped water of unknown salinity.
var water_body := PackedInt32Array()
var resource_base: Dictionary = {}
var resources_at: Dictionary = {}
var site: Dictionary = {}
# Rebuildable indexes; never serialized as a second authority.
var static_blocked := PackedByteArray()
var feature_at := PackedInt32Array()
# Feature surfaces are rebuilt from the original natural ground and Site features.
# Ramp bytes use N/E/S/W in bits 0..3; bits 4..7 prohibit those edges.
var walk_height_levels := PackedByteArray()
var bridge_walkable := PackedByteArray() # Derived only by SiteEnvironment from complete bridges.
var bridge_navigation_flags := PackedByteArray() # Derived flags for original native/navigation consumers.
var walk_ramp_edges := PackedByteArray()
var facility_cells := PackedByteArray()
var has_raised_surfaces := false
var has_navigation_overrides := false
var navigation_revision := 0
var environment_revision := 0
## The environment_revision bumps that change nothing the Site resource view draws: a work prefix that only moves a
## progress or production counter (no payment, no repair, no stage change). The view skips its full rebuild when these
## are the only bumps since it last refreshed (2026-11-27: a town's working people rebuilt every row every frame,
## 6.7 ms). Every other reader of environment_revision is unchanged.
var environment_quiet_revision := 0
var ground_loot_at: Dictionary = {} # Rebuilt from site.ground_loot; never a second item owner.
var ground_loot_dirty_rows: Dictionary = {} # Event-only presentation invalidation, never saved.
# Original live owners register pure preflight/reference cleanup callbacks.
# They are never serialized or adopted as a second inventory owner.
var item_transfer_guard: Callable
var ground_loot_removed: Callable

func allocate(grid_size: Vector2i) -> void:
	size = grid_size
	var count: int = size.x * size.y
	height_levels.resize(count)
	surface_types.resize(count)
	flags.resize(count)
	cliff_drops.resize(count * 4)
	ramp_edges.resize(count)
	detail_variation.resize(count)

func contains(terrain_cell: Vector2i) -> bool:
	return terrain_cell.x >= 0 and terrain_cell.y >= 0 and terrain_cell.x < size.x and terrain_cell.y < size.y

func index(terrain_cell: Vector2i) -> int:
	return terrain_cell.y * size.x + terrain_cell.x

func is_walkable(terrain_cell: Vector2i) -> bool:
	return is_terrain_walkable(terrain_cell) and (static_blocked.is_empty() or static_blocked[index(terrain_cell)] == 0)

func is_terrain_walkable(terrain_cell: Vector2i) -> bool:
	if not contains(terrain_cell): return false
	var i := index(terrain_cell)
	return (flags[i] & Flag.WALKABLE) != 0 or (bridge_walkable.size() == flags.size() and bridge_walkable[i] != 0)

func navigation_flags() -> PackedByteArray:
	return bridge_navigation_flags if bridge_navigation_flags.size() == flags.size() else flags

func navigation_heights() -> PackedByteArray:
	return walk_height_levels if has_raised_surfaces and walk_height_levels.size() == height_levels.size() else height_levels

func navigation_ramps() -> PackedByteArray:
	return walk_ramp_edges if has_navigation_overrides and walk_ramp_edges.size() == ramp_edges.size() else ramp_edges

func effective_height(terrain_cell: Vector2i) -> int:
	return int(navigation_heights()[index(terrain_cell)]) if contains(terrain_cell) else -1

func surface_visual_offset(terrain_cell: Vector2i) -> Vector2:
	if not has_raised_surfaces or not contains(terrain_cell): return Vector2.ZERO
	return Vector2(0.0, -48.0 * (effective_height(terrain_cell) - int(height_levels[index(terrain_cell)])))

func surface_visual_offset_at(ground_pixels: Vector2) -> Vector2:
	if not has_raised_surfaces: return Vector2.ZERO
	var grid := ground_pixels / TerrainRenderer.CELL_PIXELS
	var cell := Vector2i(floori(grid.x), floori(grid.y))
	if not contains(cell): return Vector2.ZERO
	var result := surface_visual_offset(cell)
	var local := grid - Vector2(cell) - Vector2.ONE * 0.5
	# Interpolate only across legal edges; a neighbouring wall side is not a slope.
	for offset: Vector2i in [Vector2i(int(signf(local.x)), 0), Vector2i(0, int(signf(local.y)))]:
		if offset != Vector2i.ZERO and can_step(cell, cell + offset):
			var weight := absf(local.x) if offset.x != 0 else absf(local.y)
			result += (surface_visual_offset(cell + offset) - surface_visual_offset(cell)) * weight
	return result

func can_step(from: Vector2i, to: Vector2i) -> bool:
	return can_step_static(from, to, null)

func can_step_static(from: Vector2i, to: Vector2i, profile: Object = null) -> bool:
	if not can_navigation_step(from, to):
		return false
	if not static_blocked.is_empty() and (static_blocked[index(from)] != 0 or static_blocked[index(to)] != 0):
		return false
	if profile != null and "max_step_height" in profile:
		var max_step: int = int(profile.max_step_height)
		var a: int = index(from)
		var b: int = index(to)
		var heights := navigation_heights()
		if absi(int(heights[a]) - int(heights[b])) > max_step:
			return false
	return true

func can_navigation_step(from: Vector2i, to: Vector2i) -> bool:
	if not is_terrain_walkable(from) or not is_terrain_walkable(to): return false
	var direction := DIRECTIONS.find(to - from)
	if direction < 0: return false
	var a := index(from)
	var b := index(to)
	var reverse := (direction + 2) % 4
	var ramps := navigation_ramps()
	if (ramps[a] & (1 << (direction + 4))) != 0 or (ramps[b] & (1 << (reverse + 4))) != 0:
		return false
	var heights := navigation_heights()
	var difference := absi(int(heights[a]) - int(heights[b]))
	return difference == 0 or (difference == 1 and (ramps[a] & (1 << direction)) != 0 and (ramps[b] & (1 << reverse)) != 0)

func get_geometric_adjacent_cells(center: Vector2i, _profile: Object = null) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for d in DIRECTIONS:
		var next := center + d
		if contains(next):
			result.append(next)
	return result

func can_terrain_step(from: Vector2i, to: Vector2i) -> bool:
	if not is_terrain_walkable(from) or not is_terrain_walkable(to):
		return false
	var direction: int = DIRECTIONS.find(to - from)
	if direction < 0:
		return false
	var a: int = index(from)
	var b: int = index(to)
	var difference: int = absi(int(height_levels[a]) - int(height_levels[b]))
	if difference == 0:
		return true
	return difference == 1 and (ramp_edges[a] & (1 << direction)) != 0 \
		and (ramp_edges[b] & (1 << ((direction + 2) % 4))) != 0

func can_attack_across(from: Vector2i, to: Vector2i) -> bool:
	# Current tall resource/building obstacles block both travel and weapons.
	# Low plants, underground deposits and fields do neither.
	return can_navigation_step(from, to) and (static_blocked.is_empty() \
		or (static_blocked[index(from)] == 0 and static_blocked[index(to)] == 0))

func cell_from_index(cell_index: int) -> Vector2i:
	return Vector2i(cell_index % size.x, floori(float(cell_index) / float(size.x)))

func can_navigate_water(terrain_cell: Vector2i) -> bool:
	# Versioned gameplay permission, not water depth inferred from salinity/height.
	var version: Variant = parameters.get("navigable_water_version")
	if not (version is int or version is float) or float(version) != 1.0 or not contains(terrain_cell):
		return false
	var i := index(terrain_cell)
	var count := size.x * size.y
	if surface_types.size() != count or height_levels.size() != count or flags.size() != count \
			or surface_types[i] != Surface.WATER or (flags[i] & Flag.WALKABLE) != 0:
		return false
	if not static_blocked.is_empty() and (static_blocked.size() != count or static_blocked[i] != 0):
		return false
	# A v1 bridge owns this single XY surface with zero ship clearance.
	# Planned/complete bridge footprint remains unavailable to the water owner.
	if not feature_at.is_empty() and (feature_at.size() != count or feature_at[i] != 0):
		return false
	if has_raised_surfaces and (walk_height_levels.size() != count or walk_height_levels[i] != height_levels[i]):
		return false
	if parameters.get("author_water_rule") == "author_water_rule_v1":
		var permission: Dictionary = parameters.get("author_water_permissions", {})
		if _water_rule_has(permission.get("cells"), i) or water_body.size() == count and _water_rule_has(permission.get("bodies"), water_body[i]): return true
		if _water_rule_has(parameters.get("author_water_changed_cells"), i): return false
	if _water_rule_has(parameters.get("navigable_water_cells"), i):
		return true
	return water_body.size() == count and water_body[i] >= 0 \
		and _water_rule_has(parameters.get("navigable_water_bodies"), water_body[i])

func _water_rule_has(values: Variant, expected: int) -> bool:
	if not values is Array: return false
	# Native lookup instead of a GDScript loop over the whole Site ocean list
	# (up to ~10^4 cells), which ran on every can_navigate_water call. A stored
	# number matches when it equals the int or the float of expected; the same
	# test as the former loop over int/float elements.
	var list: Array = values
	return list.has(expected) or list.has(float(expected))

func can_water_step(from: Vector2i, to: Vector2i) -> bool:
	if not can_navigate_water(from) or not can_navigate_water(to): return false
	var direction := DIRECTIONS.find(to - from)
	if direction < 0: return false
	var a := index(from)
	var b := index(to)
	if height_levels[a] != height_levels[b]: return false
	var ramps := navigation_ramps()
	if ramps.size() != size.x * size.y: return false
	var reverse := (direction + 2) % 4
	return (ramps[a] & (1 << (direction + 4))) == 0 and (ramps[b] & (1 << (reverse + 4))) == 0

func can_place_water_vehicle(cells: Array[Vector2i]) -> bool:
	if cells.is_empty(): return false
	var footprint: Dictionary = {}
	for cell: Vector2i in cells:
		if footprint.has(cell) or not can_navigate_water(cell): return false
		footprint[cell] = true
	# Validate every internal edge, including edges outside the spanning path.
	for cell: Vector2i in cells:
		for direction: Vector2i in DIRECTIONS:
			var next := cell + direction
			if footprint.has(next) and not can_water_step(cell, next): return false
	var reached := {cells[0]: true}
	var pending: Array[Vector2i] = [cells[0]]
	var head := 0
	while head < pending.size():
		var current := pending[head]
		head += 1
		for direction: Vector2i in DIRECTIONS:
			var next := current + direction
			if footprint.has(next) and not reached.has(next):
				reached[next] = true
				pending.append(next)
	return reached.size() == footprint.size()

func path_water_between(start: Vector2i, goal: Vector2i, blocked: Callable = Callable(), max_expansions: int = 4096) -> Array[Vector2i]:
	# Same original cell BFS shape; vehicle pose/sweep legality stays with Vehicles.
	var result: Array[Vector2i] = []
	var budget := clampi(max_expansions, 0, size.x * size.y)
	if budget == 0 or start == goal or not can_navigate_water(start) or not can_navigate_water(goal):
		return result
	if blocked.is_valid() and bool(blocked.call(goal)): return result
	var previous := {start: start}
	var pending: Array[Vector2i] = [start]
	var head := 0
	while head < pending.size() and head < budget and not previous.has(goal):
		var current := pending[head]
		head += 1
		for direction: Vector2i in DIRECTIONS:
			var next := current + direction
			if previous.has(next) or not can_water_step(current, next): continue
			if blocked.is_valid() and bool(blocked.call(next)): continue
			previous[next] = current
			pending.append(next)
	if not previous.has(goal): return result
	var cursor := goal
	while cursor != start:
		result.append(cursor)
		cursor = previous[cursor]
	result.reverse()
	return result

## The plain TerrainData script, read once (a subclass that overrides a step rule keeps the generic search below).
static var _plain_script: Script = null

## A shortest route from `start` to `goal` (both excluded / included as before) over can_step edges, skipping cells
## `blocked` refuses and edges `step_blocked` refuses; empty when none. Breadth-first in DIRECTIONS order: the first
## route found wins. On the plain TerrainData the search reads the step rules from the arrays directly
## (_path_between_plain, the same answer: terrain_path_fast_parity_test); a subclass keeps the generic search.
## `exhausted` (optional, a Dictionary): a search that finds no route has visited every cell that can be reached from
## `start`; it leaves that set there ({start, reached}) for flood_reached, so a caller asking about other goals from the
## same start under the same rules need not search again.
func path_between(start: Vector2i, goal: Vector2i, blocked: Callable = Callable(), step_blocked: Callable = Callable(), exhausted: Variant = null) -> Array[Vector2i]:
	if _plain_script == null: _plain_script = (load("res://scripts/terrain_lab/terrain_data.gd") as Script)
	if get_script() == _plain_script: return _path_between_plain(start, goal, blocked, step_blocked, exhausted)
	return _path_between_generic(start, goal, blocked, step_blocked, exhausted)

## Whether path_between from the start of a failed search (its `exhausted`) to `goal`, under the same `blocked` and
## `step_blocked`, finds a route: `goal` is one of the cells that search reached (and passes path_between's own guards).
func flood_reached(exhausted: Dictionary, goal: Vector2i) -> bool:
	if not is_walkable(goal) or goal == exhausted.get("start"): return false
	var reached: Variant = exhausted.get("reached")
	if reached is PackedInt32Array: return contains(goal) and reached[index(goal)] >= 0
	return reached is Dictionary and reached.has(goal)

## path_between through can_step itself (every subclass, and the reference the plain search is tested against).
func _path_between_generic(start: Vector2i, goal: Vector2i, blocked: Callable = Callable(), step_blocked: Callable = Callable(), exhausted: Variant = null) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not is_walkable(start) or not is_walkable(goal) or start == goal:
		return result
	var previous := {start: start}
	var pending: Array[Vector2i] = [start]
	var head := 0
	while head < pending.size():
		var current := pending[head]
		head += 1
		if current == goal:
			break
		for direction: Vector2i in DIRECTIONS:
			var next := current + direction
			if previous.has(next) or not can_step(current, next):
				continue
			if step_blocked.is_valid() and bool(step_blocked.call(current, next)):
				continue
			if blocked.is_valid() and bool(blocked.call(next)):
				continue
			previous[next] = current
			pending.append(next)
	if not previous.has(goal):
		if exhausted is Dictionary:
			exhausted["start"] = start
			exhausted["reached"] = previous
		return result
	var cursor := goal
	while cursor != start:
		result.append(cursor)
		cursor = previous[cursor]
	result.reverse()
	return result

## _path_between_generic on the plain TerrainData with can_step (can_step_static with no profile: can_navigation_step
## and static_blocked) and is_walkable read from the arrays once per search, and the visited cells kept by index. The same
## cells are visited in the same order, and `blocked` / `step_blocked` are called for the same cells in the same order.
## A town's route searches spent ~3 us a searched cell in the can_step calls and the Vector2i dictionary (2026-11-29).
func _path_between_plain(start: Vector2i, goal: Vector2i, blocked: Callable, step_blocked: Callable, exhausted: Variant = null) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not is_walkable(start) or not is_walkable(goal) or start == goal:
		return result
	var width := size.x
	var height := size.y
	var walk := flags
	var bridge := bridge_walkable
	var bridged := bridge.size() == walk.size()
	var static_cells := static_blocked
	var unblocked := static_cells.is_empty()
	var ramps := navigation_ramps()
	var heights := navigation_heights()
	var has_blocked := blocked.is_valid()
	var has_step_blocked := step_blocked.is_valid()
	var previous := PackedInt32Array()
	previous.resize(width * height)
	previous.fill(-1)
	var start_index := index(start)
	var goal_index := index(goal)
	previous[start_index] = start_index
	var pending: Array[Vector2i] = [start]
	var head := 0
	while head < pending.size():
		var current := pending[head]
		head += 1
		if current == goal:
			break
		var a := current.y * width + current.x
		# can_step's own checks on `current` (is_terrain_walkable and static_blocked); every neighbour fails without them.
		if not ((walk[a] & Flag.WALKABLE) != 0 or bridged and bridge[a] != 0) or not unblocked and static_cells[a] != 0:
			continue
		for direction: int in range(4):
			var next := current + DIRECTIONS[direction]
			if next.x < 0 or next.y < 0 or next.x >= width or next.y >= height:
				continue
			var b := next.y * width + next.x
			if previous[b] >= 0:
				continue
			if not ((walk[b] & Flag.WALKABLE) != 0 or bridged and bridge[b] != 0):
				continue
			var reverse := (direction + 2) % 4
			if (ramps[a] & (1 << (direction + 4))) != 0 or (ramps[b] & (1 << (reverse + 4))) != 0:
				continue
			var difference := absi(int(heights[a]) - int(heights[b]))
			if not (difference == 0 or (difference == 1 and (ramps[a] & (1 << direction)) != 0 and (ramps[b] & (1 << reverse)) != 0)):
				continue
			if not unblocked and static_cells[b] != 0:
				continue
			if has_step_blocked and bool(step_blocked.call(current, next)):
				continue
			if has_blocked and bool(blocked.call(next)):
				continue
			previous[b] = a
			pending.append(next)
	if previous[goal_index] < 0:
		if exhausted is Dictionary:
			exhausted["start"] = start
			exhausted["reached"] = previous
		return result
	var cursor := goal_index
	while cursor != start_index:
		result.append(Vector2i(cursor % width, cursor / width))
		cursor = previous[cursor]
	result.reverse()
	return result

func fingerprint() -> String:
	var bytes := PackedByteArray()
	for field: PackedByteArray in [height_levels, surface_types, flags, cliff_drops, ramp_edges, detail_variation]:
		bytes.append_array(field)
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()
