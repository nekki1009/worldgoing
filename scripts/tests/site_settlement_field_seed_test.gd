extends SceneTree
## 聚落的田留種 (Nekki 2026-12-01, decision 1B, and 「也留」 for fiber and fodder): where a settlement feeds its people, a
## field of its owner keeps one unit of a plain batch as seed (8 grain -> 7 and 1 seed, 5 fiber -> 4 and 1 seed, 10
## fodder -> 9 and 1 seed), with no technology. Seeds were only made by 適地留種 (F02),
## which nobody born in a scenario settlement can operate: a town's seven fields spent 30 seeds in four days and could
## never be sown again. Data only.
## - SiteRuntime.settlement_field_output: the settlement owner's plain grain field gives 7 grain and 1 seed, its fiber
##   and fodder fields one unit less and 1 seed; another owner's field, a building that is no field, another recipe, a
##   batch of the technology tree, a settlement that does not feed its
##   people and a Site without a settlement keep the recipe's own output; the given output is not changed;
## - the day's work by formula (SiteResidentWork.daily_production) gives the same: thirty days leave the seed as it
##   was and 7 grain a batch; without meals a batch still spends its seed for 8 grain;
## - the 11/26 switch to 留種 while seed is low is gone: a field stays on its plain recipe.
## Output: SITE_SETTLEMENT_FIELD_SEED_PASS on success; quit(1) on any failure.
const Runtime = preload("res://scripts/terrain_lab/site_runtime.gd")
const ResidentWork = preload("res://scripts/terrain_lab/site_resident_work.gd")
const ResidentLife = preload("res://scripts/terrain_lab/site_resident_life.gd")

var checks := 0

func _initialize() -> void:
	_run()

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	if condition:
		checks += 1
		return true
	push_error("SITE_SETTLEMENT_FIELD_SEED_FAIL: %s %s" % [message, JSON.stringify(detail) if detail != null else ""])
	quit(1)
	return false

func _farm(owner: int = 1, kind: String = "farm") -> Dictionary:
	return {"kind": kind, "stage": "complete", "owner_faction": owner, "layout_version": Runtime.BUILDING_LAYOUT_VERSION, "batch_paid": false, "production": 0.0, "cells": [0, 1, 2, 3]}

func _state(seeds: int) -> Dictionary:
	return {"settlement": {"meals": 1, "owner_faction": 1}, "capacity": 100000, "minute": 0, "inventory": {"tools": 1, "seeds": seeds},
		"housing": {"11": {"house_id": "1"}, "12": {"house_id": "1"}},
		"households": {"1": {"version": 1, "head": 11, "job": {"feature": "f", "since_day": 0}}},
		"features": {"f": _farm()}}

func _grain(state: Dictionary) -> int:
	var total := int(state.inventory.get("grain", 0))
	for entry: Variant in state.get("food_share", {}).values():
		total += int(entry.get("pending", {}).get("grain", 0))
	return total

