extends RefCounted
## 土匪 B4d-3b (bandit spec §5.1, §5.2): after a raid. When a battle closes on the live crowd Site and a band still has
## people standing while the settlement owner here has none, the band takes what it can carry from the Site's stock
## (CARRY per standing bandit, food first, then the rest by name) into its lair hoard; the settlement's owner does not
## change (bandits never occupy). Every day after, a band whose teams stand on a Site other than its lair sends one of its
## multi-person teams home toward the lair on its captain's word (captain:band) until none is left; never during a fight.
## 帶走倒地的同伴 (2026-12-08): a team going home takes its unconscious along (_lift_fallen), when somebody of it is on
## his feet. 留下被俘的人 (2026-12-08): it leaves its captured behind (_leave_held); set free, such a man goes home by
## himself (away_teams).
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const Settlement = preload("res://scripts/terrain_lab/site_settlement.gd")
const Attacked = preload("res://scripts/terrain_lab/site_bandit_attacked.gd")
const Runtime = preload("res://scripts/terrain_lab/site_runtime.gd")

const CARRY := 20
const FOOD_FIRST := ["grain", "fish", "meat", "wild_food"]
## Nekki 2026-11-27 「土匪搬種子依建議」: a band leaves the seed and the farm tools, so a raided village can still farm
## (the shipped demo A lost its whole farming camp to the first raid).
const LEFT_BEHIND := ["seeds", "tools"]

## Whether `inventory` holds anything a band would carry off (LEFT_BEHIND is not). Pure.
static func worth_taking(inventory: Dictionary) -> bool:
	for item: Variant in inventory:
		if not LEFT_BEHIND.has(str(item)) and int(inventory[item]) > 0: return true
	return false

static func _bands(registry: Dictionary) -> Array[int]:
	var bands: Array[int] = []
	for key: Variant in registry.get("entries", {}):
		var entry: Dictionary = registry.entries[key]
		if entry.get("status") == "active" and RegionFactionQuery.is_bandit(registry, int(entry.faction_id)): bands.append(int(entry.faction_id))
	bands.sort()
	return bands

## What `band` takes from `inventory` with `standing` people: {item: n}. Pure.
static func plunder(inventory: Dictionary, standing: int) -> Dictionary:
	var room := maxi(0, standing) * CARRY
	var taken := {}
	var order: Array = FOOD_FIRST.duplicate()
	var rest: Array = inventory.keys().filter(func(item: Variant) -> bool: return not FOOD_FIRST.has(str(item)) and not LEFT_BEHIND.has(str(item)))
	rest.sort()
	order.append_array(rest)
	for item: Variant in order:
		if room <= 0: break
		var have := int(inventory.get(item, 0))
		if have <= 0: continue
		var n := mini(have, room)
		taken[str(item)] = n
		room -= n
	return taken

## Called when a battle closes on the live crowd Site with `standing` {faction: able people}. Returns
## {ok, band, taken} or {} when no band won a raid here.
## `saver` = the active Site's controller: a Site nobody watches may not save the registry itself (its stock and the hoard
## are saved in the one publication, which collects the bound cold Sites).
static func after_battle(controller: Variant, standing: Dictionary, saver: Variant = null) -> Dictionary:
	var verdict := judge(controller, standing)
	return apply(controller, verdict, saver) if not verdict.is_empty() else {}

## The warehouses of the settlement `owner` on this Site (their keys, ordered): spec §5.1, a band that wins takes the
## warehouse stock. Every complete warehouse of that faction, private family estates included: a band takes no notice of
## whose goods they are. Their item records (gear) stay; only bulk resources are carried off, as from the camp stock.
static func warehouses(site: Dictionary, owner: int) -> Array[String]:
	var keys: Array[String] = []
	for key: Variant in site.get("stockpiles", {}):
		var feature: Variant = site.get("features", {}).get(key, {})
		if not feature is Dictionary or str(feature.get("kind", "")) != "warehouse": continue
		if str(feature.get("stage", "")) != "complete" or int(feature.get("owner_faction", -1)) != owner: continue
		keys.append(str(key))
	keys.sort()
	return keys

## Every resource the settlement has here, camp stock and warehouses together.
static func stock_of(site: Dictionary, owner: int) -> Dictionary:
	var total := {}
	for item: Variant in site.get("inventory", {}): total[str(item)] = int(total.get(str(item), 0)) + int(site.inventory[item])
	for key: String in warehouses(site, owner):
		for item: Variant in site.stockpiles[key].cargo: total[str(item)] = int(total.get(str(item), 0)) + int(site.stockpiles[key].cargo[item])
	return total

