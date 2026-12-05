extends SceneTree
## The Site minute clock (SiteRuntime.advance, checked-clock path: no work runs) keeps its 1e-8 minute floor and close, and
## TerrainLab._reanchor_supply_ledger brings a ledger within 5e-6 s of the Site clock to it, never across a meal (found
## 2026-11-28: windows under the floor moved the supply ledgers and not the minute clock; a town at x16 ran its ledgers
## 4.6e-5 s ahead and every later save was refused 供養時鐘超前 Site).
var checks := 0
var failed := false

class CheckedOwner extends RefCounted:
	func valid_checked_runtime_clock(_clock: Dictionary, _seconds: float) -> bool: return true

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failed = true
		push_error("SITE_CLOCK_SHORT_WINDOW_FAIL: " + message)

func _advance(data: TerrainData, owner: CheckedOwner, game_seconds: float) -> Dictionary:
	var clock := {"owner": owner}
	SiteRuntime.advance(data, game_seconds / 960.0, false, false, Callable(), Callable(), Callable(), SiteRuntime.CARRY_CAPACITY, SiteRuntime.CARRY_CAPACITY, 16.0, -1, game_seconds, false, clock)
	return clock

func _initialize() -> void:
	var owner := CheckedOwner.new()
	var data := TerrainData.new()
	data.site = {"paused": false, "combat_left": 0.0, "minute": 4347, "phase": 0.8}
	data.set_meta(&"site_controller", weakref(owner))
	# The minute clock keeps its 1e-8 minute floor and its close within 1e-8 minutes of the end (reverted 2026-11-29).
	var before := float(data.site.phase)
	var clock := _advance(data, owner, 0.00000023012)
	check(bool(clock.get("advanced", false)) and float(data.site.phase) == before, "A 2.3e-7 s window is under the minute floor: the phase does not move")
	data.site.phase = 0.9
	_advance(data, owner, 5.9999997)
	check(int(data.site.minute) == 4348 and float(data.site.phase) == 0.0, "A step ending 3e-7 s before the minute closes it: minute %d phase %.12f" % [int(data.site.minute), float(data.site.phase)])
	# Ordinary windows are unchanged: 6 s from a grid phase lands on the next grid point.
	data.site.minute = 10
	data.site.phase = 0.3
	_advance(data, owner, 6.0)
	check(int(data.site.minute) == 10 and absf(float(data.site.phase) - 0.4) < 0.000000000001, "A 6 s window from phase 0.3 ends at 0.4")
	_advance(data, owner, 36.0)
	check(int(data.site.minute) == 11 and float(data.site.phase) == 0.0, "36 s more closes the minute exactly")
	_advance(data, owner, 90.0)
	check(int(data.site.minute) == 12 and absf(float(data.site.phase) - 0.5) < 0.000000000001, "90 s crosses one minute and stops at half the next")
	# A ledger within 5e-6 s of the Site clock reads it after a frame, never across a meal (TerrainLab).
	var meal := 6.0 * 3600.0
	var site := 50.0 * meal + 1234.5
	var ledger := {"at": site - 0.00000015, "cohorts": [{"meal_until": 51.0 * meal}]}
	TerrainLab._reanchor_supply_ledger(ledger, site)
	check(float(ledger.at) == site, "A ledger 1.5e-7 s behind reads the Site clock")
	ledger = {"at": site + 0.0000046, "cohorts": [{"meal_until": 51.0 * meal}]}
	TerrainLab._reanchor_supply_ledger(ledger, site)
	check(float(ledger.at) == site, "A ledger 4.6e-6 s ahead reads the Site clock")
	ledger = {"at": site + 0.00002, "cohorts": []}
	TerrainLab._reanchor_supply_ledger(ledger, site)
	check(float(ledger.at) == site + 0.00002, "A ledger 2e-5 s off is left for the save to refuse")
	var boundary := 51.0 * meal
	ledger = {"at": boundary, "cohorts": [{"meal_until": 52.0 * meal}]}
	TerrainLab._reanchor_supply_ledger(ledger, boundary - 0.0000002)
	check(float(ledger.at) == boundary, "A ledger that took its meal stays past the meal boundary")
	ledger = {"at": boundary - 0.0000002, "cohorts": [{"meal_until": boundary}]}
	TerrainLab._reanchor_supply_ledger(ledger, boundary + 0.0000002)
	check(float(ledger.at) == boundary - 0.0000002, "A ledger before its meal does not skip it")
	ledger = {"at": site - 0.0000001, "cohorts": [{"meal_until": site - 0.00000005}]}
	TerrainLab._reanchor_supply_ledger(ledger, site)
	check(float(ledger.at) == site - 0.0000001, "A meal due between the two clocks keeps the ledger where it is")
	if failed:
		quit(1)
		return
	print("SITE_CLOCK_SHORT_WINDOW_PASS checks=%d" % checks)
	quit(0)
