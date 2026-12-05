extends RefCounted
## Payload/reference codec only. Original owners choose roots and apply the prepared values.
const Checkpoint = preload("res://scripts/terrain_lab/site_region_checkpoint.gd")
const Runtime = preload("res://scripts/terrain_lab/site_runtime.gd")
const LIMIT := 100000
const VERSION: int = 2
const MAX_ATOM_BYTES: int = 33554432

static var _unbound_traced := false
static func capture(roots: Dictionary, references: Dictionary, context: Dictionary) -> Dictionary:
	var stamp := context.duplicate(true)
	stamp.erase("owners")
	var checked := Checkpoint.validate_context(stamp)
	if not checked.ok: return checked
	if not _valid_references(references): return Runtime.fail("INVALID_REGION_REFERENCE")
	var graph := {"nodes": [], "seen": [], "error": ""}
	var encoded := _encode(roots, references, graph, 0, false)
	if str(graph.error) == "UNBOUND_REGION_REFERENCE":
		# Encode again with the path kept, only to name where it was met (the refusal named nothing; a 10-day long run
		# stood still on it, 2026-11-29).
		var traced := {"nodes": [], "seen": [], "error": "", "path": [], "detail": ""}
		_encode(roots, references, traced, 0, false)
		# `--replay-trace` (a test's user argument): who asked for this capture, once.
		if not _unbound_traced and "--replay-trace" in OS.get_cmdline_user_args():
			_unbound_traced = true
			print("REPLAY_TRACE unbound reference %s; asked by %s" % [str(traced.detail).left(300), str(get_stack()).left(3000)])
		return Runtime.fail(str(graph.error), str(traced.detail))
	if not str(graph.error).is_empty(): return Runtime.fail(str(graph.error))
	var snapshot: Dictionary = {"version": VERSION, "context": stamp, "root": encoded, "nodes": graph.nodes}
	return Runtime.ok("", {"state": snapshot, "snapshot": snapshot})

static func prepare_restore(snapshot: Variant, references: Dictionary, expected: Dictionary = {}) -> Dictionary:
	if not snapshot is Dictionary or snapshot.size() != 4 or not Checkpoint.integer(snapshot.get("version"), 1) or int(snapshot.version) not in [1, VERSION] or not snapshot.get("nodes") is Array or snapshot.nodes.size() > LIMIT:
		return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	var checked := Checkpoint.validate_context(snapshot.get("context"), expected)
	if not checked.ok: return checked
	if not _valid_references(references): return Runtime.fail("INVALID_REGION_REFERENCE")
	var nodes: Array = snapshot.nodes
	if not _valid_value(snapshot.get("root"), nodes, references, false, int(snapshot.version)): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	for node: Variant in nodes:
		if not node is Dictionary or node.size() != 2 or str(node.get("kind", "")) not in ["dictionary", "array"] or not node.get("entries") is Array or node.entries.size() > LIMIT:
			return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
		for entry: Variant in node.entries:
			if node.kind == "dictionary":
				if not entry is Array or entry.size() != 2 or not _valid_value(entry[0], nodes, references, true, int(snapshot.version)) or not _valid_value(entry[1], nodes, references, false, int(snapshot.version)): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
			elif not _valid_value(entry, nodes, references, false, int(snapshot.version)): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	# Allocate all payload containers before connecting aliases; no original owner is mutated.
	var decoded: Array = []
	for node: Dictionary in nodes: decoded.append({} if node.kind == "dictionary" else [])
	for index: int in nodes.size():
		var node: Dictionary = nodes[index]
		if node.kind == "dictionary":
			for pair: Array in node.entries:
				var key: Variant = _decode(pair[0], decoded, references)
				if decoded[index].has(key): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT", "duplicate key")
				decoded[index][key] = _decode(pair[1], decoded, references)
		else:
			for entry: Dictionary in node.entries: decoded[index].append(_decode(entry, decoded, references))
	var roots: Variant = _decode(snapshot.root, decoded, references)
	if not roots is Dictionary: return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	return Runtime.ok("", {"roots": roots, "context": checked.context, "owners_prepared": true,
		"effects_pending": not bool(checked.context.effects_complete), "zero_world_only": not bool(checked.context.effects_complete)})

## A live ration delivery job holds aliases of original stocks, bodies and owners.
## The Store saves only its recipe and removes exactly these fields, so a path
## through them never exists in a saved body. Each aliased value keeps the path
## of its actual home; a pool stored nowhere else stays a plain graph value.
const DELIVERY_ALIAS_FIELDS := ["source_owner", "receiver_owner", "source_body", "receiver_body", "source_cargo", "source_holder", "source_open"]

