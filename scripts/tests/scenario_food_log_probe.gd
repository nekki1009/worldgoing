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
const PerfTraceProbe = preload("res://scripts/terrain_lab/perf_trace.gd")
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const ScenarioPeople = preload("res://scripts/main_menu/scenario_people.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const BanditFormula = preload("res://scripts/region_lab/region_bandit_formula.gd")
const HangTrace = preload("res://scripts/tests/hang_trace.gd")
const Aftermath = preload("res://scripts/terrain_lab/site_bandit_aftermath.gd")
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

## The pending region point of a Lab, in a few words.
func _point_state(name: String, lab: Variant) -> String:
	if lab == null or not is_instance_valid(lab): return name + " gone"
	var point: Dictionary = lab._region_point_pending
	if point.is_empty(): return "%s no point (consuming %s)" % [name, str(lab._region_point_consuming)]
	var endpoint: Dictionary = point.get("native_checked", {})
	return "%s point complete %s consuming %s endpoint %s finished %s keys %s" % [name, str(point.get("interval_complete", "-")), str(lab._region_point_consuming),
		"empty" if endpoint.is_empty() else "kept", str(endpoint.get("finished", "-")), str(endpoint.keys())]

## How many dictionaries and arrays a value holds, itself included.
func _containers(value: Variant, depth: int) -> int:
	if depth > 48 or not (value is Dictionary or value is Array): return 0
	var total := 1
	if value is Dictionary:
		for key: Variant in value: total += _containers(value[key], depth + 1)
	else:
		for entry: Variant in value: total += _containers(entry, depth + 1)
	return total

func _copy_tree(from: String, to: String) -> bool:
	var source := DirAccess.open(from)
	if source == null or DirAccess.make_dir_recursive_absolute(to) != OK: return false
	for file: String in source.get_files():
		if source.copy(from.path_join(file), to.path_join(file)) != OK: return false
	for folder: String in source.get_directories():
		if not _copy_tree(from.path_join(folder), to.path_join(folder)): return false
	return true

func _end(line: String, code: int) -> void:
	if _finished: return
	_finished = true
	print(line)
	HangTrace.stop()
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

func _hex(text: String) -> String:
	return "'" + text.to_utf8_buffer().hex_encode() + "'"

## What every assigned worker's task says now (mode, action, target kind, status), the blocked reasons of the step's
## prepared work, and what a fresh choice would answer for the first worker without a target.
func _work_dump(lab: TerrainLab, day: int, minute_of_day: int) -> void:
	var wt: RefCounted = lab.site_controller.work_team
	var tasks := {}
	var asked := false
	for identity: int in wt.active_ids():
		var person: Dictionary = wt._person(identity)
		if person.is_empty(): continue
		var task: Dictionary = person.row.get("work_task", {})
		var target := str(task.get("target", ""))
		var key := "%s|%s|%s|%s" % [str(task.get("mode", "")), str(task.get("action", "")), target.get_slice(":", 0) if not target.is_empty() else "-", _hex(str(task.get("status", "")))]
		tasks[key] = int(tasks.get(key, 0)) + 1
		if target.is_empty() and not asked:
			asked = true
			var team: Variant = person.owner
			var index := int(person.unit)
			var threats := {}
			var occupied := func(cell: Vector2i) -> bool: return wt._occupied(cell, team, index) or bool(lab._fatigue_threat(cell, team.faction_id, team, index, threats))
			var excluded: Dictionary = wt.reserved_targets(identity)
			var household: Dictionary = (load("res://scripts/terrain_lab/site_resident_work.gd") as Script).call("excluded_for", lab.terrain.site, identity)
			var choice: Dictionary = SiteRuntime.choose_task(lab.terrain, person.cell, occupied, task.duplicate(true), person.row.cargo, excluded.merged(household), int(team.faction_id))
			print("FOODLOG work day %d %02d:%02d fresh choice for %d: %s %s %s; claims %d, household exclusions %d, job %s, retry %.1f" % [day, minute_of_day / 60, minute_of_day % 60, identity, str(choice.get("code", "ok" if choice.get("ok", false) else "?")), _hex(str(choice.get("message", ""))), str(choice.get("target", "")),
				excluded.size(), household.size(), JSON.stringify((load("res://scripts/terrain_lab/site_resident_work.gd") as Script).call("job_of", lab.terrain.site, identity)).left(120), float(wt._retry_left.get(identity, 0.0))])
	var blocked := {}
	for entry: Dictionary in wt._prepared_work:
		var why := _hex(str(entry.get("blocked", "")))
		blocked[why] = int(blocked.get(why, 0)) + 1
	var zones: Array = []
	for zone: Dictionary in lab.terrain.site.get("zones", []):
		if str(zone.get("action", "")) == "operate": zones.append("%s:%s" % [str(zone.get("feature", "")), "on" if bool(zone.get("active", false)) else "off"])
	# Every crowd team's shared fatigue pool: fatigue, rest counter, people bound to it, order; members at home (absent).
	var pools: Array = []
	for owner_ref: Variant in lab.team_owners():
		if not is_instance_valid(owner_ref) or not owner_ref.has_army() or not "formation_index" in owner_ref: continue
		var state: Dictionary = lab.crowd_site.formation_state(int(owner_ref.formation_index))
		var absent := 0
		var resting := 0
		for index: Variant in owner_ref.combat_units:
			if int(lab.crowd_site._absent_kind(int(index))) != 0: absent += 1
			if bool(owner_ref.combat_hot_get(int(index), &"work_resting", false)): resting += 1
		pools.append("team %d: fatigue %.1f rest %.1f bound %d order %d, %d of %d at home, %d work-resting" % [int(owner_ref.team_id), float(state.get("fatigue", -1.0)), float(state.get("fatigue_rest", -1.0)), int(state.get("fatigue_count", -1)), int(state.get("order", -1)), absent, owner_ref.combat_units.size(), resting])
	# In the evening and at night: every housed resident who is not inside his house, and what holds him.
	if minute_of_day >= 1140 or minute_of_day < 420:
		var Housing: Script = load("res://scripts/terrain_lab/site_housing.gd")
		var Schedule: Script = load("res://scripts/terrain_lab/site_resident_schedule.gd")
		var out: Array = []
		for key: String in lab.terrain.site.get("housing", {}):
			var identity := int(key)
			if lab.crowd_site.is_at_home(identity): continue
			var body: Dictionary = lab.site_controller.person_actions._person(identity, false)
			if body.is_empty() or float(body.hp) <= 0.0: continue
			var home: Dictionary = lab.terrain.site.housing[key]
			var job: Dictionary = lab.site_controller.person_actions._jobs.get(key, {})
			var speed := Vector2(float(lab.crowd_site.soldier_state(int(body.unit)).get("vx", 0.0)), float(lab.crowd_site.soldier_state(int(body.unit)).get("vy", 0.0))).length()
			out.append("%d at %s home %s house %s%s%s job %s%s speed %.2f lodges %s attends %s sched %s place %s" % [identity, str(body.cell), str(lab.terrain.cell_from_index(int(home.cell))), str(home.house_id),
				" MOVING" if bool(body.moving) else "", " assigned" if wt.is_assigned(identity) else "", str(job.get("kind", "-")), (" paused " + str(job.get("paused", ""))) if not job.is_empty() else "", speed,
				str(Schedule.call("house_lodges", lab, identity, body)), str(Housing.call("_attends", lab, identity)), str(Housing.call("schedule_authority", lab, body)),
				str(Schedule.call("place_at", Schedule.call("minute_of_day", float(lab.terrain.site.get("minute", 0))), Schedule.call("diligence_of", body)))])
		print("FOODLOG night day %d %02d:%02d: %d housed residents outside: %s | last schedule %s" % [day, minute_of_day / 60, minute_of_day % 60, out.size(), "; ".join(out).left(2600), str(lab.site_controller.last_resident_schedule)])
		if not out.is_empty() and out.size() <= 10: _stuck_dump(lab, day, minute_of_day)
	print("FOODLOG work day %d %02d:%02d: assigned %d, tasks %s, prepared %d blocked %s | pools: %s" % [day, minute_of_day / 60, minute_of_day % 60, wt.active_ids().size(), str(tasks).left(700), wt._prepared_work.size(), str(blocked).left(300), "; ".join(pools).left(600)])

## Why each housed resident still outside at deep night cannot go home: the housing context, his route with and without
## the people in the way, who stands on the first blocked cell, and a map of the cells around them (### not walkable,
## a number = the person standing there, + before it = more than one, h = somebody's home cell).
func _stuck_dump(lab: TerrainLab, day: int, minute_of_day: int) -> void:
	var Housing: Script = load("res://scripts/terrain_lab/site_housing.gd")
	var actions: RefCounted = lab.site_controller.person_actions
	var requester := int(Housing.get_script_constant_map().get("SCHEDULE_REQUESTER", -1))
	var standing := {}
	for id_key: Variant in lab.crowd_site._index_by_id:
		var index := int(lab.crowd_site._index_by_id[id_key])
		if int(lab.crowd_site._absent_kind(index)) != 0: continue
		var state: Dictionary = lab.crowd_site.soldier_state(index)
		if state.is_empty() or float(state.get("hp", 1.0)) <= 0.0: continue
		var at := Vector2i(floori(float(state.px)), floori(float(state.py)))
		if not standing.has(at): standing[at] = []
		standing[at].append(int(id_key))
	var homes := {}
	for key: String in lab.terrain.site.get("housing", {}): homes[lab.terrain.cell_from_index(int(lab.terrain.site.housing[key].cell))] = int(key)
	var low := Vector2i(1 << 20, 1 << 20)
	var high := Vector2i(-1, -1)
	for key: String in lab.terrain.site.get("housing", {}):
		var identity := int(key)
		if lab.crowd_site.is_at_home(identity): continue
		var body: Dictionary = actions._person(identity, false)
		if body.is_empty() or float(body.hp) <= 0.0: continue
		var home: Dictionary = lab.terrain.site.housing[key]
		var destination: Vector2i = lab.terrain.cell_from_index(int(home.cell))
		var checked: Dictionary = Housing.call("context", lab, identity, str(home.house_id), requester, false, false)
		var blocker: Callable = actions.prison_route_blocker([identity])
		var free: Array[Vector2i] = lab.terrain.path_between(body.cell, destination)
		var real: Array[Vector2i] = lab.terrain.path_between(body.cell, destination, blocker)
		var first := "-"
		if real.is_empty():
			for cell: Vector2i in free:
				if bool(blocker.call(cell)):
					first = "%s held by %s" % [str(cell), str(standing.get(cell, []))]
					break
		print("FOODLOG stuck day %d %02d:%02d: %d at %s (walkable %s, in cell %s) home %s: context %s %s, busy %s, drifting %s, route free %d real %d, first blocked %s" % [day, minute_of_day / 60, minute_of_day % 60, identity, str(body.cell),
			str(lab.terrain.is_walkable(body.cell)), str(standing.get(body.cell, [])), str(destination), str(checked.get("code", "ok" if checked.get("ok", false) else "?")), _hex(str(checked.get("message", ""))),
			str(actions.is_busy(identity)), str(Housing.call("drifting", body)), free.size(), real.size(), first])
		for cell: Vector2i in [body.cell, destination]:
			low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
			high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
	if high.x < 0: return
	low = Vector2i(maxi(0, low.x - 3), maxi(0, low.y - 3))
	high = Vector2i(mini(lab.terrain.size.x - 1, high.x + 3), mini(lab.terrain.size.y - 1, high.y + 3))
	var header := ""
	for x: int in range(low.x, high.x + 1): header += "%3d" % (x % 100)
	print("FOODLOG map	 %s" % header)
	for y: int in range(low.y, high.y + 1):
		var line := ""
		for x: int in range(low.x, high.x + 1):
			var cell := Vector2i(x, y)
			var people: Array = standing.get(cell, [])
			if not lab.terrain.is_walkable(cell): line += "###"
			elif not people.is_empty(): line += ("+" if people.size() > 1 else " ") + ("%2d" % (int(people[0]) % 100))
			elif homes.has(cell): line += "  h"
			else: line += "  ."
		print("FOODLOG map %3d %s" % [y, line])

func _log(lab: TerrainLab, day: int) -> void:
	# `--mem` (2026-12-03): memory and object counts each game day, to see whether anything grows without bound.
	if "--mem" in OS.get_cmdline_user_args():
		print("FOODLOG mem day %d: static %.1f MB, texture %.1f MB, video %.1f MB, buffer %.1f MB, objects %d, nodes %d, resources %d, orphan nodes %d, Labs %d" % [day,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
			int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			get_root().find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is TerrainLab).size()])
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
			var alive_here := 0 # the dead stay listed in their cohort; only the living count as starving
			for member: Variant in cohort.ids:
				if float(lab.site_controller.person_actions._person(int(member), false).get("hp", 0.0)) > 0.0: alive_here += 1
			if float(cohort.hunger) >= 48.0: starving += alive_here
			elif float(cohort.coverage) < 1.0: hungry += alive_here
	# The owner's farms: [recipe, batch paid, production minutes, status] each, and what they need to start a batch.
	var farms: Array = []
	for key: Variant in site.get("features", {}):
		var farm: Variant = site.features[key]
		if not farm is Dictionary or str(farm.get("kind", "")) != "farm" or int(farm.get("owner_faction", -1)) != owner: continue
		farms.append("%s:%s%s %.0f '%s'" % [str(key), str(farm.get("recipe_id", "plain")), " paid" if bool(farm.get("batch_paid", false)) else "", float(farm.get("production", 0.0)), str(farm.get("status", "")).to_utf8_buffer().hex_encode().left(60)])
	var workers := 0
	var working := 0
	if lab.site_controller.work_team != null:
		workers = lab.site_controller.work_team.active_ids().size()
		for worker: int in lab.site_controller.work_team.active_ids():
			var row: Dictionary = lab.site_controller.work_team._person(worker).get("row", {})
			if str(row.get("work_task", {}).get("mode", "")) == "work": working += 1
	print("FOODLOG farms day %d: seeds %d tools %d, workers %d (%d at work now), %s" % [day, int(site.get("inventory", {}).get("seeds", 0)), int(site.get("inventory", {}).get("tools", 0)), workers, working, ", ".join(farms).left(900)])
	print("FOODLOG day %d minute %s: player hp %.1f hunger %.1f h coverage %.2f fed by %s holding %s (%.1f rations) | public: camp %s warehouses %s (%d), meals %s, owner faction %d | people living %d dead %d starving %d short %d | teams %s" % [
		day, str(site.get("minute")), float(person.get("hp", -1.0)), float(fed.hunger), float(fed.coverage), str(fed.where), str(fed.food), float(fed.rations),
		str(camp), str(warehouses), _total(camp) + _total(warehouses), str(int(settlement.get("meals", 0)) if settlement is Dictionary and not settlement.is_empty() else "no settlement"), owner,
		living, dead, starving, hungry, ", ".join(by_team).left(260)])
	# 山賊吃飯 (3A): the hoard, hunger and fed day of every band whose lair this Site is, (SiteBanditFood).
	var registry: Dictionary = lab.site_controller.region_slot.control.get("faction_registry", {}) if lab.site_controller.region_slot != null else {}
	for key: Variant in registry.get("entries", {}):
		var band: Variant = registry.entries[key].get("bandit")
		if not band is Dictionary or not band.get("lair") is Dictionary or str(band.lair.get("site_id", "")) != str(site.get("id", "")): continue
		print("FOODLOG band %s day %d: hoard %s hunger %s fed_day %s fallen %s" % [str(key), day, JSON.stringify(band.get("hoard", {})), str(band.get("hunger", 0)), str(band.get("fed_day", "-")), str(band.get("fallen", 0))])
	# 山賊吃飯 (3A), the whole world: every band's food, hunger, people lost and heat, and the day's formula raids.
	var bands: Array = []
	var band_keys: Array = registry.get("entries", {}).keys()
	band_keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for band_key: Variant in band_keys:
		var row: Dictionary = registry.entries[band_key]
		var table: Variant = row.get("bandit")
		if str(row.get("kind", "")) != "bandit" or not table is Dictionary: continue
		var food := 0
		for item: String in ["grain", "wild_food", "fish", "meat"]: food += int(table.get("hoard", {}).get(item, 0))
		bands.append("%s%s food %d hunger %d lost %d heat %d raids %d" % [str(band_key), "" if str(row.get("status", "")) == "active" else "(" + str(row.get("status", "")) + ")", food, int(table.get("hunger", 0)), int(table.get("fallen", 0)), int(table.get("heat", 0)), table.get("raided", {}).size()])
	var formula: Dictionary = lab.site_controller.region_slot.get_meta(&"bandit_formula_last", {}) if lab.site_controller.region_slot != null else {}
	var raids: Array = []
	for raid: Variant in formula.get("raids", []):
		if raid is Dictionary: raids.append("%s->%s %s took %s" % [str(raid.get("band", "")), str(raid.get("target", "")), "won" if bool(raid.get("won", false)) else "lost", JSON.stringify(raid.get("taken", {}))])
	print("FOODLOG world day %d: %s | formula day %s raids: %s" % [day, "; ".join(bands), str(formula.get("day", "-")), "; ".join(raids).left(900)])
	# `--band-why`: what every band's chief reckons with today (why a hungry band does not go out): his armed people,
	# the settlements he knows within reach, and what refuses each of them.
	if "--band-why" in OS.get_cmdline_user_args() and lab.site_controller.region_slot != null:
		var why_slot: Variant = lab.site_controller.region_slot
		for why_key: Variant in band_keys:
			var why_row: Dictionary = registry.entries[why_key]
			var why_table: Variant = why_row.get("bandit")
			if str(why_row.get("kind", "")) != "bandit" or str(why_row.get("status", "")) != "active" or not why_table is Dictionary or not why_table.get("lair") is Dictionary: continue
			var why_band := int(why_key)
			var why_lair := str(why_table.lair.site_id)
			var why_home: Dictionary = BanditFormula.summary(why_slot, BanditFormula.site_key(why_lair))
			var why_armed: int = BanditFormula.attack(why_home.summary.people, why_band) - int(why_table.get("fallen", 0)) if why_home.ok else -1
			var why_size: int = BanditFormula.band_people(why_home.summary.people, why_band) if why_home.ok else -1
			var why_seen: Array = []
			for why_target: Dictionary in BanditFormula.known_settlements(why_slot, why_band, why_lair):
				var why_marks := ""
				if not Aftermath.worth_taking(why_target.stock): why_marks += " nothing-to-take"
				if float(why_armed) < float(why_target.strength) * Bandit.RAID_STRENGTH: why_marks += " too-strong"
				if Bandit.protected(registry, why_band, str(why_target.site_id), day): why_marks += " protected"
				if Bandit.raided_lately(why_table, str(why_target.site_id), day): why_marks += " raided-lately"
				why_seen.append("%s strength %.1f%s" % [BanditFormula.site_key(str(why_target.site_id)), float(why_target.strength), why_marks if not why_marks.is_empty() else " OK"])
			print("FOODLOG why day %d: band %s lair %s open %s raid_ai %s heat %d armed %d of %d near %d rested %s | %s" % [day, str(why_key), BanditFormula.site_key(why_lair), str(BanditFormula.is_open(why_slot, why_lair)), str(why_table.get("raid_ai", false)), int(why_table.get("heat", 0)), why_armed, why_size, BanditFormula.near_keys(why_slot, why_lair).size(), str(Bandit.raid_rested(why_table, day, int(why_key))), "; ".join(why_seen)])