## Which band won a raid here and what it takes: {band, taken} or {}. Reads the settlement; changes nothing.
static func judge(controller: Variant, standing: Dictionary) -> Dictionary:
	var lab: Variant = controller.lab
	var slot: Variant = controller.region_slot
	if slot == null or lab.crowd_site == null or not lab.crowd_site.active: return {}
	var settlement: Dictionary = Settlement.record(lab.terrain)
	if settlement.is_empty() or not settlement.has("owner_faction"): return {}
	var owner := int(settlement.owner_faction)
	if int(standing.get(owner, 0)) > 0: return {}
	var registry: Dictionary = slot.control.get("faction_registry", {})
	if registry.get("version") != RegionFactionQuery.VERSION: return {}
	for band: int in _bands(registry):
		if band == owner or int(standing.get(band, 0)) <= 0: continue
		return {"band": band, "owner": owner, "taken": plunder(stock_of(lab.terrain.site, owner), int(standing[band]))}
	return {}

## Moves `verdict.taken` from the Site's stock into the band's hoard, saved in one commit. Returns {ok, band, taken}.
static func apply(controller: Variant, verdict: Dictionary, saver: Variant = null) -> Dictionary:
	var lab: Variant = controller.lab
	var slot: Variant = controller.region_slot
	var band := int(verdict.band)
	var taken: Dictionary = verdict.taken
	var site: Dictionary = lab.terrain.site
	# 躲起來就被搬 (Nekki 2026-12-02, A): a settlement the band won is noted as raided even when there was nothing to
	# carry off, so the band does not come back for RAID_AGAIN_DAYS (before, an empty win left no note and the band
	# could muster against the same village the next day).
	if taken.is_empty():
		var noted := Bandit._with_table(slot.control.faction_registry, band, func(table: Dictionary) -> void:
			Bandit.note_raided(table, str(site.get("id", "")), Attacked.today_of(controller), {}, ""), float(slot.control.logical_game_seconds))
		if not noted.ok: return noted
		var noted_saved: Dictionary = (saver if saver != null else controller)._commit_diplomacy(noted, "")
		if not noted_saved.ok: return noted_saved
		return {"ok": true, "band": band, "taken": {}}
	var owner := int(verdict.get("owner", -1))
	var available := stock_of(site, owner)
	for item: String in taken:
		if int(available.get(item, 0)) < int(taken[item]): return Runtime.fail("STALE_PLUNDER", "倉庫存貨已變")
	var registry: Dictionary = slot.control.faction_registry
	var stored := Bandit._with_table(registry, band, func(table: Dictionary) -> void:
		var hoard: Dictionary = table.get("hoard", {})
		for item: String in taken: hoard[item] = mini(100000000, int(hoard.get(item, 0)) + int(taken[item]))
		table["hoard"] = hoard
		Bandit.note_raided(table, str(site.get("id", "")), Attacked.today_of(controller), {}, ""), float(slot.control.logical_game_seconds))
	if not stored.ok: return stored
	# The camp stock first, then the warehouses in order. Kept to undo when the save is refused: nothing then left the Site.
	var keys := warehouses(site, owner)
	var before := {"inventory": site.get("inventory", {}).duplicate(), "cargo": {}, "version": {}}
	for key: String in keys:
		before.cargo[key] = site.stockpiles[key].cargo.duplicate()
		before.version[key] = int(site.stockpiles[key].holder.version)
	if not site.get("inventory") is Dictionary: site["inventory"] = {}
	for item: String in taken:
		var left := int(taken[item])
		for source: String in ["inventory"] + keys:
			if left <= 0: break
			var holder: Dictionary = site.inventory if source == "inventory" else site.stockpiles[source].cargo
			var n := mini(left, int(holder.get(item, 0)))
			if n <= 0: continue
			holder[item] = int(holder[item]) - n
			if int(holder[item]) <= 0: holder.erase(item)
			left -= n
			if source != "inventory": site.stockpiles[source].holder.version = int(site.stockpiles[source].holder.version) + 1
	lab.terrain.environment_revision += 1
	var saved: Dictionary = (saver if saver != null else controller)._commit_diplomacy(stored, "")
	if not saved.ok:
		site["inventory"] = before.inventory
		for key: String in keys:
			site.stockpiles[key]["cargo"] = before.cargo[key]
			site.stockpiles[key].holder["version"] = before.version[key]
		return saved
	if lab.terrain.site.get("notices") is Array: lab.terrain.site.notices.append("土匪劫走倉庫存貨")
	return {"ok": true, "band": band, "taken": taken}