static func register_tree(references: Dictionary, prefix: String, value: Variant) -> void:
	# Deterministic original Site/body paths; this is a transient reference index, not stored state.
	_register_tree(references, prefix, value, [], {}, 0, "", {})

## A cheap number that two looks at the same container always agree on while nothing changes it: its kind, its size
## and its first entries where they are plain values. Different containers may share it; one container cannot have
## two. A container met before is looked for among those of its own number only. Identity has no hash in GDScript, and
## reading every container met so far grew with the square of a Site's size: the references of a village eleven days
## old took 210 ms where its first day's took 20, in every checkpoint capture (2026-12-01).
static func _shape(value: Variant) -> int:
	var count: int = value.size()
	var mixed: int = count * 2
	if value is Dictionary:
		mixed += 1
		var taken := 0
		for key: Variant in value:
			mixed = mixed * 31 + _plain_hash(key)
			mixed = mixed * 31 + _plain_hash(value[key])
			taken += 1
			if taken == 3: break
		return mixed
	for index: int in mini(count, 3): mixed = mixed * 31 + _plain_hash(value[index])
	if count > 3: mixed = mixed * 31 + _plain_hash(value[count - 1])
	return mixed

static func _plain_hash(value: Variant) -> int:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_VECTOR3, TYPE_VECTOR3I, TYPE_RECT2, TYPE_RECT2I:
			return hash(value)
	return typeof(value)

## The JSON of a path with one more step: `inner` is the path's JSON without its brackets, `texts` the JSON of the steps
## already written, by type and value (a String and a StringName of the same text are different steps).
static func _path_step(inner: String, step: Variant, texts: Dictionary) -> String:
	var kind := typeof(step)
	var known: Variant = texts.get(kind)
	if known == null:
		known = {}
		texts[kind] = known
	var text: Variant = known.get(step)
	if text == null:
		text = JSON.stringify(Checkpoint.wire(step))
		known[step] = text
	return str(text) if inner.is_empty() else inner + "," + str(text)

static func register_person(references: Dictionary, identity: int, person: Dictionary) -> Dictionary:
	if identity <= 0 or person.is_empty() or int(person.get("person_id", identity)) != identity:
		return Runtime.fail("INVALID_REGION_PERSON_REFERENCE")
	for field: String in ["owner", "body", "holder", "cargo"]:
		var value: Variant = person.get(field)
		if value == null: continue
		if not _reference_value(value): return Runtime.fail("INVALID_REGION_PERSON_REFERENCE", field)
		references["person:" + str(identity) + ":" + field] = value
	return Runtime.ok()

## `seen`: the containers registered in this walk, by `_shape`. `path` is one array for the whole walk (a step is
## appended on the way down and taken off on the way back); `inner` is its JSON without the brackets (_path_step), which
## was written again from the whole path for every container.
static func _register_tree(references: Dictionary, prefix: String, value: Variant, path: Array, seen: Dictionary, depth: int, inner: String, texts: Dictionary) -> void:
	if depth > 48 or not (value is Dictionary or value is Array): return
	var shape := _shape(value)
	var met: Variant = seen.get(shape)
	if met == null:
		seen[shape] = [value]
	else:
		for original: Variant in met:
			if is_same(original, value): return
		met.append(value)
	references[prefix + ":[" + inner + "]"] = value
	if value is Dictionary:
		for key: Variant in value:
			if not Checkpoint.supported(key): continue
			if prefix == "site" and path.size() == 3 and str(path[0]) == "team_supply" and str(path[2]) == "delivery" and str(key) in DELIVERY_ALIAS_FIELDS: continue
			var child: Variant = value[key]
			if not (child is Dictionary or child is Array): continue
			path.append(key)
			_register_tree(references, prefix, child, path, seen, depth + 1, _path_step(inner, key, texts), texts)
			path.pop_back()
	else:
		for index: int in value.size():
			var child: Variant = value[index]
			if not (child is Dictionary or child is Array): continue
			path.append(index)
			_register_tree(references, prefix, child, path, seen, depth + 1, _path_step(inner, index, texts), texts)
			path.pop_back()

static func _reference_value(value: Variant) -> bool:
	if value is Object: return is_instance_valid(value)
	if value is Callable: return value.is_valid()
	return value is Dictionary or value is Array

