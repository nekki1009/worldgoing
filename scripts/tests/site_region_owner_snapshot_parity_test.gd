extends SceneTree
## The owner snapshot codec gives the same references and the same encoding as its first, plain form (2026-12-01).
## The codec must know a container it has met before (an alias, a cycle, a registered reference). Identity has no hash in
## GDScript, so the first form read every container met so far: the square of a Site's size, in every checkpoint capture.
## SiteRegionOwnerSnapshot now looks among the containers of the same cheap `_shape` only and builds a path's text on the
## way down. This test keeps the first form (`_old_*`, copied as it was) and compares, value for value and in order:
## - register_tree: the keys in their order and the very containers they name, on trees with aliases, cycles, empty and
##   equal containers, String / StringName / int / float / Vector2i steps, unsupported keys, the delivery alias fields of
##   a Site's team supply, a chain deeper than the limit, a packaged scenario's own Site files, and a random tree of
##   about six thousand containers with aliases and cycles;
## - _encode (with references, objects and callables, the first registered key winning) and _encode_bind_roots: the
##   root, every node and the error, also for an unbound reference;
## and prints both forms' times on the random tree.
## `-- --module=<res path>` compares another copy of the codec (a candidate) instead of the project's own.
## Output: SITE_REGION_OWNER_SNAPSHOT_PARITY_PASS on success; quit(1) on any failure.
const Checkpoint = preload("res://scripts/terrain_lab/site_region_checkpoint.gd")
const LIMIT := 100000

var checks := 0
var module: Script

func _initialize() -> void:
	_run()

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	if condition:
		checks += 1
		return true
	push_error("SITE_REGION_OWNER_SNAPSHOT_PARITY_FAIL: %s %s" % [message, str(detail).left(600) if detail != null else ""])
	quit(1)
	return false

# --- The first form, as it was -------------------------------------------------------------------------------------------
func _old_register_tree(references: Dictionary, prefix: String, value: Variant, path: Array, seen: Array, depth: int) -> void:
	if depth > 48 or not (value is Dictionary or value is Array): return
	for original: Variant in seen:
		if is_same(original, value): return
	seen.append(value)
	references[prefix + ":" + JSON.stringify(Checkpoint.wire(path))] = value
	if value is Dictionary:
		for key: Variant in value:
			if not Checkpoint.supported(key): continue
			if prefix == "site" and path.size() == 3 and str(path[0]) == "team_supply" and str(path[2]) == "delivery" and str(key) in module.DELIVERY_ALIAS_FIELDS: continue
			_old_register_tree(references, prefix, value[key], path + [key], seen, depth + 1)
	else:
		for index: int in value.size(): _old_register_tree(references, prefix, value[index], path + [index], seen, depth + 1)

func _old_reference_value(value: Variant) -> bool:
	if value is Object: return is_instance_valid(value)
	if value is Callable: return value.is_valid()
	return value is Dictionary or value is Array

func _old_encode(value: Variant, references: Dictionary, graph: Dictionary, depth: int, allow_reference: bool = true) -> Dictionary:
	if depth > 48:
		graph["error"] = "REGION_OWNER_DEPTH"
		return {}
	if value is float and (value == INF or value == -INF): return {"kind": "infinity", "sign": 1 if value == INF else -1}
	if value is Callable and value.is_null(): return {"kind": "empty_callable"}
	if allow_reference and _old_reference_value(value):
		for key: String in references:
			if is_same(value, references[key]): return {"kind": "reference", "key": key, "type": typeof(value)}
	if value is Object or value is Callable or value is Signal:
		graph["error"] = "UNBOUND_REGION_REFERENCE"
		return {}
	if value is Dictionary or value is Array:
		for index: int in graph.seen.size():
			if is_same(graph.seen[index], value): return {"kind": "node", "index": index}
		if graph.nodes.size() >= LIMIT or value.size() > LIMIT:
			graph["error"] = "REGION_OWNER_LIMIT"
			return {}
		var index: int = graph.nodes.size()
		graph.seen.append(value)
		var node := {"kind": "dictionary" if value is Dictionary else "array", "entries": []}
		graph.nodes.append(node)
		if value is Dictionary:
			for key: Variant in value:
				if key == null or key is Object or key is Dictionary or key is Array or key is Callable or key is Signal or not Checkpoint.supported(key):
					graph["error"] = "INVALID_REGION_OWNER_KEY"
					return {}
				node.entries.append([_old_encode(key, references, graph, depth + 1), _old_encode(value[key], references, graph, depth + 1)])
		else:
			for entry: Variant in value: node.entries.append(_old_encode(entry, references, graph, depth + 1))
		return {"kind": "node", "index": index}
	if not Checkpoint.supported(value):
		graph["error"] = "UNSUPPORTED_REGION_OWNER_VALUE"
		return {}
	return {"kind": "atom", "bytes": Marshalls.raw_to_base64(var_to_bytes(value))}

