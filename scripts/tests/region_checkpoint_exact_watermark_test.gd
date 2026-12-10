extends SceneTree
## A Region checkpoint keeps the Site's exact fire watermark through its JSON settle (2026-12-11).
## RegionCheckpoint.make settles the captured state with the save codec so a reload reads the same values, and an owner
## bind adopts that settled state as the bound original's Site. Godot's JSON reader gives some doubles back one ULP off;
## past 8,192 action seconds one ULP is more than ACTION_TIME_EPSILON. On day 106 of a captain world a band left its lair
## to raid, the lair's bound Site took the settled watermark 9600.57239583388 (bits 40c2c04944444571) against the world
## clock 9600.572395833879 (40c2c04944444570), and the next interval guard refused REGION_OWNER_FIRE_SOURCE at every
## frame. RegionCheckpoint.keep_exact_fire_watermark: the settled watermark takes the captured state's seconds when they
## differ by no more than the validated 1e-8 s and hash the same (12 significant digits); a value read back across an
## integer, any other value, a missing watermark or a non-number field stays as read, so the snapshot still
## authenticates on reload.
## Output: REGION_CHECKPOINT_EXACT_WATERMARK_PASS on success; quit(1) on any failure.
const Checkpoint = preload("res://scripts/terrain_lab/site_region_checkpoint.gd")
const EPOCH := "fire_b851a1eddbc06bff1f69f1159f19635a"
var checks := 0
var failures := 0

func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("REGION_CHECKPOINT_EXACT_WATERMARK_FAIL: " + message)

func _initialize() -> void:
	_run.call_deferred()

func _from_bits(bits: int) -> float:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_s64(0, bits)
	return bytes.decode_double(0)

func _bits(value: Variant) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, float(value))
	return bytes.hex_encode()

func _same(a: Variant, b: Variant) -> bool:
	return var_to_bytes(float(a)) == var_to_bytes(float(b))

func _context(action: float, game: float) -> Dictionary:
	return {"purpose": "region_checkpoint", "mode": "cold_exact", "source_generation": 3, "runtime_revision": 7, "token": "region_exact_watermark",
		"game_seconds": game, "action_seconds": action, "fire_epoch": EPOCH, "fire_sequence": 308134, "interval_complete": true,
		"effects_complete": true, "mode_revision": 2, "backend": "gd", "events": [], "endpoint_payload": {}}

func _state(action: float, game: float) -> Dictionary:
	return {"id": "earth_tw_tm2_121_v1:1172:13250", "minute": 152700, "phase": 0.5333333333,
		"fire_settlement": {"version": 1, "epoch": EPOCH, "sequence": 308134, "action_seconds": action, "game_seconds": game}}