## 打過就記 (2026-12-08, inside Nekki 2026-12-02 A 「不管有沒有搶到，30 天內不再來同一個村」): a live raid that ended with
## nothing taken (the band broke off beaten, the fight died down with defenders still standing, or its days ran out) is
## noted as raided on the raid's own day too. Before, only a won raid left a note (apply): a band that took nothing neither
## rested nor kept away, and came back to the same village every night (found 2026-12-08 in a 20-day run as a village
## head: three nights running, the same three villagers knocked out each night). `raid` is the slot's row of the raid;
## it is marked `noted` once the note is saved (or the band is gone), a refused save is tried again at the next look.
static func note_fought(controller: Variant, band: int, raid: Dictionary, saver: Variant = null) -> Dictionary:
	var slot: Variant = controller.region_slot
	var registry: Dictionary = slot.control.get("faction_registry", {})
	if registry.get("version") != RegionFactionQuery.VERSION or not RegionFactionQuery.is_bandit(registry, band) or registry.entries[str(band)].get("status") != "active":
		raid["noted"] = true
		return Runtime.fail("NO_BAND", "山寨已不存在")
	var site_id := str(controller.lab.terrain.site.get("id", ""))
	var day := int(raid.get("day", Attacked.today_of(controller)))
	var row: Variant = RegionFactionQuery.bandit_of(registry, band).get("raided", {}).get(site_id)
	if not (row is Dictionary and int(row.day) >= day):
		var noted := Bandit._with_table(registry, band, func(table: Dictionary) -> void: Bandit.note_raided(table, site_id, day, {}, ""), float(slot.control.logical_game_seconds))
		if not noted.ok: return noted
		var saved: Dictionary = (saver if saver != null else controller)._commit_diplomacy(noted, "")
		if not saved.ok: return saved
	raid["noted"] = true
	return {"ok": true, "noted": true}

## The band's multi-person teams standing on this Site when its lair is elsewhere (team ids, sorted). A team with
## nobody of it alive and free is none (2026-12-13): a raid that killed the whole team left it on the Site as a team of
## the dead, its go_home was refused NO_COMMANDER every quarter of an hour for good, the raid field kept ordering it
## back to where it came in, and the raided Site never rested (a village head's world went from 40 to 130 s a day).
## A team whose living are all held is none either until one of them is set free; the knocked out still count.
static func away_teams(controller: Variant, band: int) -> Array:
	var lab: Variant = controller.lab
	var registry: Dictionary = controller.region_slot.control.faction_registry
	var lair: Variant = RegionFactionQuery.bandit_of(registry, band).get("lair")
	if not lair is Dictionary or str(lair.site_id) == str(lab.terrain.site.id): return []
	var result: Array = []
	for team: Dictionary in lab.crowd_site.teams:
		if bool(team.get("departed", false)) or bool(team.get("solo", false)) or int(team.get("faction", -1)) != band: continue
		var size: int = team.get("person_ids", []).size()
		if size >= 2 and _any_free_alive(lab, team) or size == 1 and _left_behind_free(lab, team): result.append(int(team.team_id))
	result.sort()
	return result

## Somebody of `team` lives and is not held (he may lie knocked out: he comes to, or is carried).
static func _any_free_alive(lab: Variant, team: Dictionary) -> bool:
	var crowd: Variant = lab.crowd_site
	for person: Variant in team.get("person_ids", []):
		var index := int(crowd._index_by_id.get(int(person), -1))
		if index < 0: continue
		var state: Dictionary = crowd.soldier_state(index)
		if float(state.get("hp", 0.0)) > 0.0 and float(state.get("captive", 0.0)) <= 0.0: return true
	return false

## 留下被俘的人: a raider left behind as a captive stands in a one-person team of his own that remembers the team he
## left (CrowdSite roster `left_from_team_id`). Free and on his feet again he is sent home like a team; held, down or
## dead he is not (a try costs a whole capture of the Site), and the controlled person never.
static func _left_behind_free(lab: Variant, team: Dictionary) -> bool:
	var crowd: Variant = lab.crowd_site
	if not crowd.native_roster(int(team.team_id)).has("left_from_team_id") or int(team.person_ids[0]) == int(lab.controlled_person_id()): return false
	var index := int(crowd._index_by_id.get(int(team.person_ids[0]), -1))
	if index < 0: return false
	var state: Dictionary = crowd.soldier_state(index)
	return float(state.get("hp", 0.0)) > 0.0 and float(state.get("captive", 0.0)) <= 0.0 and float(state.get("ko", 0.0)) <= 0.0 and float(state.get("getup", 0.0)) <= 0.0

