extends SceneTree
## Probe (diagnostic, prints only): how a 選現成人物 start of demo A eats when the player does nothing. Births
## `--role=leader|head|chief|captain` (`--index=N`, the N-th of the role), runs the world at x16 for `--days=N` (default
## 15) and prints at every game day's turn (FOODLOG):
## - the controlled person: hp, hunger hours, coverage, the food his own supply holds (team stock or house pantries);
## - the Site's public food: the camp stock and the owner faction's warehouses, by kind, and whether the settlement
##   feeds its people (`meals`);
## - the Site's people: living, starving (cohorts at hunger >= 48 h) and dead rows, by team.
## The run ends early when the controlled person dies (the game then waits for the player), saying how he was fed.
## Asked by Nekki 2026-12-01: "村長可吃公糧，也幫我想一下其他身份的情況".
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const ScenarioPeople = preload("res://scripts/main_menu/scenario_people.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const PACKAGE := "res://assets/scenarios/demo_a/demo_a.json"
const FOODS := ["grain", "wild_food", "fish", "meat"]

var _finished := false

func _arg(name: String, fallback: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--" + name + "="): return argument.get_slice("=", 1)
	return fallback

func _initialize() -> void:
	create_timer(3300.0).timeout.connect(func() -> void: _end("FOODLOG_FAIL 3300-second deadline", 1))
	_run.call_deferred()

func _end(line: String, code: int) -> void:
	if _finished: return
	_finished = true
	print(line)
	TerrainArmy.release_contact_source()
	quit(code)

func _foods(holder: Variant) -> Dictionary:
	var result := {}
	if holder is Dictionary:
		for food: String in FOODS:
			if int(holder.get(food, 0)) > 0: result[food] = int(holder[food])
	return result

func _total(foods: Dictionary) -> int:
	var total := 0
	for food: String in foods: total += int(foods[food])
	return total

## The supply ledger that feeds `identity`: {where, hunger, coverage, people, food, rations}.
func _feeding(site: Dictionary, identity: int) -> Dictionary:
	for key: String in site.get("team_supply", {}):
		var entry: Dictionary = site.team_supply[key]
		for cohort: Dictionary in entry.get("sustain", {}).get("cohorts", []):
			if not (identity in cohort.ids or float(identity) in cohort.ids): continue
			var food := {}
			var open := float(entry.get("sustain", {}).get("open_rations", 0.0))
			if entry.has("locations"):
				for place: String in entry.locations:
					var held := _foods(entry.locations[place].get("inventory", {}))
					for kind: String in held: food[kind] = int(food.get(kind, 0)) + int(held[kind])
					open += float(entry.locations[place].get("open_rations", 0.0))
			else: food = _foods(entry.get("inventory", {}))
			return {"where": "team %s%s" % [key, " (house pantries)" if entry.has("locations") else " (team stock)"], "hunger": float(cohort.hunger), "coverage": float(cohort.coverage), "people": cohort.ids.size(), "food": food, "rations": float(_total(food)) + open}
	var personal: Dictionary = site.get("person_supply", {}).get(str(identity), {})
	for cohort: Dictionary in personal.get("cohorts", []):
		return {"where": "alone", "hunger": float(cohort.hunger), "coverage": float(cohort.coverage), "people": 1, "food": {}, "rations": 0.0}
	return {"where": "no supply ledger", "hunger": -1.0, "coverage": -1.0, "people": 0, "food": {}, "rations": 0.0}

func _log(lab: TerrainLab, day: int) -> void:
	var site: Dictionary = lab.terrain.site
	var identity := int(lab.controlled_person_id())
	var person: Dictionary = lab.site_controller.person_actions._person(identity, false)
	var fed := _feeding(site, identity)
	var settlement: Variant = site.get("settlement", {})
	var owner := int(settlement.get("owner_faction", -1)) if settlement is Dictionary else -1
	var camp := _foods(site.get("inventory", {}))
	var warehouses := {}
	for key: Variant in site.get("stockpiles", {}):
		var feature: Variant = site.get("features", {}).get(key, {})
		if feature is Dictionary and str(feature.get("kind", "")) == "warehouse" and int(feature.get("owner_faction", -1)) == owner:
			var held := _foods(site.stockpiles[key].get("cargo", {}))
			for kind: String in held: warehouses[kind] = int(warehouses.get(kind, 0)) + int(held[kind])
	var living := 0
	var dead := 0
	var starving := 0
	var hungry := 0
	var by_team: Array = []
	for owner_ref: Variant in lab.team_owners():
		if not is_instance_valid(owner_ref) or not owner_ref.has_army(): continue
		var alive := 0
		var fallen := 0
		for index: Variant in owner_ref.combat_units if owner_ref.combat_units is Dictionary else range(owner_ref.combat_units.size()):
			if float(owner_ref.combat_hot_get(int(index), &"hp", 0.0)) > 0.0: alive += 1
			else: fallen += 1
		living += alive
		dead += fallen
		by_team.append("%d:f%d %d+%d" % [int(owner_ref.team_id), int(owner_ref.faction_id), alive, fallen])
	for entry: Dictionary in site.get("team_supply", {}).values():
		for cohort: Dictionary in entry.get("sustain", {}).get("cohorts", []):
			if float(cohort.hunger) >= 48.0: starving += cohort.ids.size()
			elif float(cohort.coverage) < 1.0: hungry += cohort.ids.size()
	print("FOODLOG day %d minute %s: player hp %.1f hunger %.1f h coverage %.2f fed by %s holding %s (%.1f rations) | public: camp %s warehouses %s (%d), meals %s, owner faction %d | people living %d dead %d starving %d short %d | teams %s" % [
		day, str(site.get("minute")), float(person.get("hp", -1.0)), float(fed.hunger), float(fed.coverage), str(fed.where), str(fed.food), float(fed.rations),
		str(camp), str(warehouses), _total(camp) + _total(warehouses), str(int(settlement.get("meals", 0)) if settlement is Dictionary and not settlement.is_empty() else "no settlement"), owner,
		living, dead, starving, hungry, ", ".join(by_team).left(260)])

func _run() -> void:
	var role := _arg("role", "head")
	var days := int(_arg("days", "15"))
	var person: Dictionary = {}
	var skip := int(_arg("index", "0"))
	for row: Dictionary in ScenarioPeople.people(PACKAGE).get("people", []):
		if str(row.role) != role: continue
		if skip > 0:
			skip -= 1
			continue
		person = row
		break
	if person.is_empty() or not RegionEntry.request_new_world(person.site, {"name": str(person.name)}, "吃飯", "", PACKAGE, {"mode": "neutral"}, {"surname": str(person.name).left(1)}, {"free_points": false, "template": "", "scenario": {"id": "demo_a_kaiken", "version": 1}}, [], {"name": str(person.name)}):
		return _end("FOODLOG_FAIL refused", 1)
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	var deadline := Time.get_ticks_msec() + 600000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if lab == null: return _end("FOODLOG_FAIL not born", 1)
	for _frame: int in range(5): await process_frame
	var controller: SiteController = lab.site_controller
	var slot: RegionSaveSlot = controller.region_slot
	lab.simulation_speed = 16.0
	var first_day := int(float(slot.control.logical_game_seconds) / Bandit.DAY)
	var last_day := first_day
	var last_clock := float(slot.control.logical_game_seconds)
	var still := 0
	print("FOODLOG %s index %s at %s" % [role, _arg("index", "0"), str(person.site)])
	_log(lab, 0)
	for frame: int in range(4000000):
		await process_frame
		if _finished: return
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			return _end("FOODLOG_FAIL a step fault on day %d: %s (hex %s)" % [last_day - first_day, str(controller._original_step_fault.get("code", "")), str(controller._original_step_fault.get("message", "")).to_utf8_buffer().hex_encode()], 1)
		var clock := float(slot.control.logical_game_seconds)
		if clock > last_clock:
			last_clock = clock
			still = 0
		else:
			still += 1
			if still == 300 and paused:
				var death: Dictionary = controller.family_continuity.death_tick()
				if death.get("ok", false) and str(death.get("status", "")) == "DEAD":
					_log(lab, last_day - first_day)
					return _end("FOODLOG_END %s died on day %d (Site minute %s): %s" % [role, last_day - first_day, str(lab.terrain.site.get("minute")), str(_feeding(lab.terrain.site, int(death.person_id)))], 0)
			if still >= 3000: return _end("FOODLOG_FAIL the world stands still on day %d (message %s)" % [last_day - first_day, str(controller.message.text).to_utf8_buffer().hex_encode() if controller.message != null else ""], 1)
		var day := int(clock / Bandit.DAY)
		if day == last_day: continue
		last_day = day
		_log(lab, day - first_day)
		if day - first_day >= days: break
	_end("FOODLOG_END %s lived %d days" % [role, last_day - first_day], 0)