func _run() -> void:
	var exact := _from_bits(0x40c2c04944444570) # 9600.572395833879, the world clock of the witness
	var game := 9162032.0
	var parsed: Variant = JSON.parse_string(JSON.stringify({"value": exact}, "", true, true))
	_check(parsed is Dictionary and not _same(parsed.value, exact), "the witness still reads back off its exact bits through JSON (%s)" % _bits(parsed.value if parsed is Dictionary else 0.0))
	_check(parsed is Dictionary and absf(float(parsed.value) - exact) > TerrainLab.ACTION_TIME_EPSILON, "that is more than the Lab's ACTION_TIME_EPSILON")

	# The settle alone moves the watermark (the defect); make keeps the exact seconds.
	var settled: Dictionary = Checkpoint._json_write_state(_state(exact, game))
	_check(settled.ok and not _same(settled.state.fire_settlement.action_seconds, exact), "the plain JSON settle reads the watermark off its exact bits")
	var state := _state(exact, game)
	var made: Dictionary = Checkpoint.make(state, _context(exact, game), {})
	_check(made.ok, "the checkpoint is made: %s" % str(made.get("code", "")))
	if made.ok:
		var mark: Dictionary = made.state.fire_settlement
		_check(_same(mark.action_seconds, exact), "the checkpoint keeps the exact action seconds (%s)" % _bits(mark.action_seconds))
		_check(_same(mark.game_seconds, game), "the checkpoint keeps the game seconds")
		_check(int(mark.sequence) == 308134 and str(mark.epoch) == EPOCH, "sequence and epoch are as captured")
		_check(not is_same(mark, state.fire_settlement), "the checkpoint's watermark is its own detached dictionary")
		_check(str(made.snapshot.state_hash) == Checkpoint.state_hash(made.state), "the snapshot hash is the hash of the state it carries")
		_check(str(made.snapshot.state_hash) == Checkpoint.state_hash(settled.state), "the hash is the same as the plain settle's (12 significant digits)")
		var written: Variant = JSON.parse_string(JSON.stringify(Checkpoint.wire(made.state), "", true, true))
		_check(written is Dictionary and Checkpoint.state_hash(Checkpoint.unwire(written)) == str(made.snapshot.state_hash), "the written state reads back to the same hash")

	# keep_exact_fire_watermark directly: what it takes and what it leaves.
	var near := _from_bits(0x40c2c04944444571)
	var rows := {
		"within the codec's drift": [exact, near, exact],
		"far beyond 1e-8": [exact, exact + 0.001, exact + 0.001],
		"equal": [exact, exact, exact],
	}
	for name: String in rows:
		var row: Array = rows[name]
		var source := _state(float(row[0]), game)
		var target := _state(float(row[1]), game)
		Checkpoint.keep_exact_fire_watermark(source, target)
		_check(_same(target.fire_settlement.action_seconds, float(row[2])), "%s: action seconds %s" % [name, _bits(target.fire_settlement.action_seconds)])
	# A value the reader moves across an integer keeps the read value: the hash sees the difference.
	var below_one := _from_bits(0x3fefffffffffffff) # 0.9999999999999999
	var boundary_source := _state(below_one, game)
	var boundary_target := _state(1.0, game)
	Checkpoint.keep_exact_fire_watermark(boundary_source, boundary_target)
	_check(_same(boundary_target.fire_settlement.action_seconds, 1.0), "a value read back across an integer stays as read")
	var boundary_made: Dictionary = Checkpoint.make(_state(below_one, game), _context(below_one, game), {})
	if boundary_made.ok:
		var reread: Variant = JSON.parse_string(JSON.stringify(Checkpoint.wire(boundary_made.state), "", true, true))
		_check(reread is Dictionary and Checkpoint.state_hash(Checkpoint.unwire(reread)) == str(boundary_made.snapshot.state_hash), "that checkpoint still reads back to its hash")
	else: _check(false, "the boundary checkpoint is made: %s" % str(boundary_made.get("code", "")))
	var no_source := {"id": "x"}
	var with_mark := _state(near, game)
	Checkpoint.keep_exact_fire_watermark(no_source, with_mark)
	_check(_same(with_mark.fire_settlement.action_seconds, near), "no captured watermark: the settled one stays")
	var no_target := {"id": "x"}
	Checkpoint.keep_exact_fire_watermark(_state(exact, game), no_target)
	_check(not no_target.has("fire_settlement"), "no settled watermark: none is added")
	var text_field := _state(exact, game)
	text_field.fire_settlement.action_seconds = "9600.5"
	var text_target := _state(near, game)
	Checkpoint.keep_exact_fire_watermark(text_field, text_target)
	_check(_same(text_target.fire_settlement.action_seconds, near), "a non-number captured field: the settled one stays")
	var integral := _state(exact, game)
	integral.fire_settlement.game_seconds = 9162032
	var integral_target := _state(near, 9162032.0)
	Checkpoint.keep_exact_fire_watermark(integral, integral_target)
	_check(integral_target.fire_settlement.game_seconds is float and _same(integral_target.fire_settlement.game_seconds, 9162032.0), "an int captured game second equal to the settled float leaves the float")

	if failures == 0:
		print("REGION_CHECKPOINT_EXACT_WATERMARK_PASS checks=%d" % checks)
		quit(0)
	else:
		print("REGION_CHECKPOINT_EXACT_WATERMARK_FAIL failures=%d of %d" % [failures, checks])
		quit(1)