## 帶走倒地的同伴 (2026-12-08). Travel takes only people who can act, so one knocked out raider kept his whole team in
## the village. A raider who came to beside the village's guards struck at them (a team whose captain is down defends
## itself, D50), fell, was bandaged by his team-mates and came to there again: the band never left, and with able
## raiders standing by nobody of the village could tend its own fallen (a replay of 2026-12-08: the head of a village
## bled to death eleven hours after the raid was over). A team going home takes its unconscious along: the knocked out
## and the ones getting up of `team_id` are made able for the departure try, when everybody else of the team is ready
## to leave (an able member in an exchange or at an unfinished action: nothing is touched, and the try is refused as
## before), and at least one of them is on his feet: a team with nobody standing carries nobody and lies where it fell
## (found the same day by reading: a party knocked out to the last man was lifted whole and gone a quarter of an hour
## after the fight). A lifted captain commands his team in this same call (the native seats
## him only at its next settle of command, and the departure was refused NO_COMMANDER).
## 留下被俘的人 (2026-12-08): a member held captive here is no member who can leave, and one captured raider kept his
## team on the Site for good (the villagers keep to their houses while raiders stand there). The team leaves him
## behind (_leave_held), once the others are ready as above; that is not taken back when the try is refused.
## Returns {people: {native index: {ko, getup}}, formation, command: the formation's fields as they were, left: the
## captured left behind} for _lay_down.
static func _lift_fallen(lab: Variant, team_id: int) -> Dictionary:
	var crowd: Variant = lab.crowd_site
	var lifted := {"people": {}, "formation": -1, "command": {}, "left": 0}
	var fallen := {}
	var held: Array[int] = []
	var standing := 0
	for team: Dictionary in crowd.teams:
		if int(team.team_id) != team_id or bool(team.get("departed", false)): continue
		lifted.formation = int(team.get("formation", -1))
		for person: Variant in team.get("person_ids", []):
			var index := int(crowd._index_by_id.get(int(person), -1))
			if index < 0: return lifted
			var state: Dictionary = crowd.soldier_state(index)
			if float(state.get("hp", 0.0)) <= 0.0: continue # the dead are settled by the departure itself
			if float(state.get("captive", 0.0)) > 0.0:
				held.append(int(person))
				continue
			if float(state.get("ko", 0.0)) > 0.0 or float(state.get("getup", 0.0)) > 0.0:
				fallen[index] = {"ko": float(state.get("ko", 0.0)), "getup": float(state.get("getup", 0.0))}
				continue
			var owner: Variant = crowd.person_owner(int(person))
			if owner == null or not (crowd._convoy_driver_ready(owner, int(person), team_id) or crowd._split_exit_ready(owner, index)): return lifted
			standing += 1
	if standing < 1 or int(lifted.formation) < 0: return lifted # nobody on his feet: nobody is carried, nobody is left
	for index: int in fallen:
		if crowd.set_soldier_fields(index, {"ko": 0.0, "getup": 0.0}): lifted.people[index] = fallen[index]
	lifted["left"] = _leave_held(lab, team_id, int(lifted.formation), held)
	if lifted.people.is_empty(): return lifted
	var command: Dictionary = crowd.formation_state(int(lifted.formation))
	var formal := int(command.get("formal_person", -1))
	if int(command.get("current_person", -1)) <= 0 and formal > 0 and lifted.people.has(int(crowd._index_by_id.get(formal, -1))):
		var before := {"current_person": int(command.get("current_person", -1)), "commander_present": int(command.get("commander_present", 0))}
		if crowd.set_formation_fields(int(lifted.formation), {"current_person": formal, "commander_present": 1}): lifted.command = before
	return lifted

## The captured members `held` of `team_id` leave it, each for a one-person team of his own in the band (he remembers
## the team he left). When the captain himself is held, the team seats a field captain first: a formal captain never
## leaves his team. Stops at the first one who cannot be left (under escort, a job of his captor unfinished). Returns
## how many were left behind.
static func _leave_held(lab: Variant, team_id: int, formation: int, held: Array) -> int:
	var crowd: Variant = lab.crowd_site
	var left := 0
	for person: int in held:
		var owner: Variant = crowd.person_owner(person)
		if owner == null: break
		if int(crowd.formation_state(formation).get("formal_person", -1)) == person and int(lab.site_controller.departure_captain(team_id, true)) <= 0: break
		if not crowd.detach_to_new_team(person, int(owner.faction_id), true, true).get("ok", false): break
		left += 1
	return left