func _run() -> void:
	# `--patch=<res script>|<file>`: this process runs that script with the source of <file> (a candidate of a change;
	# nothing is written to disk). The script object stays the same, so every script that preloaded it runs the candidate.
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if patched == null or candidate.is_empty(): return _end("FOODLOG_FAIL the patch was not read: %s" % argument, 1)
		patched.source_code = candidate
		if patched.reload(true) != OK: return _end("FOODLOG_FAIL the patch does not compile: %s" % argument, 1)
		print("FOODLOG patched %s with %s (%d characters)" % [pair[0], pair[1], candidate.length()])
	# `--hang-trace`: when no frame ends for ten seconds, which functions the main thread is in (hang_trace.gd).
	if "--hang-trace" in OS.get_cmdline_user_args():
		for wanted: String in _arg("stack-of", "").split(",", false): HangTrace.stack_of[wanted] = true
		HangTrace.slow_ms = int(_arg("hang-trace-slow", "0"))
		HangTrace.total = "--hang-trace-total" in OS.get_cmdline_user_args()
		var traced: Dictionary = HangTrace.instrument(["res://scripts/terrain_lab", "res://scripts/region_lab"])
		print("FOODLOG hang trace: %d scripts, %d functions; refused %s" % [int(traced.patched), int(traced.functions), str(traced.refused)])
		HangTrace.start()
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
	# `--continue-from=<a saved user folder>`: no birth; that folder's region_lab is copied into user:// and its last
	# world entered as it was saved (to look again at a moment a long run reached).
	var continued := _arg("continue-from", "")
	if not continued.is_empty():
		if person.is_empty() or not _copy_tree(continued.path_join("region_lab"), "user://region_lab") or not RegionEntry.request_resume(): return _end("FOODLOG_FAIL the saved world was not entered", 1)
	elif person.is_empty() or not RegionEntry.request_new_world(person.site, {"name": str(person.name)}, "吃飯", "", PACKAGE, {"mode": "neutral"}, {"surname": str(person.name).left(1)}, {"free_points": false, "template": "", "scenario": {"id": "demo_a_kaiken", "version": 1}}, [], {"name": str(person.name)}):
		return _end("FOODLOG_FAIL refused", 1)
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	var deadline := Time.get_ticks_msec() + 600000
	var waited := 0
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var scene := current_scene as TerrainLab
		waited += 1
		HangTrace.frame += 1
		if not str(RegionEntry.menu_message).is_empty(): return _end("FOODLOG_FAIL the world was refused: %s (hex %s)" % [str(RegionEntry.menu_message), str(RegionEntry.menu_message).to_utf8_buffer().hex_encode()], 1)
		if waited % 300 == 0 and "--beat" in OS.get_cmdline_user_args() and scene != null and scene.site_controller != null:
			print("FOODLOG waiting to enter, frame %d, %d ms: boot %s; pending %s; message %s" % [waited, Time.get_ticks_msec(), str(scene.site_controller._boot_request.keys()), JSON.stringify(scene.site_controller._region_pending.get("pending", {})).left(900), str(scene.site_controller.message.text) if scene.site_controller.message != null else ""])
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
	var work_dump := "--work-dump" in OS.get_cmdline_user_args()
	# `--beat`: every hundred frames the clock has not moved, where it stands and what the controller says.
	var beat := "--beat" in OS.get_cmdline_user_args()
	var dumped := -1
	print("FOODLOG %s index %s at %s" % [role, _arg("index", "0"), str(person.site)])
	_log(lab, 0)
	# `--grant=F02`: every housed resident knows this family technology from the start (an experiment: what a settlement's
	# fields do when its farmers know seed keeping; the rules themselves are not changed).
	var grant := _arg("grant", "")
	if not grant.is_empty():
		var Technology: Script = load("res://scripts/terrain_lab/site_technology.gd")
		var granted := 0
		for key: String in lab.terrain.site.get("housing", {}):
			var resident: Dictionary = controller.person_actions._person(int(key), false)
			if resident.is_empty() or not resident.body is Dictionary: continue
			var packet: Dictionary = Technology.call("learned_candidate", resident.body.get("technology", {}), grant)
			if packet.is_empty(): continue
			resident.body["technology"] = packet
			granted += 1
		print("FOODLOG granted %s to %d housed residents" % [grant, granted])
	# `--band-home`: for every band with people on this Site, what its going home meets (the real step is taken).
	if "--band-home" in OS.get_cmdline_user_args():
		var Attacked: Script = load("res://scripts/terrain_lab/site_bandit_attacked.gd")
		var home_bands := {}
		for home_team: Dictionary in lab.crowd_site.teams:
			var home_band := int(home_team.get("faction", -1))
			if bool(home_team.get("departed", false)) or home_bands.has(home_band) or not RegionFactionQuery.is_bandit(slot.control.faction_registry, home_band): continue
			home_bands[home_band] = true
			print("FOODLOG band home %d: combat_left %.1f raid_open %s away teams %s order %s battle open %s; go_home -> %s" % [home_band, float(lab.terrain.site.get("combat_left", 0.0)), str(Attacked.call("raid_open", controller, home_band)), str(Aftermath.away_teams(controller, home_band)), str(lab.crowd_site.formation_state(int(home_team.formation)).get("order")), str(lab.crowd_site.battle.open), JSON.stringify(Aftermath.go_home(controller, home_band)).left(1200)])
		if days <= 0: return _end("FOODLOG_END band home", 0)
	# `--cool-bench`: the band day pass on the next 10th day (every band's heat cools): its time and how many registry
	# revisions (saves) it made.
	if "--cool-bench" in OS.get_cmdline_user_args():
		var BanditDayScript: Script = load("res://scripts/terrain_lab/site_bandit_day.gd")
		var bench_today := int(float(slot.control.logical_game_seconds) / Bandit.DAY)
		var bench_day := (bench_today / 10 + 1) * 10
		slot.remove_meta(&"bandit_cooled_day")
		var heats_before: Array = []
		for bench_key: Variant in slot.control.faction_registry.entries: heats_before.append(int(RegionFactionQuery.bandit_of(slot.control.faction_registry, int(bench_key)).get("heat", -1)))
		var revision_before := int(slot.control.faction_registry.revision)
		var cool_began := Time.get_ticks_msec()
		var cool_ran: Dictionary = BanditDayScript.call("run", controller, bench_day)
		var heats_after: Array = []
		for bench_key: Variant in slot.control.faction_registry.entries: heats_after.append(int(RegionFactionQuery.bandit_of(slot.control.faction_registry, int(bench_key)).get("heat", -1)))
		print("FOODLOG cool bench day %d: %d ms, %d registry revisions; heat %s -> %s; actions %d" % [bench_day, Time.get_ticks_msec() - cool_began, int(slot.control.faction_registry.revision) - revision_before, str(heats_before), str(heats_after), cool_ran.get("actions", []).size()])
		if days <= 0: return _end("FOODLOG_END cool bench", 0)
	# `--commit-bench`: twelve registry commits of an unchanged registry with a new revision (each is a save).
	if "--commit-bench" in OS.get_cmdline_user_args():
		var bench_times: Array[int] = []
		HangTrace.frame += 1 # the commits are a frame of their own for --hang-trace-slow
		await process_frame
		for bench_round: int in range(int(_arg("commit-bench-count", "12"))):
			var bench_candidate: Dictionary = slot.control.faction_registry.duplicate(true)
			bench_candidate.revision = int(bench_candidate.revision) + 1
			var commit_began := Time.get_ticks_msec()
			var bench_saved: Dictionary = controller._commit_diplomacy({"ok": true, "registry": bench_candidate}, "")
			bench_times.append(Time.get_ticks_msec() - commit_began)
			if not bench_saved.get("ok", false): print("FOODLOG commit bench refused: %s" % str(bench_saved.get("code", "")))
		print("FOODLOG commit bench: %s ms" % str(bench_times))
		HangTrace.frame += 1 # the commits' frame ends here, so --hang-trace-slow prints its profile (HANGSLOW)
		for _settle: int in range(3): await process_frame
		if days <= 0: return _end("FOODLOG_END commit bench", 0)
	# `--token-bench`: the journey replay guards of the slot, three times each, for a token no commit holds.
	if "--token-bench" in OS.get_cmdline_user_args():
		var token_times: Array[int] = []
		for token_round: int in range(3):
			var token_began := Time.get_ticks_msec()
			var token_found: bool = slot._was_committed("no_such_token_%d" % token_round) or slot._was_cancelled("no_such_token_%d" % token_round)
			token_times.append(Time.get_ticks_msec() - token_began)
			if token_found: print("FOODLOG token bench: an unknown token was found")
		# A token an old commit holds is found, and found again from what was kept.
		var known_tokens: Array[String] = []
		for commit_name: String in DirAccess.get_files_at(slot.folder.path_join("commits")):
			var commit_read: Dictionary = slot._read_document(slot.folder.path_join("commits").path_join(commit_name), slot.COMMIT_DOCUMENT_BYTES)
			var commit_token := str(commit_read.get("payload", {}).get("transfer_token", "")) if commit_read.get("ok", false) else ""
			if not commit_token.is_empty() and not commit_token.begins_with("cancelled:") and known_tokens.size() < 5: known_tokens.append(commit_token)
		var found_all := true
		for known_token: String in known_tokens: found_all = found_all and slot._was_committed(known_token)
		print("FOODLOG token bench: %d old transfer tokens found again: %s" % [known_tokens.size(), str(found_all)])
		print("FOODLOG token bench: %d commit files; %s ms" % [DirAccess.get_files_at(slot.folder.path_join("commits")).size(), str(token_times)])
		if days <= 0: return _end("FOODLOG_END token bench", 0)
	# `--journal-bench` (2026-12-03): what the fire clock journal holds and what writing a commit costs, part by part.
	if "--journal-bench" in OS.get_cmdline_user_args():
		var clock: Dictionary = slot.control.fire_clock
		var rows: Array = clock.get("journal", [])
		var now_game := float(slot.control.logical_game_seconds)
		var by_age := {"<6h": 0, "6h-1d": 0, "1d-2d": 0, ">2d": 0}
		var bytes_by_age := {"<6h": 0, "6h-1d": 0, "1d-2d": 0, ">2d": 0}
		for row: Variant in rows:
			if not row is Dictionary: continue
			var age := now_game - float(row.get("game_end", now_game))
			var bucket := "<6h" if age < 21600.0 else ("6h-1d" if age < 86400.0 else ("1d-2d" if age < 172800.0 else ">2d"))
			by_age[bucket] = int(by_age[bucket]) + 1
			bytes_by_age[bucket] = int(bytes_by_age[bucket]) + var_to_bytes(row).size()
		var marks: Array = []
		for key: Variant in clock.get("index", {}):
			var mark: Variant = clock.index[key]
			if mark is Dictionary: marks.append([int(mark.get("sequence", -1)), str(key)])
		marks.sort()
		var first_sequence := int(rows[0].get("first_sequence", -1)) if not rows.is_empty() and rows[0] is Dictionary else -1
		print("FOODLOG journal bench: %d rows, journal %d bytes, control %d bytes; rows by age %s; bytes by age %s; first row sequence %d; oldest Site marks %s" % [rows.size(), var_to_bytes(rows).size(), var_to_bytes(slot.control).size(), str(by_age), str(bytes_by_age), first_sequence, str(marks.slice(0, 6))])
		for bench_round: int in range(3):
			var t0 := Time.get_ticks_usec()
			var raw := var_to_bytes(slot.control)
			var t1 := Time.get_ticks_usec()
			var encoded := Marshalls.raw_to_base64(raw)
			var t2 := Time.get_ticks_usec()
			var body := JSON.stringify({"control": {"encoding": "godot_var_v1", "value": encoded}}, "", true, true)
			var t3 := Time.get_ticks_usec()
			var digest := body.sha256_text()
			var t4 := Time.get_ticks_usec()
			var envelope := JSON.stringify({"payload": body, "checksum": digest}, "	")
			var t5 := Time.get_ticks_usec()
			var bench_path := "user://journal_bench_%d.json" % bench_round
			var bench_file := FileAccess.open(bench_path, FileAccess.WRITE)
			bench_file.store_string(envelope)
			bench_file.flush()
			bench_file.close()
			var t6 := Time.get_ticks_usec()
			var read_back := FileAccess.get_file_as_string(bench_path)
			var t7 := Time.get_ticks_usec()
			var parsed: Variant = JSON.parse_string(read_back)
			var t8 := Time.get_ticks_usec()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(bench_path))
			print("FOODLOG journal bench %d: var_to_bytes %.1f ms, base64 %.1f ms, stringify %.1f ms, sha256 %.1f ms, envelope %.1f ms, write %.1f ms, read back %.1f ms, parse %.1f ms (%d bytes, parsed %s)" % [bench_round,
				(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t4 - t3) / 1000.0, (t5 - t4) / 1000.0, (t6 - t5) / 1000.0, (t7 - t6) / 1000.0, (t8 - t7) / 1000.0, envelope.length(), str(parsed != null)])
		# The parts of a publish before its scan: reading the latest commit back, the clock checks, the compaction.
		for bench_round: int in range(3):
			var p0 := Time.get_ticks_usec()
			var recovered: Dictionary = slot._recover_control()
			var p1 := Time.get_ticks_usec()
			var checked: Dictionary = slot.validate_fire_clock(slot.control.fire_clock, slot.control.logical_game_seconds)
			var p2 := Time.get_ticks_usec()
			var copy: Dictionary = slot.control.fire_clock.duplicate(true)
			var p3 := Time.get_ticks_usec()
			var compacted: int = slot.compact_fire_journal(copy, float(slot.control.logical_game_seconds) - slot.FIRE_JOURNAL_EXACT_SECONDS)
			var p4 := Time.get_ticks_usec()
			var factions: Variant = RegionFactionQuery.validate(slot.control.faction_registry, float(slot.control.logical_game_seconds))
			var p5 := Time.get_ticks_usec()
			var whole_copy: Dictionary = slot.control.duplicate(true)
			var p6 := Time.get_ticks_usec()
			print("FOODLOG journal bench publish parts %d: recover %.1f ms (%s), validate_fire_clock %.1f ms (%s), duplicate clock %.1f ms, compact %.1f ms (%d rows), factions validate %.1f ms, duplicate control %.1f ms" % [bench_round,
				(p1 - p0) / 1000.0, str(recovered.get("ok")), (p2 - p1) / 1000.0, str(checked.get("ok")), (p3 - p2) / 1000.0, (p4 - p3) / 1000.0, compacted, (p5 - p4) / 1000.0, (p6 - p5) / 1000.0])
		# One real commit with the stage marks of the save path (--perf-trace).
		for bench_round: int in range(2):
			var bench_candidate: Dictionary = slot.control.faction_registry.duplicate(true)
			bench_candidate.revision = int(bench_candidate.revision) + 1
			PerfTraceProbe.mark("journal_bench_commit_begin")
			var commit_began := Time.get_ticks_msec()
			var bench_saved: Dictionary = controller._commit_diplomacy({"ok": true, "registry": bench_candidate}, "")
			PerfTraceProbe.mark("journal_bench_commit_end")
			print("FOODLOG journal bench commit %d: %d ms %s; stages %s" % [bench_round, Time.get_ticks_msec() - commit_began, str(bench_saved.get("code", "ok")), JSON.stringify(PerfTraceProbe.flush("journal_bench").get("steps", {}))])
		if days <= 0: return _end("FOODLOG_END journal bench", 0)
	# `--snapshot-bench`: what a checkpoint capture of this Site costs (the reference index alone, then the whole capture).
	if "--snapshot-bench" in OS.get_cmdline_user_args():
		HangTrace.frame += 1 # the captures are a frame of their own for --hang-trace-slow
		await process_frame
		for bench: int in range(int(_arg("snapshot-bench-count", "3"))):
			var bench_began := Time.get_ticks_usec()
			var bench_refs: Dictionary = lab._region_owner_references()
			var bench_indexed := Time.get_ticks_usec()
			var bench_captured: Dictionary = controller.capture_region_checkpoint("region_checkpoint", true)
			print("FOODLOG snapshot bench %d: %d references in %.1f ms; capture %s in %.1f ms" % [bench, bench_refs.size(), (bench_indexed - bench_began) / 1000.0, str(bench_captured.get("code", "ok")) if not bench_captured.get("ok", false) else "ok", (Time.get_ticks_usec() - bench_indexed) / 1000.0])
		HangTrace.frame += 1
		for _settle: int in range(3): await process_frame
		var bench_counts: Array = []
		for bench_key: Variant in lab.terrain.site: bench_counts.append([_containers(lab.terrain.site[bench_key], 0), str(bench_key)])
		bench_counts.sort_custom(func(left: Array, right: Array) -> bool: return int(left[0]) > int(right[0]))
		print("FOODLOG snapshot bench containers: site %d; %s" % [_containers(lab.terrain.site, 0), str(bench_counts.slice(0, 14))])
		if days <= 0: return _end("FOODLOG_END snapshot bench", 0)
	var slow_ms := int(_arg("slow-ms", "1000")) # `--slow-ms=N`: with --beat, print every frame longer than N ms
	for frame: int in range(4000000):
		await process_frame
		if _finished: return
		HangTrace.frame += 1
		var frame_began := Time.get_ticks_msec()
		lab._process(1.0 / 30.0)
		if beat and Time.get_ticks_msec() - frame_began > slow_ms:
			var states: Array[String] = [_point_state("active", lab)]
			for bound_id: Variant in slot._region_original_labs: states.append(_point_state(str(bound_id).get_slice(":", 1) + ":" + str(bound_id).get_slice(":", 2), slot._region_original_labs[bound_id]))
			var parties: Array[String] = [] # the Region parties not yet entered: a dispatch or arrival in this frame shows here
			for token: Variant in slot.region_registry().parties:
				var phase := str(slot.region_registry().parties[token].get("phase", ""))
				if phase != "entered": parties.append("%s %s" % [str(token).right(6), phase])
			states.append("parties [%s]" % ", ".join(parties))
			print("FOODLOG slow frame %d: %d ms at %.3f game seconds; %s; message %s" % [frame, Time.get_ticks_msec() - frame_began, float(slot.control.logical_game_seconds), " | ".join(states), str(controller.message.text) if controller.message != null else ""])
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			return _end("FOODLOG_FAIL a step fault on day %d: %s (hex %s)" % [last_day - first_day, str(controller._original_step_fault.get("code", "")), str(controller._original_step_fault.get("message", "")).to_utf8_buffer().hex_encode()], 1)
		var clock := float(slot.control.logical_game_seconds)
		if clock > last_clock:
			last_clock = clock
			still = 0
		else:
			still += 1
			if beat and still % 100 == 0: print("FOODLOG still %d frames at %.3f game seconds (day %d), %d ms; message %s" % [still, clock, last_day - first_day, Time.get_ticks_msec(), str(controller.message.text).to_utf8_buffer().hex_encode() if controller.message != null else ""])
			if beat and still % 100 == 0 and not str(lab._cold_replay_id).is_empty():
				print("FOODLOG catching up %s to %.3f; slot generation %d; its mode %s" % [str(lab._cold_replay_id), float(lab._cold_replay_target), int(slot._marker.get("generation", -1)), JSON.stringify(slot.region_registry().modes.get(str(lab._cold_replay_id), {})).left(900)])
			if still == 300 and paused:
				var death: Dictionary = controller.family_continuity.death_tick()
				if death.get("ok", false) and str(death.get("status", "")) == "DEAD":
					_log(lab, last_day - first_day)
					return _end("FOODLOG_END %s died on day %d (Site minute %s): %s" % [role, last_day - first_day, str(lab.terrain.site.get("minute")), str(_feeding(lab.terrain.site, int(death.person_id)))], 0)
			if still >= 3000: return _end("FOODLOG_FAIL the world stands still on day %d (message %s)" % [last_day - first_day, str(controller.message.text).to_utf8_buffer().hex_encode() if controller.message != null else ""], 1)
		# `--work-dump`: at 10:00 and 15:00 of every day, what the settlement's workers are doing and why not.
		if work_dump:
			var minute_of_day := int(lab.terrain.site.get("minute", 0)) % 1440
			# 03:00, 07:00, 10:00, 13:00, 15:00, 19:00, 23:00
			var hours := [180, 420, 600, 780, 900, 1140, 1380]
			var passed := 0
			for mark: int in hours:
				if minute_of_day >= mark: passed += 1
			var slot_now := (last_day - first_day) * 10 + passed
			if passed > 0 and slot_now > dumped:
				dumped = slot_now
				_work_dump(lab, last_day - first_day, minute_of_day)
		var day := int(clock / Bandit.DAY)
		if day == last_day: continue
		last_day = day
		_log(lab, day - first_day)
		if day - first_day >= days: break
	_end("FOODLOG_END %s lived %d days" % [role, last_day - first_day], 0)
