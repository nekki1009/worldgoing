extends "res://scripts/tests/site_building_ui_test.gd"
## A storm's full-strength wind is written and saved (2026-12-11). SiteClimate.wind is a single-precision Vector2, so a
## length-1 storm wind reads back as doubles whose squares sum past 1 + FIRE_EPS; two worlds stopped saving at their
## first June storm (INVALID_FIRE_WEATHER). Checks:
## - the found wind (0x3ee07230, 0xbf66175e as floats) is over 1 + FIRE_EPS squared, within FIRE_WIND_EPS;
## - fire_set_weather writes it and the fire snapshot (save capture and load validation) accepts it;
## - every storm and monsoon wind the climate gives over two years of days for each month validates;
## - a wind clearly longer than 1 is still refused by the setter and by the validator.
## Output: SITE_FIRE_WEATHER_STORM_WIND_PASS on success; quit(1) on failure.
const Climate = preload("res://scripts/terrain_lab/site_climate.gd")
var checks := 0

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_FIRE_WEATHER_STORM_WIND OK ", checks, ": ", message)
		return true
	push_error("SITE_FIRE_WEATHER_STORM_WIND_FAIL: %s %s" % [message, str(detail)])
	quit(1)
	return false

func _float32(hex_le: String) -> float:
	return bytes_to_var(("03000000" + hex_le).hex_decode())

func _squared(wind: Vector2) -> float:
	return float(wind.x) * float(wind.x) + float(wind.y) * float(wind.y)

func _row_snapshot(wind: Vector2) -> Dictionary:
	return {"config_version": str(SiteCombatRules.fire_environment_profile().config_version), "sequence": 1,
		"history": [{"action_time": 0.0, "wind_x": 0.0, "wind_y": 0.0, "rain": 0.0, "drying": 0.02},
			{"action_time": 10.0, "wind_x": wind.x, "wind_y": wind.y, "rain": 1.0, "drying": 0.0}]}

func _run() -> void:
	var found := Vector2(_float32("3072e03e"), _float32("5e1766bf"))
	if not _ok(absf(found.x - 0.43837118148803711) < 1e-15 and absf(found.y + 0.89879405498504639) < 1e-15, "the found wind reads back", found): return
	var squared := _squared(found)
	if not _ok(squared > 1.0 + SiteRuntime.FIRE_EPS and squared <= 1.0 + SiteRuntime.FIRE_WIND_EPS, "its doubles square past 1 + FIRE_EPS, within FIRE_WIND_EPS", "%.17f" % squared): return
	if not _ok(SiteRuntime._validate_fire_weather_snapshot(_row_snapshot(found), 10.0).ok, "the weather validator accepts the found storm row"): return
	var data := _building_fixture()
	var lab := _building_lab(data)
	data.set_meta(&"fire_completed_action_end", 10.0)
	var written := SiteRuntime.fire_set_weather(data, 10.0, found, 1.0, 0.0)
	if not _ok(written.ok and data.site.fire.weather.history.size() == 2, "fire_set_weather writes the storm row", written): return
	var captured := SiteRuntime.capture_fire_snapshot(data, 10.0)
	if not _ok(captured.ok, "the save capture accepts the fire with the storm row", captured): return
	var reloaded := SiteRuntime.validate_fire_snapshot(data, JSON.parse_string(JSON.stringify(captured.state)), 10.0)
	if not _ok(reloaded.ok, "the load validation accepts it after JSON", reloaded): return
	# Every strong wind the climate makes: each month, two years of days, storm (1.0) and the monsoon's 0.6.
	var worst := 0.0
	var count := 0
	for month: int in range(1, 13):
		for day: int in range(0, 730, 3):
			for weather: String in ["storm", "rain", "cloudy"]:
				var wind := Climate.wind("w_storm_test", "r_storm_test", day, month, weather)
				worst = maxf(worst, _squared(wind))
				count += 1
				if _squared(wind) > 1.0 + SiteRuntime.FIRE_WIND_EPS or not SiteRuntime._validate_fire_weather_snapshot(_row_snapshot(wind), 10.0).ok:
					_ok(false, "a climate wind validates", [month, day, weather, wind, "%.17f" % _squared(wind)])
					return
	if not _ok(count == 12 * 244 * 3 and worst > 0.0, "every storm, rain and monsoon wind over two years validates; worst %.17f" % worst, count): return
	var long_wind := Vector2(0.6, 0.8) * 1.001
	data.site.fire.observed_action_end = 20.0
	data.set_meta(&"fire_completed_action_end", 20.0)
	var refused := SiteRuntime.fire_set_weather(data, 20.0, long_wind, 0.5, 0.0)
	if not _ok(not refused.ok and str(refused.code) == "INVALID_WEATHER", "a wind longer than 1 is still refused", refused): return
	if not _ok(not SiteRuntime._validate_fire_weather_snapshot(_row_snapshot(long_wind), 10.0).ok, "and a saved row with it does not validate"): return
	print("SITE_FIRE_WEATHER_STORM_WIND_PASS checks=", checks)
	for _frame: int in range(3): await process_frame
	lab.free()
	TerrainArmy.release_contact_source()
	quit(0)
