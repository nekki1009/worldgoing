extends SceneTree
## A shared step's action width is checked to the Region slot's own bound (TerrainLab.ACTION_WIDTH_EPSILON, 1e-9), not
## ACTION_TIME_EPSILON. A Region step's width is the world fire clock's end minus its begin, rounded to that clock; the
## clock counts every step, and past 16384 s half a ULP of it is wider than 1e-12. Found 2026-12-11: a village head's
## world stood still on day 182 (clock 16382 s at the day's save), the step crossing 16384 s was 1/30 + 1.34e-12 and the
## Lab refused it and every step after (INVALID_NATIVE_BEGIN_WINDOW).
## Checks:
## - arithmetic: 1/30 steps from clocks on each side of 16384, 32768 and 65536 s round past 1/30 by more than
##   ACTION_TIME_EPSILON (so the old bound refuses real Region widths), and never by more than ACTION_WIDTH_EPSILON;
##   from 65536 s every 1/30 step does;
## - the begin window rule (_native_begin_ranged_window) admits the found width 1/30 + 1.34e-12 and still refuses
##   1/30 + 2e-9;
## - in an opened crowd world, prepare_native_begin_ranged admits the found width and refuses 1/30 + 2e-9 with
##   INVALID_NATIVE_BEGIN_WINDOW.
## Output: REGION_ACTION_WIDTH_ULP_PASS on success; quit(1) on any failure or the deadline. `--patch=<res script>|<file>`
## for the red run (the parent terrain_lab.gd fails the window check of the found width).

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const START := Vector2i(1170, 13252)
const STEP := 1.0 / 30.0
const FOUND := 1.0 / 30.0 + 0.00000000000134

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: _fail("300-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_ACTION_WIDTH_ULP_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_ACTION_WIDTH_ULP OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

## The widest a 1/30 step rounds to, over `count` steps from `begin` on the clock.
func _widest(begin: float, count: int) -> float:
	var clock := begin
	var widest := 0.0
	for _i: int in range(count):
		var end := clock + STEP
		widest = maxf(widest, end - clock)
		clock = end
	return widest

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_ACTION_WIDTH_ULP patched %s with %s" % [pair[0], pair[1]])

	# Steps crossing each power of two, and a stretch past 65536 s.
	var over_old := 0.0
	var over_all := 0.0
	for edge: float in [16384.0, 32768.0, 65536.0]:
		for offset: float in [0.01, 0.02, 0.03, 0.017, 0.0261, 0.0333]:
			var widest := _widest(edge - offset, 3)
			over_old = maxf(over_old, widest - STEP)
			over_all = maxf(over_all, widest - STEP)
	var past := _widest(70000.0 + 1.0 / 7.0, 200)
	over_all = maxf(over_all, past - STEP)
	if not _check(over_old > TerrainLab.ACTION_TIME_EPSILON, "1/30 steps crossing 16384, 32768 or 65536 s round past 1/30 by more than ACTION_TIME_EPSILON (%.15f)" % over_old, over_old): return
	if not _check(past - STEP > TerrainLab.ACTION_TIME_EPSILON, "past 65536 s every 1/30 step rounds past it (widest of 200 %.15f)" % (past - STEP), past - STEP): return
	if not _check(over_all < 0.000000001, "no rounding comes near 1e-9 (%.15f)" % over_all, over_all): return
	if not _check(FOUND - STEP > TerrainLab.ACTION_TIME_EPSILON, "the found width is past the old bound", FOUND - STEP): return

	# The window rule on its own (a pure function of its arguments).
	var bare := TerrainLab.new()
	var admitted: Dictionary = bare._native_begin_ranged_window(0.0, FOUND, FOUND, FOUND, -1.0, NAN, NAN)
	var too_wide: Dictionary = bare._native_begin_ranged_window(0.0, STEP + 0.000000002, STEP, STEP, -1.0, NAN, NAN)
	bare.free()
	if not _check(admitted.ok, "the begin window admits the found width", admitted): return
	if not _check(not too_wide.ok and str(too_wide.get("code", "")) == "INVALID_NATIVE_BEGIN_WINDOW", "1/30 + 2e-9 is still refused", too_wide): return

	# A crowd world's own preparation.
	if not _check(RegionEntry.request_new_world(START, {}, "動作寬度世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "found", "name": "甲國"}), "a world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	for _frame: int in range(900):
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if not _check(lab != null, "the new world opens", RegionEntry.menu_message): return
	for _frame: int in range(5): await process_frame
	paused = true
	var found: Dictionary = lab.prepare_native_begin_ranged(FOUND, false, 0)
	if not _check(found.ok, "a crowd Site prepares the found width", found): return
	var wide: Dictionary = lab.prepare_native_begin_ranged(STEP + 0.000000002, false, 0)
	if not _check(not wide.ok and str(wide.get("code", "")) == "INVALID_NATIVE_BEGIN_WINDOW", "a crowd Site refuses 1/30 + 2e-9", wide): return
	_finished = true
	print("REGION_ACTION_WIDTH_ULP_PASS: ", checks, " checks; a Region step's width is checked to the slot's 1e-9 bound")
	quit(0)
