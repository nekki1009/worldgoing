extends SceneTree
## A Region step whose width rounds past a whole step is one step. A Region step's width is the world fire clock's end
## minus its begin, rounded to that clock, so it can come out past 1/30 by a few 1e-12 (up to the slot's own bound,
## TerrainLab.ACTION_WIDTH_EPSILON). TerrainLab._advance_combat cut it at 1/30 and ran the rounding as a second step of a
## few 1e-12 s, which has no width on the clock and no native work point, so a crowd Site refused it (CLOCK_NOT_READY at
## _finish_native_checked_body_prefixes) and stood still. Found 2026-12-11: two worlds stood still on days 363 and 364 at
## the step crossing 32768 s (begin 32767.968750000353, width 1/30 + 3.15e-12); past 65536 s every whole step rounds past.
## Checks:
## - arithmetic: the found begin's 1/30 step rounds to 1/30 + 3.15e-12 (past ACTION_TIME_EPSILON, within the slot bound);
## - in an opened crowd world, shared steps asked for that found width run without a step fault, and at least one of
##   them is a whole step of that width (a step a minute boundary cuts is narrower and is asked again);
## - the world goes on with ordinary steps afterwards.
## Output: REGION_STEP_WIDTH_SUBSTEP_PASS on success; quit(1) on any failure or the deadline.
## `--patch=<res script>|<file>` for the red run: the parent terrain_lab.gd latches a step fault on the first step of the
## found width (STALE_FIRE_BOUNDARY here, where the new world's clock can hold the 3.15e-12 second step; past 32768 s the
## clock cannot, and the native work point refuses it with CLOCK_NOT_READY).

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const START := Vector2i(1170, 13252)
const STEP := 1.0 / 30.0
const FOUND_BEGIN := 32767.968750000353
const FOUND := 1.0 / 30.0 + 0.00000000000315292

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: _fail("300-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_STEP_WIDTH_SUBSTEP_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_STEP_WIDTH_SUBSTEP OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_STEP_WIDTH_SUBSTEP patched %s with %s" % [pair[0], pair[1]])

	# The found step on the clock.
	var width := (FOUND_BEGIN + STEP) - FOUND_BEGIN
	if not _check(width - STEP > TerrainLab.ACTION_TIME_EPSILON and width - STEP < TerrainLab.ACTION_WIDTH_EPSILON,
		"the 1/30 step from %.15f rounds to 1/30 + %.17f" % [FOUND_BEGIN, (width - STEP) * 1000000000000.0], width - STEP): return
	if not _check(absf(width - FOUND) < 0.0000000000001, "that is the found width", [width, FOUND]): return

	# A crowd world's own shared steps.
	if not _check(RegionEntry.request_new_world(START, {}, "步寬世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "found", "name": "甲國"}), "a world is requested", RegionEntry.menu_message): return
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
	if not _check(lab.exchange_enabled, "the crowd Site steps 1/30 action s"): return
	var controller := lab.site_controller
	var whole := 0
	var widest := 0.0
	for attempt: int in range(80):
		var begin := lab.fire_action_cursor
		var result: Dictionary = lab._advance_original_shared_step(FOUND)
		if not _check(controller._original_step_fault.is_empty(), "step %d of the found width has no step fault" % attempt, controller._original_step_fault): return
		if not _check(bool(result.get("ok", false)), "step %d is accepted" % attempt, result): return
		if not bool(result.get("completed", false)):
			await process_frame
			continue
		var taken := lab.fire_action_cursor - begin
		widest = maxf(widest, taken)
		if taken - STEP > TerrainLab.ACTION_TIME_EPSILON: whole += 1
		if whole >= 3: break
	if not _check(whole >= 3, "three whole steps of the found width ran (widest 1/30 + %.17f e-12)" % ((widest - STEP) * 1000000000000.0), widest): return
	var clock_before := lab.fire_action_cursor
	for _frame: int in range(30): await process_frame
	if not _check(controller._original_step_fault.is_empty(), "the world goes on without a step fault", controller._original_step_fault): return
	if not _check(lab.fire_action_cursor > clock_before, "its clock goes on (%.6f -> %.6f)" % [clock_before, lab.fire_action_cursor]): return
	_finished = true
	TerrainArmy.release_contact_source()
	await process_frame
	print("REGION_STEP_WIDTH_SUBSTEP_PASS: ", checks, " checks; a Region step that rounds past 1/30 is one step")
	quit(0)