static func _valid_references(references: Dictionary) -> bool:
	if references.size() > LIMIT: return false
	for key: Variant in references:
		if not key is String or str(key).is_empty() or str(key).length() > 4096 or not _reference_value(references[key]): return false
	return true

static func _encode(value: Variant, references: Dictionary, graph: Dictionary, depth: int, allow_reference: bool = true) -> Dictionary:
	if depth > 48:
		graph["error"] = "REGION_OWNER_DEPTH"
		return {}
	if value is float and (value == INF or value == -INF): return {"kind": "infinity", "sign": 1 if value == INF else -1}
	if value is Callable and value.is_null(): return {"kind": "empty_callable"}
	if allow_reference and _reference_value(value):
		# The references that can be this value: those of its own number, in the order they were registered (the first
		# that is the same value is taken, as when every reference was read).
		if not graph.has("reference_shapes"): graph["reference_shapes"] = _reference_shapes(references)
		var candidates: Variant = graph.reference_shapes.get(_reference_shape(value))
		if candidates != null:
			for key: String in candidates:
				if is_same(value, references[key]): return {"kind": "reference", "key": key, "type": typeof(value)}
	if value is Object or value is Callable or value is Signal:
		graph["error"] = "UNBOUND_REGION_REFERENCE"
		if graph.has("path") and str(graph.detail).is_empty(): graph["detail"] = "%s at %s" % [str(value).left(160), str(graph.path).left(600)]
		return {}
	if value is Dictionary or value is Array:
		var seen_index := _seen_node(graph, value)
		if seen_index >= 0: return {"kind": "node", "index": seen_index}
		if graph.nodes.size() >= LIMIT or value.size() > LIMIT:
			graph["error"] = "REGION_OWNER_LIMIT"
			return {}
		var index: int = graph.nodes.size()
		_note_node(graph, value)
		var node := {"kind": "dictionary" if value is Dictionary else "array", "entries": []}
		graph.nodes.append(node)
		var traced: bool = graph.has("path")
		if value is Dictionary:
			for key: Variant in value:
				if key == null or key is Object or key is Dictionary or key is Array or key is Callable or key is Signal or not Checkpoint.supported(key):
					graph["error"] = "INVALID_REGION_OWNER_KEY"
					return {}
				if traced: graph.path.append(key)
				node.entries.append([_encode(key, references, graph, depth + 1), _encode(value[key], references, graph, depth + 1)])
				if traced: graph.path.pop_back()
		elif traced:
			for entry_index: int in value.size():
				graph.path.append(entry_index)
				node.entries.append(_encode(value[entry_index], references, graph, depth + 1))
				graph.path.pop_back()
		else:
			for entry: Variant in value: node.entries.append(_encode(entry, references, graph, depth + 1))
		return {"kind": "node", "index": index}
	if not Checkpoint.supported(value):
		graph["error"] = "UNSUPPORTED_REGION_OWNER_VALUE"
		return {}
	return {"kind": "atom", "bytes": Marshalls.raw_to_base64(var_to_bytes(value))}

static func _valid_value(value: Variant, nodes: Array, references: Dictionary, dictionary_key: bool = false, version: int = 1) -> bool:
	if not value is Dictionary: return false
	match str(value.get("kind", "")):
		"infinity": return not dictionary_key and value.size() == 2 and Checkpoint.integer(value.get("sign"), -1) and value.sign in [-1, 1]
		"empty_callable": return not dictionary_key and value.size() == 1
		"reference":
			return not dictionary_key and value.size() == 3 and value.get("key") is String and references.has(value.key) and Checkpoint.integer(value.get("type")) and typeof(references[value.key]) == int(value.type)
		"node":
			return not dictionary_key and value.size() == 2 and Checkpoint.integer(value.get("index")) and int(value.index) < nodes.size()
		"atom":
			if version != VERSION or not _valid_atom(value): return false
			return not dictionary_key or bytes_to_var(Marshalls.base64_to_raw(value["bytes"])) != null
		"value":
			if value.size() != 2 or not Checkpoint.valid_wire(value.get("wire")): return false
			var decoded: Variant = Checkpoint.unwire(value.wire)
			return not dictionary_key or decoded != null and not (decoded is Dictionary or decoded is Array)
	return false

static func _decode(value: Dictionary, nodes: Array, references: Dictionary) -> Variant:
	match str(value.kind):
		"infinity": return INF if int(value.sign) > 0 else -INF
		"empty_callable": return Callable()
		"reference": return references[value.key]
		"node": return nodes[int(value.index)]
		"atom": return bytes_to_var(Marshalls.base64_to_raw(value["bytes"]))
		"value": return Checkpoint.unwire(value.wire)
	return null