func _old_encode_bind_roots(value: Variant, graph: Dictionary, depth: int) -> Dictionary:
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
		for index: int in graph.seen.size():
			if is_same(graph.seen[index], value): return {"kind": "node", "index": index}
		if graph.nodes.size() >= LIMIT or value.size() > LIMIT:
			graph["error"] = "REGION_OWNER_LIMIT"
			return {}
		var index: int = graph.nodes.size()
		graph.seen.append(value)
		var node := {"kind": "dictionary" if value is Dictionary else "array", "entries": []}
		graph.nodes.append(node)
		if value is Dictionary:
			for key: Variant in value:
				if key == null or key is Object or key is Dictionary or key is Array or key is Callable or key is Signal or not Checkpoint.supported(key):
					graph["error"] = "INVALID_REGION_OWNER_KEY"
					return {}
				node.entries.append([_old_encode_bind_roots(key, graph, depth + 1), _old_encode_bind_roots(value[key], graph, depth + 1)])
		else:
			for entry: Variant in value: node.entries.append(_old_encode_bind_roots(entry, graph, depth + 1))
		return {"kind": "node", "index": index}
	if not Checkpoint.supported(value):
		graph["error"] = "UNSUPPORTED_REGION_OWNER_VALUE"
		return {}
	return {"kind": "atom", "bytes": Marshalls.raw_to_base64(var_to_bytes(value))}

# --- Comparisons ---------------------------------------------------------------------------------------------------------
## Both forms register `value` under `prefix`: the same keys in the same order, naming the very same containers.
## Returns [old milliseconds, new milliseconds, references], or [] after a failure.
func _same_register(label: String, prefix: String, value: Variant) -> Array:
	var old := {}
	var began := Time.get_ticks_usec()
	_old_register_tree(old, prefix, value, [], [], 0)
	var middle := Time.get_ticks_usec()
	var now := {}
	module.register_tree(now, prefix, value)
	var ended := Time.get_ticks_usec()
	if not _ok(old.size() == now.size(), "%s: as many references" % label, [old.size(), now.size()]): return []
	var old_keys: Array = old.keys()
	var now_keys: Array = now.keys()
	for index: int in old_keys.size():
		if old_keys[index] != now_keys[index]:
			_ok(false, "%s: reference %d has the same key" % [label, index], [old_keys[index], now_keys[index]])
			return []
		if not is_same(old[old_keys[index]], now[now_keys[index]]):
			_ok(false, "%s: reference %s names the same container" % [label, str(old_keys[index])])
			return []
	checks += 1
	return [(middle - began) / 1000.0, (ended - middle) / 1000.0, now]

## Both forms encode `roots` with `references`: the same root, nodes and error. Returns [old ms, new ms] or [].
func _same_encode(label: String, roots: Variant, references: Dictionary, allow_reference: bool = false) -> Array:
	var old_graph := {"nodes": [], "seen": [], "error": ""}
	var began := Time.get_ticks_usec()
	var old_root := _old_encode(roots, references, old_graph, 0, allow_reference)
	var middle := Time.get_ticks_usec()
	var now_graph := {"nodes": [], "seen": [], "error": ""}
	var now_root: Dictionary = module._encode(roots, references, now_graph, 0, allow_reference)
	var ended := Time.get_ticks_usec()
	if not _ok(str(old_graph.error) == str(now_graph.error), "%s: the same error" % label, [old_graph.error, now_graph.error]): return []
	if not _ok(old_root == now_root and var_to_bytes(old_root) == var_to_bytes(now_root), "%s: the same root" % label, [old_root, now_root]): return []
	if not _ok(old_graph.nodes.size() == now_graph.nodes.size(), "%s: as many nodes" % label, [old_graph.nodes.size(), now_graph.nodes.size()]): return []
	for index: int in old_graph.nodes.size():
		if old_graph.nodes[index] != now_graph.nodes[index]:
			_ok(false, "%s: node %d is the same" % [label, index], [old_graph.nodes[index], now_graph.nodes[index]])
			return []
	if not _ok(var_to_bytes(old_graph.nodes) == var_to_bytes(now_graph.nodes), "%s: the nodes are the same bytes" % label): return []
	return [(middle - began) / 1000.0, (ended - middle) / 1000.0]

func _same_bind_roots(label: String, roots: Variant) -> bool:
	var old_graph := {"nodes": [], "seen": [], "error": ""}
	var old_root := _old_encode_bind_roots(roots, old_graph, 0)
	var now_graph := {"nodes": [], "seen": [], "error": ""}
	var now_root: Dictionary = module._encode_bind_roots(roots, now_graph, 0)
	return _ok(str(old_graph.error) == str(now_graph.error) and old_root == now_root and var_to_bytes(old_graph.nodes) == var_to_bytes(now_graph.nodes), "%s: the bind roots encode the same" % label, [old_graph.error, now_graph.error])