## A refused try: the lifted lie as they lay, and their team is commanded as it was.
static func _lay_down(lab: Variant, lifted: Dictionary) -> void:
	for index: int in lifted.get("people", {}): lab.crowd_site.set_soldier_fields(index, lifted.people[index])
	if not lifted.get("command", {}).is_empty(): lab.crowd_site.set_formation_fields(int(lifted.formation), lifted.command)

## Sends one away team of `band` home. Returns {ok, team, token, carried, left} or a refusal (NO_TEAM, IN_BATTLE, NO_LAIR, ...).
static func go_home(controller: Variant, band: int) -> Dictionary:
	var lab: Variant = controller.lab
	var slot: Variant = controller.region_slot
	if lab.crowd_site == null or not lab.crowd_site.active: return Runtime.fail("UNSUPPORTED", "群眾未啟用")
	if float(lab.terrain.site.get("combat_left", 0.0)) > 0.0: return Runtime.fail("IN_BATTLE", "戰鬥中不撤")
	if Attacked.raid_open(controller, band): return Runtime.fail("RAID_OPEN", "遠征還沒打")
	var teams := away_teams(controller, band)
	if teams.is_empty(): return Runtime.fail("NO_TEAM", "沒有在外的隊伍")
	var lair: Dictionary = RegionFactionQuery.bandit_of(slot.control.faction_registry, band).lair
	var parts := str(lair.site_id).split(":")
	if parts.size() < 3 or not parts[parts.size() - 2].is_valid_int() or not parts[parts.size() - 1].is_valid_int(): return Runtime.fail("NO_LAIR", "山寨位置無效")
	var goal := Vector2i(int(parts[parts.size() - 2]), int(parts[parts.size() - 1]))
	var here: Dictionary = slot._coordinate(lab.terrain)
	if not here.ok: return here
	var refusals: Array = []
	for team_id: int in teams:
		var lifted: Dictionary = _lift_fallen(lab, team_id)
		var captain := int(controller.departure_captain(team_id)) # a team whose captain fell in the raid seats another
		var person: Dictionary = lab.crowd_site.combat_target(captain) if captain > 0 else {}
		if person.is_empty():
			_lay_down(lab, lifted)
			refusals.append([team_id, "NO_COMMANDER"])
			continue
		# Travel takes only a team standing at its post (RegionTravel refuses any other order BUSY). A raid's attack order
		# outlives the raid when nobody is left to fight in the open (the villagers keep to their houses), and nothing took
		# it back: the team was refused every day and never left (found 2026-12-02: a band's nine stood in a raided
		# village from day 12 to day 30, nobody there went back to the fields and the village's grain ran out). The team
		# is told to hold first, as an expedition going home is (SiteBanditSuppression.go_home), and leaves at once.
		var order := 0
		for team: Dictionary in lab.crowd_site.teams:
			if int(team.team_id) == team_id: order = int(lab.crowd_site.formation_state(int(team.formation)).get("order", 0))
		if order != 0:
			var held: Dictionary = lab.crowd_site.issue_order(team_id, TerrainArmy.CombatOrder.HOLD, Vector2i(-1, -1), -1, "bandit_home")
			if not held.get("ok", false):
				_lay_down(lab, lifted)
				refusals.append([team_id, "HOLD_REFUSED", str(held.get("code", "")), str(held.get("message", ""))])
				continue
		var component: int = RegionTravelSite.start_component(slot, here.site, person.cell, lab.terrain)
		var token := "band_home_%s" % Crypto.new().generate_random_bytes(12).hex_encode()
		var prepared: Dictionary = slot.prepare_npc_region_dispatch(lab, "captain:band", team_id, goal, component, [], token)
		if not prepared.ok:
			_lay_down(lab, lifted)
			refusals.append([team_id, str(prepared.get("code", "")), str(prepared.get("message", "")), prepared.get("preflight", {})])
			continue
		var committed: Dictionary = slot.commit_npc_region_dispatch(prepared)
		if not committed.ok:
			_lay_down(lab, lifted)
			return committed
		return {"ok": true, "team": team_id, "token": token, "carried": lifted.people.size(), "left": int(lifted.left)}
	return Runtime.fail("NO_DEPARTURE", "隊伍尚不能出發").merged({"refusals": refusals}, true)