## Read one pure descriptor field before binding original object references.
## This never resolves a Node, holder or callable and never mutates any owner.
static func peek_values(snapshot: Variant, field: String, expected: Dictionary = {}) -> Dictionary:
	if not snapshot is Dictionary or snapshot.size() != 4 or not Checkpoint.integer(snapshot.get("version"), 1) or int(snapshot.version) not in [1, VERSION] or not snapshot.get("nodes") is Array or snapshot.nodes.size() > LIMIT:
		return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	var checked := Checkpoint.validate_context(snapshot.get("context"), expected)
	if not checked.ok: return checked
	var root: Variant = snapshot.get("root")
	if not root is Dictionary or root.size() != 2 or root.get("kind") != "node" or not Checkpoint.integer(root.get("index")) or int(root.index) >= snapshot.nodes.size(): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	var node: Variant = snapshot.nodes[int(root.index)]
	if not node is Dictionary or node.size() != 2 or node.get("kind") != "dictionary" or not node.get("entries") is Array or node.entries.size() > LIMIT: return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	var selected: Variant = null
	var budget := {"left": LIMIT}
	for pair: Variant in node.entries:
		if not pair is Array or pair.size() != 2: return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
		var key: Dictionary = _peek_value(pair[0], snapshot.nodes, [], 0, budget, int(snapshot.version))
		if not key.ok: return key
		if key.value == field:
			if selected != null: return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
			selected = pair[1]
	if selected == null: return Runtime.fail("MISSING_REGION_REFERENCE_VALUES")
	return _peek_value(selected, snapshot.nodes, [], 0, budget, int(snapshot.version))

static func _peek_value(value: Variant, nodes: Array, ancestors: Array, depth: int, budget: Dictionary, version: int = 1) -> Dictionary:
	budget["left"] = int(budget.left) - 1
	if depth > 48 or int(budget.left) < 0 or not value is Dictionary: return Runtime.fail("INVALID_REGION_REFERENCE_VALUES")
	if value.get("kind") == "atom":
		if version != VERSION or not _valid_atom(value): return Runtime.fail("INVALID_REGION_REFERENCE_VALUES")
		return Runtime.ok("", {"value": bytes_to_var(Marshalls.base64_to_raw(value["bytes"]))})
	if value.get("kind") == "value":
		if value.size() != 2 or not Checkpoint.valid_wire(value.get("wire")): return Runtime.fail("INVALID_REGION_REFERENCE_VALUES")
		return Runtime.ok("", {"value": Checkpoint.unwire(value.wire)})
	if value.get("kind") == "reference":
		# Only an original Object reference is admitted as a symbol. Nodes, holders and callables are never resolved in peek.
		if value.size() != 3 or not value.has("key") or not value.has("type") or not value.get("key") is String or str(value.key).is_empty() or str(value.key).length() > 4096 or not Checkpoint.integer(value.get("type")) or int(value.type) != TYPE_OBJECT:
			return Runtime.fail("INVALID_REGION_REFERENCE_VALUES")
		return Runtime.ok("", {"value": {"@region_reference": str(value.key), "type": TYPE_OBJECT}})
	if value.size() != 2 or value.get("kind") != "node" or not Checkpoint.integer(value.get("index")) or int(value.index) >= nodes.size() or ancestors.has(int(value.index)):
		return Runtime.fail("INVALID_REGION_REFERENCE_VALUES")
	var node: Variant = nodes[int(value.index)]
	if not node is Dictionary or node.size() != 2 or node.get("kind") not in ["dictionary", "array"] or not node.get("entries") is Array or node.entries.size() > LIMIT:
		return Runtime.fail("INVALID_REGION_REFERENCE_VALUES")
	var next := ancestors + [int(value.index)]
	var result: Variant = {} if node.kind == "dictionary" else []
	for entry: Variant in node.entries:
		if node.kind == "dictionary":
			if not entry is Array or entry.size() != 2: return Runtime.fail("INVALID_REGION_REFERENCE_VALUES")
			var key: Dictionary = _peek_value(entry[0], nodes, next, depth + 1, budget, version)
			var item: Dictionary = _peek_value(entry[1], nodes, next, depth + 1, budget, version)
			if not key.ok or not item.ok or key.value == null or key.value is Array or key.value is Dictionary or result.has(key.value): return Runtime.fail("INVALID_REGION_REFERENCE_VALUES")
			result[key.value] = item.value
		else:
			var item: Dictionary = _peek_value(entry, nodes, next, depth + 1, budget, version)
			if not item.ok: return item
			result.append(item.value)
	return Runtime.ok("", {"value": result})
