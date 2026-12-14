extends SceneTree
## Every check that two world times are one endpoint is sized to the world clock, not a fixed 1e-8.
## A party, event, contact, mode or watermark carried to an interval's end (begin plus the game seconds asked for) can
## stand one unit in the last place from the world clock (the sum of the steps' realized game seconds). Past 2^26 s
## (day 776.7) that unit is 1.49e-8, over the 1e-8 these checks allowed. b3dcd249 sized the consumer's endpoint check
## (found on the chief 8 world, day 833); this follow-up sizes the rest the same way, RegionSaveSlot.clock_tolerance:
## 1e-8 or 1e-15 of the time, whichever is more, so nothing changes before about day 115.
## Checks (pure static helpers, no world):
## - clock_tolerance is 1e-8 at a small clock and about 7.2e-8 at the found world clock;
## - a cold owner's mode watermark one unit below the world clock past 2^26 is admitted by begin_permit
##   (refused REGION_PERMIT "原 consumer 與世界完成端點不同" before); 1e-6 away is refused; at a small clock 2e-8 is refused;
## - an event two units past the world clock has been reached; 1e-6 past it has not.
## Output: REGION_CLOCK_ENDPOINT_SWEEP_PASS on success; quit(1) on any failure.
## `--patch=<res script>|<file>` for the red run: the parent region_gameplay_clock.gd refuses the permit.

const GameplayClock = preload("res://scripts/region_lab/region_gameplay_clock.gd")
const ULP_2_26 := 0.000000014901161193847656 # 2^-26: one unit in the last place from 2^26 to 2^27.
const WORLD := 71971260.0
const ACTION := 74983.4375

var checks := 0
var _finished := false

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_CLOCK_ENDPOINT_SWEEP_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_CLOCK_ENDPOINT_SWEEP OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _permit(mode_game: float, world: float) -> Dictionary:
	var registry: Dictionary = GameplayClock.empty_registry()
	var receipt := {"ok": true, "complete": true, "owner": "owner", "mode": "cold_exact", "generation": 7, "backend": "gd", "consumer": "consumer"}
	var activated: Dictionary = GameplayClock.activate_mode(registry, "owner", "cold_exact", 7, "gd", "consumer", mode_game, ACTION, receipt)
	if not activated.get("ok", false): return activated
	return GameplayClock.begin_permit(registry, "owner", "cold_exact", 7, world, ACTION, "consumer")

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_CLOCK_ENDPOINT_SWEEP patched %s with %s" % [pair[0], pair[1]])

	if not _check(RegionSaveSlot.clock_tolerance(1000.0) == 0.00000001, "at a small clock the tolerance is 1e-8, as before"): return
	var big := RegionSaveSlot.clock_tolerance(WORLD)
	if not _check(big > ULP_2_26 * 4.0 and big < ULP_2_26 * 5.0, "at the found world clock it is %.3f e-8 (4 to 5 units)" % (big * 100000000.0)): return

	var below := WORLD - ULP_2_26
	if not _check(WORLD - below > 0.00000001, "a mode one unit below the world clock is %.4f e-8 away" % ((WORLD - below) * 100000000.0)): return
	var admitted := _permit(below, WORLD)
	if not _check(bool(admitted.get("ok", false)), "begin_permit admits that mode", admitted): return
	var far := _permit(WORLD - 0.000001, WORLD)
	if not _check(str(far.get("code", "")) == "REGION_PERMIT", "a mode 1e-6 below is refused", far): return
	var small := _permit(1000.0 - 0.00000002, 1000.0)
	if not _check(str(small.get("code", "")) == "REGION_PERMIT", "at a small clock a mode 2e-8 below is refused", small): return
	var small_ok := _permit(1000.0 - 0.000000005, 1000.0)
	if not _check(bool(small_ok.get("ok", false)), "and 5e-9 below is admitted, as before", small_ok): return

	if not _check(GameplayClock.reached(WORLD + 2.0 * ULP_2_26, WORLD), "an event two units past the world clock has been reached"): return
	if not _check(not GameplayClock.reached(WORLD + 0.000001, WORLD), "an event 1e-6 past it has not"): return
	_finished = true
	print("REGION_CLOCK_ENDPOINT_SWEEP_PASS: ", checks, " checks; world-time endpoint checks are sized to the world clock")
	quit(0)
