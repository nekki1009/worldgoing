extends SceneTree
## 2026-12-06: a vehicle that leaves a Site's vehicles also leaves the finance records that name it as a holder.
## Before the fix an NPC siege team's daily finance AI bound its ram as pay source; clearing the ram's wreck left the
## record pointing at a missing vehicle and SiteFinance.validate refused every later save (CORRUPT_SAVE 財政來源車輛不存在).
## Data only (headless): SiteRuntime.release_finance_vehicle, which cancel-build, remove_siege_vehicle and
## clear_siege_wreck call; the live wreck clearance path is covered by site_siege_last_wreck_event_guard_test.

const Finance = preload("res://scripts/terrain_lab/site_finance.gd")

var failures := 0

func _check(ok: bool, label: String, details: Variant = null) -> void:
	if ok: return
	failures += 1
	printerr("SITE_FINANCE_VEHICLE_RELEASE_FAIL ", label, " ", details)

func _vehicle_source(site_id: String, vehicle_id: String) -> Dictionary:
	return {"kind": "vehicle", "site_id": site_id, "vehicle_id": vehicle_id}

func _initialize() -> void:
	var ram_team := {"kind": "team", "site_id": "s1", "org_id": "3"}
	var cart_team := {"kind": "team", "site_id": "s1", "org_id": "4"}
	var away_team := {"kind": "team", "site_id": "s1", "org_id": "5"}
	var ram_record := Finance.empty_record(ram_team, 0)
	ram_record["pay_source"] = _vehicle_source("s1", "7")
	ram_record["treasury"] = _vehicle_source("s1", "7")
	var cart_record := Finance.empty_record(cart_team, 0)
	cart_record["pay_source"] = _vehicle_source("s1", "8")
	var away_record := Finance.empty_record(away_team, 0)
	away_record["pay_source"] = _vehicle_source("s2", "7") # same vehicle id on another Site: not this Site's holder
	var state := {"id": "s1", "vehicles": {"7": {"kind": "ram"}, "8": {"kind": "cart"}},
		"finance": {Finance.org_key(ram_team): ram_record, Finance.org_key(cart_team): cart_record, Finance.org_key(away_team): away_record}}
	var before: Dictionary = Finance.validate(state)
	_check(before.ok, "fixture validates with both vehicles present", before)
	state.vehicles.erase("7")
	var dangling: Dictionary = Finance.validate(state)
	_check(not dangling.ok and dangling.code == "CORRUPT_SAVE", "a record naming a removed vehicle is refused (the old failure)", dangling)
	SiteRuntime.release_finance_vehicle(state, "7")
	var after: Dictionary = Finance.validate(state)
	_check(after.ok, "save validates after the release", after)
	_check((ram_record.pay_source as Dictionary).is_empty() and (ram_record.treasury as Dictionary).is_empty(), "every field naming the removed vehicle is unbound", ram_record)
	_check(cart_record.pay_source == _vehicle_source("s1", "8"), "another team's own vehicle stays bound", cart_record.pay_source)
	_check(away_record.pay_source == _vehicle_source("s2", "7"), "a holder on another Site with the same id stays bound", away_record.pay_source)
	SiteRuntime.release_finance_vehicle({"id": "s1"}, "7") # no finance section: nothing to do, no error
	if failures == 0:
		print("SITE_FINANCE_VEHICLE_RELEASE_PASS 6 checks")
		quit(0)
	else:
		quit(1)
