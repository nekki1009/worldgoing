extends "res://scripts/tests/site_building_ui_test.gd"
## A weather row stamped at the fire's observed end loads when the load's cursor is one ULP below it (2026-12-13). The
## soak's captain village saved on day 423 with its last weather row at observed_action_end 38075.43750000085 s and its
## fire_settlement.action_seconds (the cursor a load reads) at 38075.437500000844, one ULP (2^-37 s) below; the load
## refused the save, INVALID_FIRE_WEATHER, because a weather row must not lie after the cursor while the barrier lets the
## observed end differ from it by FIRE_EPS. Checks:
## - the two found times are adjacent doubles, the observed end the larger;
## - fire_set_weather writes a row at the observed end and the save capture accepts it;
## - after JSON the load validation accepts it at the observed end and at the cursor one ULP below (at 572fc3fb the load
##   refused it already at the observed end, INVALID_FIRE_WEATHER: the JSON read moves the row's time one unit, as it
##   moved the fire watermark on 2026-12-10);
## - a row a microsecond after the observed end is still refused.
## Output: SITE_FIRE_WEATHER_CURSOR_ROUNDING_PASS on success; quit(1) on failure. `--patch=<res script>|<file>` loads a
## staged copy of a script first.
## The two times as their saved doubles (a GDScript literal of 17 digits does not round to the nearest double).
var OBSERVED_END := _float64("750000006e97e240")
var SETTLED := _float64("740000006e97e240")
var checks := 0

func _float64(hex_le: String) -> float:
	return bytes_to_var(("03000100" + hex_le).hex_decode())

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_FIRE_WEATHER_CURSOR_ROUNDING OK ", checks, ": ", message)
		return true
	push_error("SITE_FIRE_WEATHER_CURSOR_ROUNDING_FAIL: %s %s" % [message, str(detail)])
	print("SITE_FIRE_WEATHER_CURSOR_ROUNDING_FAIL: ", message)
	quit(1)
	return false

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _ok(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _ok(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("SITE_FIRE_WEATHER_CURSOR_ROUNDING patched %s with %s" % [pair[0], pair[1]])
	if not _ok(SETTLED < OBSERVED_END and OBSERVED_END - SETTLED == pow(2.0, -37.0), "the settled cursor is one ULP below the observed end", "%.17f %.17f" % [SETTLED, OBSERVED_END]): return
	var data := _building_fixture()
	var lab := _building_lab(data)
	data.set_meta(&"fire_completed_action_end", OBSERVED_END)
	var written := SiteRuntime.fire_set_weather(data, OBSERVED_END, Vector2(-0.5297686457633972, 0.28168296813964844), 0.0, 0.01)
	if not _ok(written.ok and data.site.fire.weather.history.size() == 2, "fire_set_weather writes a row at the observed end", written): return
	if not _ok(float(data.site.fire.weather.history.back().action_time) == OBSERVED_END and float(data.site.fire.observed_action_end) == OBSERVED_END, "the row and the fire's observed end are the same time"): return
	var captured := SiteRuntime.capture_fire_snapshot(data, OBSERVED_END)
	if not _ok(captured.ok, "the save capture accepts it", captured): return
	var saved: Variant = JSON.parse_string(JSON.stringify(captured.state))
	var at_end := SiteRuntime.validate_fire_snapshot(data, saved, OBSERVED_END)
	if not _ok(at_end.ok, "the load validation accepts it at the observed end", at_end): return
	var at_settled := SiteRuntime.validate_fire_snapshot(data, JSON.parse_string(JSON.stringify(captured.state)), SETTLED)
	if not _ok(at_settled.ok, "the load validation accepts it at the settled cursor one ULP below", at_settled): return
	var later: Dictionary = JSON.parse_string(JSON.stringify(captured.state))
	later.weather.history.back()["action_time"] = OBSERVED_END + 0.000001
	var refused := SiteRuntime.validate_fire_snapshot(data, later, SETTLED)
	if not _ok(not refused.ok and str(refused.code) == "INVALID_FIRE_WEATHER", "a row a microsecond after the observed end is still refused", refused): return
	print("SITE_FIRE_WEATHER_CURSOR_ROUNDING_PASS checks=", checks)
	for _frame: int in range(3): await process_frame
	lab.free()
	TerrainArmy.release_contact_source()
	quit(0)
