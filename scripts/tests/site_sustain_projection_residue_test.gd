extends SceneTree
## SiteController._native_sustain_point_projection takes a point narrower than the ledger clock's own resolution as a
## piece that moves nothing (as Sustain.advance_to does when its target equals the ledger's `at`): a point of
## 2.557954e-11 game s at the noon meal 302400 s (ulp 5.8e-11) was refused INVALID_TIME at every step and the world
## stood still (found 2026-11-29, the 6th head's village, day 4 noon). An ordinary point still advances the ledger and
## feeds at the meal, and a non-positive one is still refused.
const Sustain = preload("res://scripts/terrain_lab/site_sustain.gd")
var checks := 0
var failed := false

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failed = true
		push_error("SITE_SUSTAIN_PROJECTION_RESIDUE_FAIL: " + message)

func _held(at: float, meal_until: float, seconds: float) -> Dictionary:
	var members := {11: {"hp": 100.0}, 12: {"hp": 80.0}}
	var state := Sustain.create(at, 1)
	var added: Dictionary = Sustain.add_members(state, members, [11, 12])
	check(added.ok, "The fixture's members join the ledger")
	state.cohorts[0]["meal_until"] = meal_until
	state.cohorts[0]["coverage"] = 1.0
	return {"state_values": state, "stock_values": {"grain": 20}, "stock_sources": [], "members": members, "life": {},
		"seconds": seconds, "revision": 0}

func _initialize() -> void:
	var controller := SiteController.new()
	var residue := 2.557954e-11
	check(302400.0 + residue == 302400.0, "The residue is below the ledger clock's resolution at noon (else this proves nothing)")
	var held := _held(302400.0, 324000.0, residue)
	var projected: Dictionary = controller._native_sustain_point_projection(held, [])
	check(projected.ok, "A residue point is projected: %s" % str(projected.get("message", "")))
	if projected.ok:
		check(float(projected.state.at) == 302400.0 and float(projected.state.cohorts[0].meal_until) == 324000.0, "It moves nothing")
		check(projected.damage.is_empty() and int(projected.revision_delta) == 0 and float(projected.morale_delta) == 0.0, "It eats, hurts and changes nothing")
	var ordinary: Dictionary = controller._native_sustain_point_projection(_held(302400.0, 324000.0, 60.0), [])
	check(ordinary.ok and float(ordinary.state.at) == 302460.0, "An ordinary point still advances the ledger: %s" % str(ordinary.get("state", {}).get("at", ordinary.get("message", ""))))
	var meal: Dictionary = controller._native_sustain_point_projection(_held(302399.0, 302400.0, 2.0), [])
	check(meal.ok and float(meal.state.at) == 302401.0 and float(meal.state.cohorts[0].meal_until) > 302400.0, "A point across the meal still feeds at it: %s" % str(meal.get("state", {}).get("cohorts", meal.get("message", ""))))
	var zero: Dictionary = controller._native_sustain_point_projection(_held(302400.0, 324000.0, 0.0), [])
	check(zero.ok and float(zero.state.at) == 302400.0, "A zero point moves nothing (the loop never runs)")
	controller.free()
	if failed:
		quit(1)
		return
	print("SITE_SUSTAIN_PROJECTION_RESIDUE_PASS checks=%d" % checks)
	quit(0)
