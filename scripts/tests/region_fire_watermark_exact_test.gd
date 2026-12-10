extends SceneTree
## A loaded Site's fire watermark is the world's exact one (2026-12-10). Godot's JSON reads some doubles back
## one ULP off; a Site file's watermark (fire_settlement) is JSON, while the world's fire clock and its per-Site index are
## kept exactly. Past 8,192 action seconds one ULP is more than ACTION_TIME_EPSILON, and a kept leader world loaded with
## its Site one ULP below the world clock stood still at every frame (REGION_OWNER_FIRE_SOURCE). Witness: the leader
## world's day-105 commit, action 9683.203125001313 (bits 40c2e99a000002d2) read back as 40c2e99a000002d1.
## RegionSaveSlot.restore_exact_fire_watermark: at the same epoch and sequence and within the validated tolerance, the
## loaded watermark takes the index's exact seconds; another sequence, another epoch, a farther value, a missing row or
## a malformed field leave it as loaded. (The whole load is checked by the fire clock and save tests and by the kept
## leader world itself; this test needs no grown clock.)
## Output: REGION_FIRE_WATERMARK_EXACT_PASS on success; quit(1) on any failure.
const Slot = preload("res://scripts/region_lab/region_save_slot.gd")
const SITE_ID := "earth_tw_tm2_121_v1:1169:13251"
var checks := 0
var failures := 0

func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("REGION_FIRE_WATERMARK_EXACT_FAIL: " + message)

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

## The Store's own save and load of a Site body: full-precision writer, JSON reader.
func _store_round_trip(value: Dictionary) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(JSON.stringify(value, "", true, true)) != OK: return {}
	return parser.data

func _clock(action: float, game: float, sequence: int = 310590, epoch: String = "fire-epoch-1") -> Dictionary:
	return {"epoch": epoch, "sequence": sequence, "action_seconds": action, "game_seconds": game,
		"index": {SITE_ID: {"coordinate": [1169, 13251], "active": true, "fire_active": false, "sequence": sequence, "action_seconds": action, "game_seconds": game}}}

func _site(action: float, game: float, sequence: int = 310590, epoch: String = "fire-epoch-1") -> Dictionary:
	return {"id": SITE_ID, "fire_settlement": {"version": 1, "epoch": epoch, "sequence": sequence, "action_seconds": action, "game_seconds": game}}

func _run() -> void:
	var exact := _from_bits(0x40c2e99a000002d2) # 9683.203125001313
	var game := 9072000.0
	var loaded := _store_round_trip(_site(exact, game))
	var read_back: float = loaded.fire_settlement.action_seconds
	_check(read_back != exact, "the witness still reads back one ULP off (%s -> %s)" % [_bits(exact), _bits(read_back)])
	_check(absf(read_back - exact) > TerrainLab.ACTION_TIME_EPSILON, "one ULP here is more than the Lab's action epsilon (1e-12)")
	var clock := _clock(exact, game)
	_check(Slot.restore_exact_fire_watermark(loaded, clock), "the read-back watermark is restored")
	_check(var_to_bytes(loaded.fire_settlement.action_seconds) == var_to_bytes(exact), "action seconds are the index's exact bits (%s)" % _bits(loaded.fire_settlement.action_seconds))
	_check(var_to_bytes(loaded.fire_settlement.game_seconds) == var_to_bytes(game), "game seconds are the index's exact value")
	_check(not Slot.restore_exact_fire_watermark(loaded, clock), "a second restore changes nothing")
	# An exact read-back is left alone; a read-back of an integral value from JSON as an int becomes the float.
	var same := _site(_from_bits(0x40c2e99a000002d8), game)
	_check(not Slot.restore_exact_fire_watermark(same, _clock(float(same.fire_settlement.action_seconds), game)), "an exact watermark is unchanged")
	var integral := _site(9600.0, game)
	integral.fire_settlement.action_seconds = 9600
	_check(Slot.restore_exact_fire_watermark(integral, _clock(9600.0, game)) and integral.fire_settlement.action_seconds is float, "an int watermark becomes the index's float")
	# Rows that do not describe this watermark leave it as loaded.
	var cases := {
		"another sequence": [_store_round_trip(_site(exact, game)), _clock(exact, game, 310591)],
		"another epoch": [_store_round_trip(_site(exact, game, 310590, "fire-epoch-2")), _clock(exact, game)],
		"a value farther than 1e-8": [_store_round_trip(_site(exact - 0.001, game)), _clock(exact, game)],
		"a game second farther than 1e-8": [_store_round_trip(_site(exact, game - 1.0)), _clock(exact, game)],
		"no index row": [_store_round_trip(_site(exact, game)), {"epoch": "fire-epoch-1", "sequence": 310590, "action_seconds": exact, "game_seconds": game, "index": {}}],
		"no index": [_store_round_trip(_site(exact, game)), {"epoch": "fire-epoch-1", "sequence": 310590, "action_seconds": exact, "game_seconds": game}],
		"an empty clock": [_store_round_trip(_site(exact, game)), {}],
	}
	for name: String in cases:
		var state: Dictionary = cases[name][0]
		var before := var_to_bytes(state)
		_check(not Slot.restore_exact_fire_watermark(state, cases[name][1]), "%s: not restored" % name)
		_check(var_to_bytes(state) == before, "%s: the watermark is as loaded" % name)
	var malformed := _clock(exact, game)
	malformed.index[SITE_ID].action_seconds = "9683.203125001313"
	var malformed_state := _store_round_trip(_site(exact, game))
	_check(not Slot.restore_exact_fire_watermark(malformed_state, malformed), "a malformed index field: not restored")
	var no_watermark := {"id": SITE_ID}
	_check(not Slot.restore_exact_fire_watermark(no_watermark, clock) and not no_watermark.has("fire_settlement"), "a Site without a watermark is untouched")
	# Sweep: random watermarks past 8,192 s (some move in the JSON read) come back exact after a restore.
	var moved := 0
	var misses := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1210
	for step: int in 20000:
		var action := 8192.0 + rng.randf_range(0.0, 12000.0) + float(rng.randi() % 1000) / 1024.0
		var state := _store_round_trip(_site(action, game))
		if state.fire_settlement.action_seconds != action: moved += 1
		Slot.restore_exact_fire_watermark(state, _clock(action, game))
		if var_to_bytes(state.fire_settlement.action_seconds) != var_to_bytes(action): misses += 1
	_check(misses == 0, "every swept watermark is exact after the restore (%d misses, %d moved by the JSON read)" % [misses, moved])
	_check(moved > 0, "the sweep has watermarks the JSON read moves (%d)" % moved)
	print("REGION_FIRE_WATERMARK_EXACT_", "PASS" if failures == 0 else "FAILED", " ", JSON.stringify({"checks": checks, "failures": failures, "moved_in_sweep": moved, "witness": _bits(exact), "read_back": _bits(read_back)}))
	quit(1 if failures > 0 else 0)
