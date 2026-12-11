extends SceneTree
## A reloaded Site fire watermark keeps the value its snapshot hash authenticates.
## RegionSaveSlot.restore_exact_fire_watermark (b2ddc42b) gives a loaded watermark the fire clock index's exact seconds
## when the JSON reader moved it within 1e-8. The state hash (RegionCheckpoint.state_hash) hashes integers exactly and other
## numbers at 12 significant digits, so a value the reader moved across an integer hashes differently: restored, the Site
## no longer matched its written snapshot. Found 2026-12-12: region_siege_original_phase_test's watermark stood at
## 1973.9999999999998 game seconds (one ULP below 1974, since 937022bb runs a rounded-wide step as one step), was written,
## read back as 1974.0 and restored, and the checkpoint's own readback refused CORRUPT_REGION_SNAPSHOT (hash).
## Checks (pure static helpers, no world):
## - the save codec reads 1973.9999999999998 back as 1974.0, and the two hash differently;
## - restore leaves such a field as loaded (the state hash is unchanged), also at a long world's minute end
##   (71971259.999999985 read as 71971260.0);
## - restore still gives a field the exact value when both hash the same (b2ddc42b's 9600.57239583388 / 9600.572395833879).
## Output: REGION_FIRE_WATERMARK_INTEGER_PASS on success; quit(1) on any failure.
## `--patch=<res script>|<file>` for the red run: the parent region_save_slot.gd restores across the integer.

const RegionCheckpoint = preload("res://scripts/terrain_lab/site_region_checkpoint.gd")

var checks := 0
var _finished := false

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_FIRE_WATERMARK_INTEGER_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_FIRE_WATERMARK_INTEGER OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _site(action: float, game: float) -> Dictionary:
	return {"id": "earth_tw_tm2_121_v1:0:0", "fire_settlement": {"version": 1, "epoch": "fire_e", "sequence": 41, "action_seconds": action, "game_seconds": game}}

func _clock(action: float, game: float) -> Dictionary:
	return {"epoch": "fire_e", "index": {"earth_tw_tm2_121_v1:0:0": {"coordinate": [0, 0], "active": true, "fire_active": false,
		"sequence": 41, "action_seconds": action, "game_seconds": game}}}

func _read_back(value: float) -> float:
	return float(JSON.parse_string(JSON.stringify({"v": value}, "", true, true)).v)

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_FIRE_WATERMARK_INTEGER patched %s with %s" % [pair[0], pair[1]])

	# Built from powers of two: Godot reads a 17-digit literal no more exactly than its JSON parser.
	var exact := 1974.0 - pow(2.0, -42.0) # one ULP below 1974 (between 1024 and 2048 a ULP is 2^-42)
	if not _check(exact < 1974.0 and exact + pow(2.0, -42.0) == 1974.0, "the found watermark %.17f is one ULP below 1974" % exact): return
	var read := _read_back(exact)
	if not _check(read == 1974.0, "the save codec reads it back as 1974.0", "%.17f" % read): return
	if not _check(RegionCheckpoint._hash_number(exact) != RegionCheckpoint._hash_number(read), "and the two hash differently",
		[RegionCheckpoint._hash_number(exact), RegionCheckpoint._hash_number(read)]): return

	var action := 65.79999999999998
	var site := _site(action, read)
	var hash_before := RegionCheckpoint.state_hash(site)
	var changed := RegionSaveSlot.restore_exact_fire_watermark(site, _clock(action, exact))
	if not _check(not changed and float(site.fire_settlement.game_seconds) == 1974.0, "restore leaves the field as loaded",
		{"changed": changed, "game": "%.17f" % float(site.fire_settlement.game_seconds)}): return
	if not _check(RegionCheckpoint.state_hash(site) == hash_before, "so the Site still matches its written snapshot"): return

	var minute_exact := 71971260.0 - pow(2.0, -26.0)
	var minute_site := _site(action, 71971260.0)
	if not _check(minute_exact < 71971260.0 and not RegionCheckpoint.same_hash_number(minute_exact, 71971260.0), "a long world's minute end one ULP below hashes differently too"): return
	var minute_changed := RegionSaveSlot.restore_exact_fire_watermark(minute_site, _clock(action, minute_exact))
	if not _check(not minute_changed and float(minute_site.fire_settlement.game_seconds) == 71971260.0, "and is left as loaded"): return

	var read_action := 9600.57239583388
	var exact_action := read_action - pow(2.0, -39.0) # one ULP below it (8192 to 16384)
	if not _check(exact_action != read_action and RegionCheckpoint.same_hash_number(exact_action, read_action), "b2ddc42b's watermark hashes the same as its read-back"): return
	var lair := _site(read_action, 576034.34375)
	var lair_hash := RegionCheckpoint.state_hash(lair)
	var restored := RegionSaveSlot.restore_exact_fire_watermark(lair, _clock(exact_action, 576034.34375))
	if not _check(restored and float(lair.fire_settlement.action_seconds) == exact_action, "restore still gives it the exact seconds",
		"%.17f" % float(lair.fire_settlement.action_seconds)): return
	if not _check(RegionCheckpoint.state_hash(lair) == lair_hash, "and the Site still matches its snapshot"): return
	_finished = true
	print("REGION_FIRE_WATERMARK_INTEGER_PASS: ", checks, " checks; a reloaded watermark keeps the value its snapshot hash authenticates")
	quit(0)