## A random tree of about `wanted` containers; one child in twenty is a container made earlier (an alias).
func _random_tree(rng: RandomNumberGenerator, wanted: int) -> Dictionary:
	var made: Array = []
	var root := {}
	made.append(root)
	var open: Array = [root]
	while made.size() < wanted and not open.is_empty():
		var parent: Variant = open[rng.randi_range(0, open.size() - 1)]
		var child: Variant
		if made.size() > 10 and rng.randi_range(0, 19) == 0: child = made[rng.randi_range(0, made.size() - 1)]
		else:
			var kind := rng.randi_range(0, 5)
			if kind == 0: child = {}
			elif kind == 1: child = []
			elif kind == 2: child = [rng.randi_range(0, 127), rng.randi_range(0, 127)]
			elif kind == 3: child = {"hp": 100.0, "state": "idle", "cell": [rng.randi_range(0, 127), rng.randi_range(0, 127)]}
			elif kind == 4: child = {"person_id": made.size(), "cargo": {}, "orders": []}
			else: child = [rng.randf(), "text %d" % rng.randi_range(0, 9), null, true]
			made.append(child)
			for inner: Variant in (child.values() if child is Dictionary else child):
				if inner is Dictionary or inner is Array: made.append(inner)
			open.append(child)
		if parent is Dictionary: parent["k%d" % parent.size()] = child
		else: parent.append(child)
		if parent.size() > 12: open.erase(parent)
	return root

func _method() -> void:
	pass

