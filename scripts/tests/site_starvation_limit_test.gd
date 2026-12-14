extends SceneTree
## SiteController.starvation_limit: the game seconds until a cohort short of food begins to starve (hunger 48). A step cut
## at that boundary leaves the hunger one ulp short of 48 about every other time; the next boundary was then 2.6e-11 game
## seconds ahead, zero action time, and cut every native begin window of the crowd Site to zero for ever (found
## 2026-11-29, the 6th head's village). A boundary within Sustain.EPS is reached (INF: no cut); Sustain charges the hunger
## past 48 inside the next step as it does inside any step.
const Sustain = preload("res://scripts/terrain_lab/site_sustain.gd")
var checks := 0
var failed := false

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failed = true
		push_error("SITE_STARVATION_LIMIT_FAIL: " + message)

func _initialize() -> void:
	var residue := 47.99999999999999 # one ulp short of 48, as a cut step leaves it
	check(residue < 48.0 and (48.0 - residue) * Sustain.HOUR < 0.000000001, "The fixture is a rounding residue short of 48 (%.20f s ahead)" % ((48.0 - residue) * Sustain.HOUR))
	check(SiteController.starvation_limit(residue, 1.0) == INF, "A boundary a residue ahead is reached: no cut")
	check(SiteController.starvation_limit(48.0, 1.0) == INF and SiteController.starvation_limit(60.0, 0.5) == INF, "A starving cohort has no boundary ahead")
	check(SiteController.starvation_limit(10.0, 0.0) == INF and SiteController.starvation_limit(10.0, -0.1) == INF, "A fed cohort has none")
	check(absf(SiteController.starvation_limit(47.0, 1.0) - 3600.0) < 0.000001, "One hour short at full deficit: 3600 s")
	check(absf(SiteController.starvation_limit(47.0, 0.5) - 7200.0) < 0.000001, "One hour short at half deficit: 7200 s")
	check(absf(SiteController.starvation_limit(48.0 - 0.000001, 1.0) - 0.0036) < 0.0000001, "A boundary 3.6 ms ahead still cuts")
	# Sustain itself crosses 48 inside a step: from the residue, one hour without food costs one hour's damage.
	var members := {7: {"hp": 100.0}}
	var state := Sustain.create(1000.0, 1)
	check(Sustain.add_members(state, members, [7]).ok, "A member joins the ledger")
	state.cohorts[0]["hunger"] = residue
	state.cohorts[0]["coverage"] = 0.0
	state.cohorts[0]["meal_until"] = Sustain._next_meal(1000.0)
	var advanced: Dictionary = Sustain.advance_to(state, members, {}, 1000.0 + Sustain.HOUR)
	check(advanced.ok and absf(float(advanced.damage.get(7, 0.0)) - 1.0) < 0.000001 and absf(float(members[7].hp) - 99.0) < 0.000001, "Sustain charges the hour past 48 inside the step: %s" % str(advanced.get("damage", advanced)))
	if failed:
		quit(1)
		return
	print("SITE_STARVATION_LIMIT_PASS checks=%d" % checks)
	quit(0)