## Validate the entire graph and its original identity manifest without Nodes
## or holder copies. Symbolic values are used only for the caller's schema check.
static func validate_for_bind(snapshot: Variant, reference_validator: Callable, expected: Dictionary = {}) -> Dictionary:
	if not reference_validator.is_valid() or not snapshot is Dictionary or snapshot.size() != 4 or not Checkpoint.integer(snapshot.get("version"), 1) or int(snapshot.version) not in [1, VERSION] or not snapshot.get("nodes") is Array or snapshot.nodes.size() > LIMIT:
		return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	var checked := Checkpoint.validate_context(snapshot.get("context"), expected)
	if not checked.ok: return checked
	var nodes: Array = snapshot.nodes
	var reference_types := {}
	if not _valid_bind_value(snapshot.get("root"), nodes, reference_validator, reference_types, false, int(snapshot.version)): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	for node: Variant in nodes:
		if not node is Dictionary or node.size() != 2 or node.get("kind") not in ["dictionary", "array"] or not node.get("entries") is Array or node.entries.size() > LIMIT:
			return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
		for entry: Variant in node.entries:
			if node.kind == "dictionary":
				if not entry is Array or entry.size() != 2 or not _valid_bind_value(entry[0], nodes, reference_validator, reference_types, true, int(snapshot.version)) or not _valid_bind_value(entry[1], nodes, reference_validator, reference_types, false, int(snapshot.version)): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
			elif not _valid_bind_value(entry, nodes, reference_validator, reference_types, false, int(snapshot.version)): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	var decoded: Array = []
	for node: Dictionary in nodes: decoded.append({} if node.kind == "dictionary" else [])
	var symbols := {}
	for key: String in reference_types: symbols[key] = {"@region_reference": key, "type": int(reference_types[key])}
	for index: int in nodes.size():
		var node: Dictionary = nodes[index]
		if node.kind == "dictionary":
			for pair: Array in node.entries:
				var key: Variant = _decode(pair[0], decoded, symbols)
				if decoded[index].has(key): return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
				decoded[index][key] = _decode(pair[1], decoded, symbols)
		else:
			for entry: Dictionary in node.entries: decoded[index].append(_decode(entry, decoded, symbols))
	var roots: Variant = _decode(snapshot.root, decoded, symbols)
	if not roots is Dictionary: return Runtime.fail("INVALID_REGION_OWNER_SNAPSHOT")
	return Runtime.ok("", {"roots": roots, "context": checked.context, "reference_types": reference_types, "symbols": symbols,
		"graph_hash": Checkpoint.state_hash({"graph": snapshot}), "graph_prepared": true})

static func _valid_bind_value(value: Variant, nodes: Array, validator: Callable, reference_types: Dictionary, dictionary_key: bool = false, version: int = 1) -> bool:
	if not value is Dictionary: return false
	if value.get("kind") != "reference": return _valid_value(value, nodes, {}, dictionary_key, version)
	if dictionary_key or value.size() != 3 or not value.get("key") is String or not Checkpoint.integer(value.get("type")) or str(value.key).is_empty() or str(value.key).length() > 4096: return false
	var key := str(value.key)
	var kind := int(value.type)
	if reference_types.has(key) and int(reference_types[key]) != kind: return false
	var admitted: Variant = validator.call(key, kind)
	if not admitted is bool or not admitted: return false
	reference_types[key] = kind
	return true

## The number a reference is looked for by: a container's `_shape`, an object's own id; the callables share one.
static func _reference_shape(value: Variant) -> int:
	if value is Dictionary or value is Array: return _shape(value)
	if value is Object: return int(value.get_instance_id())
	return -1

## The reference keys by `_reference_shape`, each list in the order of `references`.
static func _reference_shapes(references: Dictionary) -> Dictionary:
	var shapes := {}
	for key: String in references:
		var shape := _reference_shape(references[key])
		var listed: Variant = shapes.get(shape)
		if listed == null: shapes[shape] = [key]
		else: listed.append(key)
	return shapes

