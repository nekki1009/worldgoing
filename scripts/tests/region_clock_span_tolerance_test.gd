extends SceneTree
## A Region step's game span is checked against its action span to the size of its clocks. TerrainLab's owner guard
## (_region_original_interval_guard) compares game_end - game_begin with game_seconds(action_end - action_begin) * speed,
## and each end of each clock is held to its own size. It allowed a fixed 1e-8: past world second 2^26 (day 776.7) one
## game ULP is 1.49e-8, and at x16 an action ULP is 960 times wider in game seconds. Found 2026-12-12: a chief's world
## stood still on day 776 at the step crossing 2^26 (REGION_OWNER_CLOCK, refused at every retry).
## Checks:
## - arithmetic: a flat-out (x16) 1/30 step crossing 2^26 from the chief's clocks has spans 1.397e-8 apart (over 1e-8);
## - in an opened crowd world the owner guard does not refuse that step's interval for its clock (REGION_OWNER_CLOCK);
## - it still refuses the same interval with its game span 1e-6 off, or with another speed.
## Output: REGION_CLOCK_SPAN_TOLERANCE_PASS on success; quit(1) on any failure or the deadline.
## `--patch=<res script>|<file>` for the red run: the parent terrain_lab.gd refuses the found interval REGION_OWNER_CLOCK.

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const START := Vector2i(1170, 13252)
const STEP := 1.0 / 30.0
const SPEED := 16.0
# The chief's clocks one step before 2^26 (a flat-out 1/30 step from that world's day-776 save), held exactly:
# action 69917.65208334658 = K / 2^36, game 67108856.00000001 = M / 2^27.
const ACTION_K := 4804704465777277
const GAME_M := 9007198180999169

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: _fail("300-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_CLOCK_SPAN_TOLERANCE_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_CLOCK_SPAN_TOLERANCE OK ", checks, ": ", message)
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
		print("REGION_CLOCK_SPAN_TOLERANCE patched %s with %s" % [pair[0], pair[1]])

	# The found step, as RegionSaveSlot.preview_fire_interval writes it.
	var action_begin := float(ACTION_K) / 68719476736.0
	var game_begin := float(GAME_M) / 134217728.0
	var action_end := action_begin + STEP
	var game_end := game_begin + SiteRuntime.game_seconds(STEP) * SPEED
	var apart := absf(SiteRuntime.game_seconds(action_end - action_begin) * SPEED - (game_end - game_begin))
	if not _check(game_begin < 67108864.0 and game_end > 67108864.0, "the step %.8f -> %.8f crosses 2^26" % [game_begin, game_end]): return
	if not _check(apart > 0.00000001 and apart < 0.00000002, "its game span and action span are %.4f e-8 apart" % (apart * 100000000.0), apart): return
	var found := {"epoch": "span", "sequence": 1, "action_begin": action_begin, "action_end": action_end,
		"game_begin": game_begin, "game_end": game_end, "tactical_seconds": 0.0, "scale": SPEED}

	# A crowd world's owner guard.
	if not _check(RegionEntry.request_new_world(START, {}, "時距世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "found", "name": "甲國"}), "a world is requested", RegionEntry.menu_message): return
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
	var speed_before := lab.simulation_speed
	lab.simulation_speed = SPEED
	var accepted: Dictionary = lab._region_original_interval_guard(found)
	var off := found.duplicate()
	off.game_end = game_end + 0.000001
	var refused_off: Dictionary = lab._region_original_interval_guard(off)
	lab.simulation_speed = 8.0
	var refused_speed: Dictionary = lab._region_original_interval_guard(found)
	lab.simulation_speed = speed_before
	if not _check(str(accepted.get("code", "")) != "REGION_OWNER_CLOCK", "the found step is not refused for its clock (%s)" % str(accepted.get("code", "ok")), accepted): return
	if not _check(str(refused_off.get("code", "")) == "REGION_OWNER_CLOCK", "its game span 1e-6 off is refused for its clock", refused_off): return
	if not _check(str(refused_speed.get("code", "")) == "REGION_OWNER_CLOCK", "at another speed it is refused for its clock", refused_speed): return
	var clock_before := lab.fire_action_cursor
	for _frame: int in range(30): await process_frame
	if not _check(lab.site_controller._original_step_fault.is_empty(), "the world goes on without a step fault", lab.site_controller._original_step_fault): return
	if not _check(lab.fire_action_cursor > clock_before, "its clock goes on (%.6f -> %.6f)" % [clock_before, lab.fire_action_cursor]): return
	_finished = true
	TerrainArmy.release_contact_source()
	await process_frame
	print("REGION_CLOCK_SPAN_TOLERANCE_PASS: ", checks, " checks; a Region step's spans are checked to the size of its clocks")
	quit(0)
