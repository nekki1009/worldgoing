extends SceneTree
## A fire journal row is checked against the rounding its own steps carry, not a fixed 1e-8.
## Each step adds its game seconds to the world clock and its action seconds to the action clock, and both sums round.
## Past 2^26 game seconds (day 776.7) and 2^16 action seconds a short step at a minute end (a few game seconds, so the old
## 1e-9 of it is under the 1e-8 floor) could miss by 1.4e-8: found 2026-12-12 when the leader 7 world (day 788) and the
## head 10 world (day 796) stood still, CORRUPT_FIRE_JOURNAL 區間時鐘不符. RegionSaveSlot.fire_row_tolerance allows a row
## of n steps n whole units of both clocks, or the old allowance, whichever is more.
## The two keepers of a Site's fire watermark that a JSON read moves by one unit (restore_exact_fire_watermark and
## RegionCheckpoint.keep_exact_fire_watermark) allow game seconds as RegionSaveSlot.clock_tolerance, as
## validate_fire_settlement already did: past 2^26 s one unit is 1.49e-8, over their old 1e-8.
## Checks (pure static helpers, no world):
## - short steps at x16 from the leader 7 world's clocks, through preview_fire_interval and append_completed_fire_interval
##   as a step writes them: the old rule misses at least one row, and every preview and the full check admit them;
## - steps of the exchange width join one row of many steps, which is admitted;
## - a short row 2e-7 off its steps is still refused (區間時鐘不符); at a small clock 1.2e-8 off is refused and 5e-9 is not;
## - a watermark one unit off the index's game seconds past 2^26 is restored (and 1e-6 off is not); a captured watermark
##   one unit off is kept exact by the checkpoint.
## Output: REGION_FIRE_ROW_ROUNDING_PASS on success; quit(1) on any failure.
## `--patch=<res script>|<file>` (repeatable) for the red run with the parent scripts.

const Checkpoint = preload("res://scripts/terrain_lab/site_region_checkpoint.gd")
const ULP_2_26 := 0.000000014901161193847656 # 2^-26: one unit in the last place from 2^26 to 2^27.
const WORLD := 68122416.825 # the leader 7 world clock where it stood still
const ACTION := 70946.18958333472 # its saved action clock

var checks := 0
var _finished := false

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_FIRE_ROW_ROUNDING_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_FIRE_ROW_ROUNDING OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _clock(game: float, action: float) -> Dictionary:
	return {"version": 1, "epoch": "fire_row_test", "action_seconds": action, "sequence": 0, "base_sequence": 0,
		"base_action_seconds": action, "base_game_seconds": game, "journal": [], "index": {}}

## The rule before this change on one row: 1e-8 or 1e-9 of the row's game seconds.
func _old_rule_misses(row: Dictionary, previous_action: float, previous_game: float) -> bool:
	var action := float(row.action_end) - previous_action
	var expected := action * 60.0 * float(row.scale)
	return absf(float(row.game_end) - previous_game - expected) > maxf(0.00000001, expected * 0.000000001)