func _run() -> void:
	var plain: Dictionary = Runtime.feature_recipe(_farm())
	if not _ok(plain.get("input") == {"seeds": 1} and plain.get("output") == {"grain": 8}, "the plain grain recipe is 1 seed for 8 grain", plain): return
	var state := _state(3)
	var given := {"grain": 8}
	var kept: Dictionary = Runtime.settlement_field_output(state, state.features.f, given)
	if not _ok(kept == {"grain": 7, "seeds": 1} and given == {"grain": 8}, "the settlement's own grain field gives 7 grain and 1 seed; the recipe's record is not changed", [kept, given]): return
	# Everything else keeps the recipe's own output.
	if not _ok(Runtime.settlement_field_output(state, _farm(2), given) == given, "another owner's field"): return
	var fiber: Dictionary = Runtime.feature_recipe(_farm(1, "fiber_farm"))
	var fodder: Dictionary = Runtime.feature_recipe(_farm(1, "fodder_farm"))
	if not _ok(fiber.get("input") == {"seeds": 1} and fiber.get("output") == {"fiber": 5} and fodder.get("input") == {"seeds": 1} and fodder.get("output") == {"fodder": 10}, "a fiber field is 1 seed for 5 fiber, a fodder field 1 seed for 10 fodder", [fiber, fodder]): return
	if not _ok(Runtime.settlement_field_output(state, _farm(1, "fiber_farm"), fiber.output) == {"fiber": 4, "seeds": 1} and fiber.output == {"fiber": 5}, "the settlement's fiber field gives 4 fiber and 1 seed"): return
	if not _ok(Runtime.settlement_field_output(state, _farm(1, "fodder_farm"), fodder.output) == {"fodder": 9, "seeds": 1}, "its fodder field 9 fodder and 1 seed"): return
	if not _ok(Runtime.settlement_field_output(state, _farm(2, "fiber_farm"), fiber.output) == {"fiber": 5} and Runtime.settlement_field_output(state, _farm(1, "kiln"), {"pottery": 2}) == {"pottery": 2}, "another owner's fiber field and a building that is no field keep theirs"): return
	var keeping := _farm()
	keeping["recipe_id"] = "retain_seed"
	var keeping_output: Dictionary = Runtime.feature_recipe(keeping).output
	if not _ok(keeping_output == {"grain": 6, "seeds": 2} and Runtime.settlement_field_output(state, keeping, keeping_output) == keeping_output, "the 留種 recipe keeps its own output", keeping_output): return
	for field: String in ["tech_trial", "farm_trial_protocol", "technology_order", "technology_settlement_order"]:
		var studied := _farm()
		studied[field] = {"id": 1}
		if not _ok(Runtime.settlement_field_output(state, studied, given) == given, "a batch of the technology tree keeps its recorded output: %s" % field): return
	var unfed := _state(3)
	unfed.settlement.erase("meals")
	var wild := _state(3)
	wild.erase("settlement")
	if not _ok(Runtime.settlement_field_output(unfed, unfed.features.f, given) == given and Runtime.settlement_field_output(wild, wild.features.f, given) == given, "without meals, or without a settlement, nothing is kept"): return

	# Thirty days by formula: the seed is as it was, every batch gave 7 grain (the house's share included).
	var minutes := {}
	var made := 0
	for day: int in range(30):
		state["minute"] = day * 1440
		made += ResidentWork.daily_production(state, minutes)
	if not _ok(made >= 30, "the household works its field for thirty days", made): return
	if not _ok(int(state.inventory.get("seeds", 0)) == 3, "thirty days leave the settlement's seed as it was", state.inventory): return
	if not _ok(_grain(state) == made * 7, "every batch gave 7 grain", [made, _grain(state), state.inventory, state.get("food_share")]): return
	if not _ok(not state.features.f.has("recipe_id"), "the field stays on its plain recipe while seed is low"): return
	# One seed is enough to go on for good.
	var last := _state(1)
	var last_minutes := {}
	var last_made := 0
	for day: int in range(10):
		last["minute"] = day * 1440
		last_made += ResidentWork.daily_production(last, last_minutes)
	if not _ok(last_made >= 10 and int(last.inventory.get("seeds", 0)) == 1, "one seed is enough to go on", [last_made, last.inventory]): return
	# Without meals a batch still spends its seed for 8 grain and stops when the seed is gone.
	var spent_minutes := {}
	var spent := 0
	for day: int in range(30):
		unfed["minute"] = day * 1440
		spent += ResidentWork.daily_production(unfed, spent_minutes)
	if not _ok(spent == 3 and int(unfed.inventory.get("seeds", 0)) == 0 and int(unfed.inventory.get("grain", 0)) == 24, "without meals three seeds are three batches of 8 grain", [spent, unfed.inventory]): return
	# The 11/26 switch to 留種 is gone (nobody born in a settlement could work a field it had switched).
	var names := {}
	for method: Dictionary in (ResidentLife as Script).get_script_method_list(): names[str(method.name)] = true
	if not _ok(not names.has("_choose_recipes"), "the daily switch to the 留種 recipe is gone"): return
	print("SITE_SETTLEMENT_FIELD_SEED_PASS: ", checks, " checks; ", made, " batches in thirty days")
	quit(0)
