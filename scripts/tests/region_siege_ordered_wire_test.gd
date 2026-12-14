extends SceneTree
## The siege hash orders and wires a value in one pass (2026-12-10, plan A of reports/raid-day-cost-plan-20261209.md):
## RegionBattle._siege_ordered_wire(value) must give the same bytes as SiegeCheckpoint.wire(RegionBattle._siege_order(value)),
## the two passes it replaced, so every stored siege source hash, event witness and party proof still matches. Checks, on
## 3,000 seeded random values (nested Dictionaries and Arrays; int, float, String, StringName, bool, null, Vector2i and
## Vector2 keys and values; packed arrays; empty containers; keys inserted in random order) and on a few fixed shapes:
## - the encoded bytes are equal, and _siege_hash equals the old formula;
## - the same content inserted in another key order hashes the same; an int and a float of the same value do not.
## Also prints both timings on one siege-sized value. Output: REGION_SIEGE_ORDERED_WIRE_PASS; quit(1) on a failure.
const RegionBattle = preload("res://scripts/region_lab/region_gameplay_battle.gd")
const SiegeCheckpoint = preload("res://scripts/terrain_lab/site_region_checkpoint.gd")

var checks := 0
var _rng := RandomNumberGenerator.new()

func _initialize() -> void:
	_run()

func _fail(message: String, detail: Variant = null) -> void:
	push_error("REGION_SIEGE_ORDERED_WIRE_FAIL: %s %s" % [message, str(detail).left(600)])
	quit(1)

func _old_bytes(value: Variant) -> PackedByteArray:
	return var_to_bytes(SiegeCheckpoint.wire(RegionBattle._siege_order(value)))

func _old_hash(value: Variant) -> String:
	return Marshalls.raw_to_base64(_old_bytes(value)).sha256_text()

func _leaf() -> Variant:
	match _rng.randi_range(0, 9):
		0: return _rng.randi_range(-5, 5)
		1: return _rng.randf_range(-1000.0, 1000.0)
		2: return float(_rng.randi_range(-3, 3))
		3: return "k%d" % _rng.randi_range(0, 30)
		4: return StringName("s%d" % _rng.randi_range(0, 5))
		5: return _rng.randi_range(0, 1) == 1
		6: return null
		7: return Vector2i(_rng.randi_range(-4, 4), _rng.randi_range(-4, 4))
		8: return Vector2(_rng.randf(), _rng.randf())
		_: return PackedInt32Array([_rng.randi_range(0, 9), _rng.randi_range(0, 9)]) if _rng.randi_range(0, 1) == 0 else PackedStringArray(["a", "b%d" % _rng.randi_range(0, 3)])

func _key() -> Variant:
	match _rng.randi_range(0, 5):
		0: return _rng.randi_range(-20, 20)
		1: return float(_rng.randi_range(-20, 20)) + (0.5 if _rng.randi_range(0, 1) == 1 else 0.0)
		2: return StringName("n%d" % _rng.randi_range(0, 40))
		3: return Vector2i(_rng.randi_range(0, 6), _rng.randi_range(0, 6))
		_: return "%s%d" % ["abcdefgh"[_rng.randi_range(0, 7)], _rng.randi_range(0, 300)]

func _value(depth: int) -> Variant:
	if depth <= 0 or _rng.randi_range(0, 3) == 0: return _leaf()
	if _rng.randi_range(0, 1) == 0:
		var listed: Array = []
		for _index: int in _rng.randi_range(0, 5): listed.append(_value(depth - 1))
		return listed
	var mapped: Dictionary = {}
	for _index: int in _rng.randi_range(0, 9): mapped[_key()] = _value(depth - 1)
	return mapped

## The same content with every Dictionary's keys inserted in reverse order.
func _reversed(value: Variant) -> Variant:
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.reverse()
		var mapped: Dictionary = {}
		for key: Variant in keys: mapped[key] = _reversed(value[key])
		return mapped
	if value is Array:
		var listed: Array = []
		for entry: Variant in value: listed.append(_reversed(entry))
		return listed
	return value

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition: return true
	_fail(message, detail)
	return false

## 1, 1.0, "1" and &"1" as keys, set one by one (a literal refuses them as one key at parse time).
func _mixed_keys() -> Dictionary:
	var mixed := {}
	mixed[1] = "x"
	mixed[1.0] = "y"
	mixed["1"] = "z"
	mixed[&"1"] = "w"
	mixed[2.5] = "v"
	return mixed

func _run() -> void:
	_rng.seed = 20261210
	var fixed: Array = [{}, [], {"a": {}}, [[], {}], _mixed_keys(), {Vector2i(1, 2): [1, 2.5, "3"]},
		{"holder": "person:4", "items": ["a", "b"]}, {"n": 1}, {"n": 1.0}, PackedByteArray([1, 2, 3]), 7, 7.25, "text", null]
	for value: Variant in fixed:
		if not _ok(var_to_bytes(RegionBattle._siege_ordered_wire(value)) == _old_bytes(value), "a fixed shape encodes the same", value): return
	for round: int in range(3000):
		var value: Variant = _value(4)
		if not _ok(var_to_bytes(RegionBattle._siege_ordered_wire(value)) == _old_bytes(value), "a random value encodes the same (round %d)" % round, value): return
		if not _ok(RegionBattle._siege_hash(value) == _old_hash(value), "a random value hashes the same (round %d)" % round, value): return
		if not _ok(RegionBattle._siege_hash(_reversed(value)) == RegionBattle._siege_hash(value), "another key order hashes the same (round %d)" % round, value): return
	print("REGION_SIEGE_ORDERED_WIRE OK: 3000 random values and %d fixed shapes encode and hash the same" % fixed.size())
	if not _ok(RegionBattle._siege_hash({"n": 1}) != RegionBattle._siege_hash({"n": 1.0}), "an int and a float of the same value differ"): return

	# A siege-sized value: 40 bodies of 15 fields, 120 structures with parts.
	var big := {"bodies": {}, "structures": {}}
	for person: int in range(1, 41):
		big.bodies[str(person)] = {"person_id": person, "faction": person % 2, "cell": [person, person], "moving_from": [0, 0], "moving_to": [0, 0],
			"surface": 1, "hp": 0.75, "ko": 0.0, "captive": false, "moving": false, "team_id": 3, "order": 0, "commander": -1, "role": "soldier", "holder_sha256": "0".repeat(64)}
	for feature: int in range(120):
		big.structures["f%d" % feature] = {"kind": "house", "owner_faction": 1, "sha256": "1".repeat(64), "parts": {"wall": "2".repeat(64), "roof": "3".repeat(64)}}
	var began := Time.get_ticks_usec()
	var old_hash := _old_hash(big)
	var old_usec := Time.get_ticks_usec() - began
	began = Time.get_ticks_usec()
	var new_hash := RegionBattle._siege_hash(big)
	var new_usec := Time.get_ticks_usec() - began
	if not _ok(old_hash == new_hash, "the siege-sized value hashes the same"): return
	print("REGION_SIEGE_ORDERED_WIRE siege-sized value: two passes %.1f ms, one pass %.1f ms" % [old_usec / 1000.0, new_usec / 1000.0])
	print("REGION_SIEGE_ORDERED_WIRE_PASS checks=%d" % checks)
	quit(0)
