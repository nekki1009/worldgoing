extends RefCounted
## Where in-process memory grows when the object count does not (2026-12-10: a 15-day captain run grew 2423 -> 2515 MB
## with objects steady). Weighs every Dictionary / Array / String / Packed* held by script variables and metas of the
## objects reachable from a root (up to MAX_OBJECT_DEPTH object hops), and by the static variables of every global class
## script, then reports the paths that grew most since the first call. Weights are estimates in bytes: a container entry
## costs a fixed overhead plus its contents; numbers, bools and object references cost 16.
## Probe-only: used by scenario_existing_person_longrun_probe.gd with --memory-deep.

const MAX_OBJECT_DEPTH := 4
const MAX_VALUE_DEPTH := 24
const ENTRY := 48
const SLOT := 16

var _first: Dictionary = {}
var _before: Dictionary = {}


static func weight(value: Variant, depth: int = 0) -> int:
	if depth > MAX_VALUE_DEPTH: return SLOT
	match typeof(value):
		TYPE_DICTIONARY:
			var total := 64
			for key: Variant in value:
				total += ENTRY + weight(key, depth + 1) + weight(value[key], depth + 1)
			return total
		TYPE_ARRAY:
			var total := 32
			for entry: Variant in value:
				total += SLOT + weight(entry, depth + 1)
			return total
		TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH:
			return 32 + str(value).length() * 4
		TYPE_PACKED_BYTE_ARRAY: return 32 + value.size()
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY: return 32 + value.size() * 4
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY: return 32 + value.size() * 8
		TYPE_PACKED_VECTOR3_ARRAY: return 32 + value.size() * 12
		TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY: return 32 + value.size() * 16
		TYPE_PACKED_STRING_ARRAY:
			var total := 32
			for entry: String in value: total += 32 + entry.length() * 4
			return total
	return SLOT


static func _heavy(value: Variant) -> bool:
	return typeof(value) in [TYPE_DICTIONARY, TYPE_ARRAY, TYPE_STRING, TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY,
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY,
		TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_COLOR_ARRAY]


## Weights by path of everything reachable from root (script variables and metas, objects followed through script
## variables of Object type and through Node children with scripts), then every other node of the scene tree and the
## static variables of every loaded script under res://scripts. Keys starting "count:" are counts, not bytes: signal
## connections of each walked object and MultiMesh instances of each MultiMeshInstance2D.
func measure(root: Object) -> Dictionary:
	var weights := {}
	var seen := {}
	_walk(root, "root", 0, weights, seen)
	if root is Node and root.is_inside_tree():
		_walk_tree(root.get_tree().root, weights, seen)
	var scripts: Array[String] = []
	_scripts_under("res://scripts", scripts)
	for path: String in scripts:
		if not ResourceLoader.has_cached(path): continue
		var script := load(path) as Script
		if script == null: continue
		for property: Dictionary in script.get_property_list():
			if int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0: continue
			var value: Variant = script.get(property.name)
			if _heavy(value): weights["static %s.%s" % [path.get_file(), str(property.name)]] = weight(value)
	return weights


func _scripts_under(folder: String, into: Array[String]) -> void:
	var dir := DirAccess.open(folder)
	if dir == null: return
	for file: String in dir.get_files():
		if file.ends_with(".gd"): into.append(folder.path_join(file))
	for sub: String in dir.get_directories():
		_scripts_under(folder.path_join(sub), into)


func _walk_tree(node: Node, weights: Dictionary, seen: Dictionary) -> void:
	if node is MultiMeshInstance2D and node.multimesh != null:
		weights["count:multimesh %s" % str(node.get_path())] = int(node.multimesh.instance_count)
	if not seen.has(node.get_instance_id()):
		_walk(node, str(node.get_path()), MAX_OBJECT_DEPTH - 1, weights, seen)
	for child: Node in node.get_children(true):
		_walk_tree(child, weights, seen)


func _walk(object: Object, path: String, depth: int, weights: Dictionary, seen: Dictionary) -> void:
	if object == null or not is_instance_valid(object) or seen.has(object.get_instance_id()): return
	seen[object.get_instance_id()] = true
	var connections := 0
	for signal_info: Dictionary in object.get_signal_list():
		connections += object.get_signal_connection_list(signal_info.name).size()
	if connections > 0: weights["count:signals %s" % path] = connections
	for name: StringName in object.get_meta_list():
		var meta: Variant = object.get_meta(name)
		if _heavy(meta): weights["%s#%s" % [path, str(name)]] = weight(meta)
	if object.get_script() == null: return
	for property: Dictionary in object.get_property_list():
		if int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0: continue
		var value: Variant = object.get(property.name)
		if _heavy(value):
			weights["%s.%s" % [path, str(property.name)]] = weight(value)
		elif value is Object and depth < MAX_OBJECT_DEPTH and is_instance_valid(value) and not value is Script:
			_walk(value, "%s.%s" % [path, str(property.name)], depth + 1, weights, seen)
	if object is Node and depth < MAX_OBJECT_DEPTH:
		for child: Node in object.get_children():
			if child.get_script() != null: _walk(child, "%s/%s" % [path, str(child.name)], depth + 1, weights, seen)


## One line: the total weight, then the paths that grew most since the first call and since the last call.
func line(root: Object, top: int = 14) -> String:
	var now := measure(root)
	var total := 0
	var counted := 0
	for key: Variant in now:
		if str(key).begins_with("count:"): counted += int(now[key])
		else: total += int(now[key])
	var first := _first.is_empty()
	if first: _first = now
	var growth: Array = []
	var counts: Array = []
	for key: Variant in now:
		var delta := int(now[key]) - int(_first.get(key, 0))
		if delta == 0: continue
		if str(key).begins_with("count:"): counts.append([delta, key])
		else: growth.append([delta, key])
	for key: Variant in _first:
		if not now.has(key): (counts if str(key).begins_with("count:") else growth).append([-int(_first[key]), key])
	growth.sort_custom(func(x: Array, y: Array) -> bool: return absi(int(x[0])) > absi(int(y[0])))
	counts.sort_custom(func(x: Array, y: Array) -> bool: return absi(int(x[0])) > absi(int(y[0])))
	var rows: Array[String] = []
	for row: Array in growth.slice(0, top):
		rows.append("%s %+.2f MB (%.2f MB, %+.2f since yesterday)" % [str(row[1]), float(row[0]) / 1048576.0, float(now.get(row[1], 0)) / 1048576.0,
			float(int(now.get(row[1], 0)) - int(_before.get(row[1], 0))) / 1048576.0])
	var count_rows: Array[String] = []
	for row: Array in counts.slice(0, 8):
		count_rows.append("%s %+d (%d)" % [str(row[1]).trim_prefix("count:"), int(row[0]), int(now.get(row[1], 0))])
	_before = now
	if first: return "weighed %.1f MB in %d paths, %d connections and instances; first census" % [float(total) / 1048576.0, now.size(), counted]
	return "weighed %.1f MB in %d paths, %d connections and instances; grown since the first: %s; counts: %s" % [float(total) / 1048576.0, now.size(), counted,
		"; ".join(rows) if not rows.is_empty() else "nothing", "; ".join(count_rows) if not count_rows.is_empty() else "unchanged"]