## Steps through the slot as a live step does; returns the world clock after them, or -1 with the failure reported.
func _steps(clock: Dictionary, world: float, widths: Array, scale: float, counts: Dictionary) -> float:
	for width: float in widths:
		var journal: Array = clock.journal
		var previous_action := float(clock.action_seconds)
		var previous_game := world
		var interval: Dictionary = RegionSaveSlot.preview_fire_interval(clock, world, width, scale, 0.0)
		if not interval.get("ok", false):
			_check(false, "every step is admitted (step %d, width %.17f)" % [int(counts.get("steps", 0)), width], interval)
			return -1.0
		var rows_before := journal.size()
		RegionSaveSlot.append_completed_fire_interval(clock, interval)
		world = float(interval.game_end)
		counts["steps"] = int(counts.get("steps", 0)) + 1
		if clock.journal.size() > rows_before and _old_rule_misses(clock.journal.back(), previous_action, previous_game):
			counts["old_misses"] = int(counts.get("old_misses", 0)) + 1
	return world

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_FIRE_ROW_ROUNDING patched %s with %s" % [pair[0], pair[1]])

	# Short steps at x16 from the found clocks: widths 1/30000 .. 997/30000 action seconds (0.032 .. 32 game seconds).
	var clock := _clock(WORLD, ACTION)
	var counts := {}
	var widths: Array = []
	for i: int in 300: widths.append(float(1 + (i * 7919) % 997) / 30000.0)
	var world := _steps(clock, WORLD, widths, 16.0, counts)
	if world < 0.0: return
	if not _check(int(counts.get("old_misses", 0)) >= 1, "the short steps past 2^26 reproduce the old miss", counts): return
	print("REGION_FIRE_ROW_ROUNDING %d short steps, %d rows the old rule refused" % [int(counts.steps), int(counts.old_misses)])
	var full := RegionSaveSlot.validate_fire_clock(clock, world)
	if not _check(full.get("ok", false), "the full check admits every short row", full): return

	# Exchange-width steps join one row of many steps.
	var exchange: Array = []
	for i: int in 40: exchange.append(TerrainLab.EXCHANGE_ACTION_STEP)
	world = _steps(clock, world, exchange, 16.0, counts)
	if world < 0.0: return
	var last: Dictionary = clock.journal.back()
	if not _check(int(last.steps) >= 39, "exchange-width steps join one row", last): return
	full = RegionSaveSlot.validate_fire_clock(clock, world)
	if not _check(full.get("ok", false), "the full check admits the joined row", full): return

	# A real difference is still refused: one short row 2e-7 off at the found clocks.
	var off := _clock(WORLD, ACTION)
	var off_world := _steps(off, WORLD, [0.004], 16.0, {})
	if off_world < 0.0: return
	var off_row: Dictionary = off.journal.back()
	off_row["game_end"] = float(off_row.game_end) + 0.0000002
	var refused := RegionSaveSlot.validate_fire_clock(off, float(off.journal.back().game_end))
	if not _check(not refused.get("ok", true) and str(refused.get("code", "")) == "CORRUPT_FIRE_JOURNAL", "a short row 2e-7 off is still refused", refused): return

	# At a small clock nothing changes: 1.2e-8 off is refused, 5e-9 is not.
	for shift: float in [0.000000012, 0.000000005]:
		var small := _clock(1000.0, 1.0)
		if _steps(small, 1000.0, [0.004], 16.0, {}) < 0.0: return
		var small_row: Dictionary = small.journal.back()
		small_row["game_end"] = float(small_row.game_end) + shift
		var checked := RegionSaveSlot.validate_fire_clock(small, float(small.journal.back().game_end))
		if not _check(bool(checked.get("ok", false)) == (shift < 0.00000001), "at a small clock a row %.9f s off is %s" % [shift, "admitted" if shift < 0.00000001 else "refused"], checked): return

	# A Site watermark read one unit off the index's game seconds past 2^26 is restored; 1e-6 off is not.
	for apart: float in [ULP_2_26, 0.000001]:
		var index_clock := _clock(WORLD, ACTION)
		index_clock.index["site_a"] = {"sequence": 5, "action_seconds": ACTION, "game_seconds": WORLD}
		var state := {"id": "site_a", "fire_settlement": {"epoch": "fire_row_test", "sequence": 5, "action_seconds": ACTION, "game_seconds": WORLD + apart}}
		var changed := RegionSaveSlot.restore_exact_fire_watermark(state, index_clock)
		var restored := float(state.fire_settlement.game_seconds) == WORLD
		var near := apart < 0.0000001
		if not _check(changed == near and restored == near, "a watermark %.12f s off the index is %s" % [apart, "restored" if near else "left as read"], state.fire_settlement): return

	# The checkpoint keeps a captured watermark exact when the settle read it one unit off past 2^26.
	var source := {"fire_settlement": {"action_seconds": ACTION, "game_seconds": WORLD}}
	var settled := {"fire_settlement": {"action_seconds": ACTION, "game_seconds": WORLD + ULP_2_26}}
	Checkpoint.keep_exact_fire_watermark(source, settled)
	if not _check(float(settled.fire_settlement.game_seconds) == WORLD, "the checkpoint keeps a watermark one unit off exact", settled.fire_settlement): return

	if _finished: return
	_finished = true
	print("REGION_FIRE_ROW_ROUNDING_PASS checks=%d" % checks)
	quit(0)