## The index of `value` among the containers this graph has encoded, or -1. `graph.seen` keeps them in order; `shapes`
## (made here) lists their indexes by `_shape`.
static func _seen_node(graph: Dictionary, value: Variant) -> int:
	var listed: Variant = graph.get("shapes", {}).get(_shape(value))
	if listed == null: return -1
	for index: int in listed:
		if is_same(graph.seen[index], value): return index
	return -1

static func _note_node(graph: Dictionary, value: Variant) -> void:
	if not graph.has("shapes"): graph["shapes"] = {}
	var shape := _shape(value)
	var listed: Variant = graph.shapes.get(shape)
	if listed == null: graph.shapes[shape] = [graph.seen.size()]
	else: listed.append(graph.seen.size())
	graph.seen.append(value)

static func _encode_bind_roots(value: Variant, graph: Dictionary, depth: int) -> Dictionary:
	if depth > 48:
		graph["error"] = "REGION_OWNER_DEPTH"
		return {}
	if value is Dictionary and value.size() == 2 and value.get("@region_reference") is String and Checkpoint.integer(value.get("type")):
		var kind := int(value.type)
		if kind not in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_DICTIONARY, TYPE_ARRAY] or str(value["@region_reference"]).is_empty():
			graph["error"] = "INVALID_REGION_REFERENCE"
			return {}
		return {"kind": "reference", "key": str(value["@region_reference"]), "type": kind}
	if value is float and (value == INF or value == -INF): return {"kind": "infinity", "sign": 1 if value == INF else -1}
	if value is Callable and value.is_null(): return {"kind": "empty_callable"}
	if value is Object or value is Callable or value is Signal:
		graph["error"] = "UNBOUND_REGION_REFERENCE"
		return {}
	if value is Dictionary or value is Array:
		var seen_index := _seen_node(graph, value)
		if seen_index >= 0: return {"kind": "node", "index": seen_index}
		if graph.nodes.size() >= LIMIT or value.size() > LIMIT:
			graph["error"] = "REGION_OWNER_LIMIT"
			return {}
		var index: int = graph.nodes.size()
		_note_node(graph, value)
		var node := {"kind": "dictionary" if value is Dictionary else "array", "entries": []}
		graph.nodes.append(node)
		if value is Dictionary:
			for key: Variant in value:
				if key == null or key is Object or key is Dictionary or key is Array or key is Callable or key is Signal or not Checkpoint.supported(key):
					graph["error"] = "INVALID_REGION_OWNER_KEY"
					return {}
				node.entries.append([_encode_bind_roots(key, graph, depth + 1), _encode_bind_roots(value[key], graph, depth + 1)])
		else:
			for entry: Variant in value: node.entries.append(_encode_bind_roots(entry, graph, depth + 1))
		return {"kind": "node", "index": index}
	if not Checkpoint.supported(value):
		graph["error"] = "UNSUPPORTED_REGION_OWNER_VALUE"
		return {}
	return {"kind": "atom", "bytes": Marshalls.raw_to_base64(var_to_bytes(value))}

static func capture_bind_roots(roots: Dictionary, context: Dictionary) -> Dictionary:
	var checked := Checkpoint.validate_context(context)
	if not checked.ok: return checked
	var graph := {"nodes": [], "seen": [], "error": ""}
	var encoded := _encode_bind_roots(roots, graph, 0)
	if not str(graph.error).is_empty(): return Runtime.fail(str(graph.error))
	var snapshot: Dictionary = {"version": VERSION, "context": context.duplicate(true), "root": encoded, "nodes": graph.nodes}
	return Runtime.ok("", {"state": snapshot})

## v1 value/wire descriptors remain validated unchanged; v2 atoms avoid JSON numeric coercion.
static func _valid_atom(value: Dictionary) -> bool:
	if value.size() != 2 or value.get("kind") != "atom" or not value.get("bytes") is String or str(value["bytes"]).length() > 44739244: return false
	var raw: PackedByteArray = Marshalls.base64_to_raw(value["bytes"])
	if raw.size() < 4 or raw.size() > MAX_ATOM_BYTES or Marshalls.raw_to_base64(raw) != value["bytes"]: return false
	var kind: int = int(raw.decode_u32(0)) & 65535
	if kind in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_DICTIONARY, TYPE_ARRAY]: return false
	# The no-object decoder and original supported-value guard both remain mandatory.
	var decoded: Variant = bytes_to_var(raw)
	return not (decoded is Dictionary or decoded is Array or decoded is Object or decoded is Callable or decoded is Signal) \
		and Checkpoint.supported(decoded) and var_to_bytes(decoded) == raw