func _run() -> void:
	var path := "res://scripts/terrain_lab/site_region_owner_snapshot.gd"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--module="): path = argument.get_slice("=", 1)
	module = load(path) as Script
	if not _ok(module != null, "the codec loads from %s" % path): return

	# Aliases, a cycle, empty and equal containers.
	var shared := {"a": 1}
	var loop := {}
	loop["self"] = loop
	loop["list"] = [loop, [loop]]
	var empty_dictionary := {}
	var empty_array := []
	var pair := [1, 2]
	var plain := {"x": shared, "y": [shared, shared], "z": {"deep": [1, 2, [3, shared]]}, "loop": loop,
		"empties": [{}, {}, [], [], empty_dictionary, empty_array, empty_dictionary, empty_array, [{}], [[]]],
		"pairs": [[1, 2], [1, 2], pair, [1, 2], pair, [1.0, 2.0], [1, 2, 3], [1, 2, 3, 4], [1, 2, 3, 5], [0, 2, 3, 4]]}
	if _same_register("aliases", "site", plain).is_empty(): return
	if _same_register("aliases under a person", "person:7:body", plain).is_empty(): return
	# Steps of every kind: a String and a StringName of the same text, an int and a float of the same number.
	var holder := RefCounted.new()
	var steps := {"text": {"k": [[1]]}, "name": {&"k": [[1]]}, "whole": {1: [[1]], -3: {}}, "real": {1.0: [[1]], 2.5: {}},
		"cell": {Vector2i(1, 2): {"in": []}, Vector2(0.5, 1.5): []}, "flag": {true: [], false: {}}, "none": {null: []},
		"unsupported": {holder: {"never": []}, NAN: [1]}, "quote": {"a\"b\\c": [], "中文": [], "": {}}, 7: [[], {}]}
	if _same_register("steps", "site", steps).is_empty(): return
	# The delivery alias fields of a Site's team supply are passed over under "site" only.
	var delivery := {"recipe": {"grain": 2}}
	for field: Variant in module.DELIVERY_ALIAS_FIELDS: delivery[field] = {"alias": [1]}
	var supply := {"team_supply": {"7": {"delivery": delivery, "stock": {"grain": 5}}, "8": {"delivery": {}}}, "other": {"7": {"delivery": delivery.duplicate(true)}}}
	var supplied := _same_register("team supply", "site", supply)
	if supplied.is_empty(): return
	var others := _same_register("team supply under another name", "body", supply)
	if others.is_empty(): return
	if not _ok(supplied[2].size() < others[2].size(), "the alias fields are passed over under site only", [supplied[2].size(), others[2].size()]): return
	# Deeper than the limit.
	var chain: Array = []
	var tip: Array = chain
	for level: int in range(60):
		var next: Array = [level]
		tip.append(next)
		tip = next
	var deep := _same_register("a chain of sixty", "site", chain)
	if deep.is_empty(): return
	if not _ok(deep[2].size() == 49, "the walk stops at the limit", deep[2].size()): return
	# A value that is no container registers nothing.
	if _same_register("a plain value", "site", 5).is_empty(): return

	# A packaged scenario's own Site files.
	var package: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/scenarios/demo_a/demo_a.json"))
	var read := 0
	var containers := 0
	if package is Dictionary and package.get("files") is Array:
		for entry: Variant in package.files:
			var file := str(entry.get("path", "")) if entry is Dictionary else str(entry)
			if not file.ends_with(".json") or read >= 6: continue
			var body: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/scenarios/demo_a".path_join(file)))
			if not (body is Dictionary or body is Array): continue
			var compared := _same_register("package file %s" % file, "site", body)
			if compared.is_empty(): return
			read += 1
			containers += compared[2].size()
	if not _ok(read >= 1 and containers > 500, "the packaged scenario's files were compared (%d files, %d containers)" % [read, containers]): return

	# A random tree with aliases.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261201
	var tree := _random_tree(rng, 6000)
	var timed := _same_register("the random tree", "site", tree)
	if timed.is_empty(): return
	print("SITE_REGION_OWNER_SNAPSHOT_PARITY register_tree: %d references; first form %.1f ms, now %.1f ms" % [timed[2].size(), timed[0], timed[1]])

	# Encoding with references: registered containers, objects and callables; the first registered key wins.
	var body_a := {"person_id": 11, "hp": 80.0, "cargo": {"grain": 2}}
	var site := {"people": [body_a, {"person_id": 12, "hp": 80.0, "cargo": {"grain": 2}}], "stock": {"grain": 9}, "cells": [[1, 2], [1, 2]]}
	var owner := RefCounted.new()
	var stranger := RefCounted.new()
	var references := {"lab": owner, "callback:occupied": Callable(self, "_method")}
	module.register_tree(references, "person:11:body", body_a)
	module.register_tree(references, "site", site)
	var local := [1, 2]
	var roots := {"version": 1, "owner": owner, "callback": Callable(self, "_method"), "nothing": Callable(), "far": INF, "near": -INF,
		"body": body_a, "cargo": body_a.cargo, "other": site.people[1], "stock": site.stock, "cell": site.cells[1], "copy": [1, 2],
		"local": local, "again": local, "nested": [local, {"deep": local}], "site": site, "text": "文字", "number": 1.5, "whole": 3, "name": &"n", "at": Vector2i(3, 4)}
	if _same_encode("references", roots, references).is_empty(): return
	if _same_encode("references allowed at the root", site, references, true).is_empty(): return
	# The other order of registration: the Site first, then the person.
	var reversed := {"lab": owner}
	module.register_tree(reversed, "site", site)
	module.register_tree(reversed, "person:11:body", body_a)
	if _same_encode("references registered the other way", roots, reversed).is_empty(): return
	# An object nobody registered, a callable nobody registered, an unsupported key: the same refusal.
	if _same_encode("an unbound object", {"a": [1], "who": stranger, "b": [2]}, references).is_empty(): return
	if _same_encode("an unbound callable", {"a": [1], "call": func() -> void: pass}, references).is_empty(): return
	if _same_encode("an object key", {"a": {owner: 1}}, references).is_empty(): return
	if _same_encode("a deep chain", {"chain": chain}, references).is_empty(): return
	if _same_encode("a cycle", {"loop": loop, "plain": plain}, references).is_empty(): return
	# The random tree: its own references, then encoded as roots that hold registered containers and copies.
	var big_references: Dictionary = timed[2]
	big_references["lab"] = owner
	# (The tree has cycles: an alias may be an ancestor. It is never copied deep; another tree stands for what no
	# reference names.)
	var apart := _random_tree(rng, 1500)
	var big_roots := {"tree": tree, "apart": apart, "parts": []}
	var listed: Array = big_references.values()
	for index: int in range(0, listed.size(), 37): big_roots.parts.append(listed[index])
	var encoded := _same_encode("the random tree", big_roots, big_references)
	if encoded.is_empty(): return
	print("SITE_REGION_OWNER_SNAPSHOT_PARITY _encode: first form %.1f ms, now %.1f ms" % [encoded[0], encoded[1]])

	# Bind roots.
	if not _same_bind_roots("bind roots", {"a": local, "b": local, "ref": {"@region_reference": "site:[]", "type": TYPE_DICTIONARY}, "far": INF, "empty": Callable(), "tree": plain}): return
	if not _same_bind_roots("bind roots with an object", {"a": [1], "who": stranger}): return
	if not _same_bind_roots("bind roots of the random tree", {"tree": tree, "apart": apart}): return
	print("SITE_REGION_OWNER_SNAPSHOT_PARITY_PASS: ", checks, " checks (", path, ")")
	quit(0)
