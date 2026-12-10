extends RefCounted
## 土匪遠征的現場 (2026-11-24; bandit spec §5.1, reports/offscreen-battle-log-plan.md O2). A far raid (site_bandit_far_raid)
## sends a band's team to a settlement on another Site and nothing more: it arrived with no order, and the first daily pass
## of that Site's owner sent every band team standing off its lair home. It never fought anybody. Here, once a game minute
## of rest, on a Site where the band's raid is open (SiteBanditAttacked.note_raid, not done):
## - its teams that stand here are ordered to attack the nearest defender (the owner faction's people who can fight,
##   civilians included), again every ORDER_AGAIN seconds while nobody fights; a team whose target fell, was taken or
##   went indoors, or that holds (its commander was lost in the fight), is ordered at the next defender at the next
##   look, fighting or not (倒了就換人, 2026-12-10);
## - once half of the defenders who stood there at first are down, the band carries off the stock at once
##   (SiteBanditAftermath) and breaks off (spec §11 劫完就撤，不追擊); with more than half of its own down it breaks off
##   with nothing (10A.3: a commander withdraws). Half of either side is left to pick up its knocked out: by the rule of
##   2026-09-29 the knocked out bleed to death in four hours unless somebody of theirs rescues them, and a raid fought to
##   the last killed the whole village, or the whole band (measured 2026-11-25).
## A fight that dies down with both sides on their feet does not end the raid (SiteBanditAttacked.battle_closed,
## 2026-12-09): the next look orders the band at the next defender in the open.
## A band whose raid is done walks back to where it came in and leaves for the lair as soon as the Site lets it, its
## unconscious taken along and its captured left behind (SiteBanditAftermath.go_home; tried again every HOME_AGAIN
## seconds; a captured raider set free later goes home by himself the same way). A raid older than RAID_DAYS
## is done as well.
## Every raid that ends, whatever it took, is noted in the band's table (SiteBanditAftermath.note_fought): the band rests
## and stays away from that settlement for RAID_AGAIN_DAYS.
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const Attacked = preload("res://scripts/terrain_lab/site_bandit_attacked.gd")
const Aftermath = preload("res://scripts/terrain_lab/site_bandit_aftermath.gd")
const Settlement = preload("res://scripts/terrain_lab/site_settlement.gd")

const ORDER_AGAIN := 600.0
const HOME_AGAIN := 900.0

static func _able(lab: Variant, person: int) -> bool:
	if not lab.crowd_site._index_by_id.has(person): return false
	var state: Dictionary = lab.crowd_site.soldier_state(int(lab.crowd_site._index_by_id[person]))
	return float(state.get("hp", 0.0)) > 0.0 and float(state.get("ko", 0.0)) <= 0.0 and float(state.get("captive", 0.0)) <= 0.0

## Orders and, with no defender left, the plunder of every open raid here. `saver` = the active Site's controller. Returns
## [{band, orders, plundered}].
static func watch(controller: Variant, saver: Variant) -> Array:
	var result: Array = []
	var slot: Variant = controller.region_slot
	if slot == null or controller.lab == null or controller.lab.crowd_site == null or not controller.lab.crowd_site.active: return result
	var now := float(slot.control.logical_game_seconds)
	if now - float(controller.get_meta(&"bandit_raid_at", -INF)) < Attacked.WATCH_SECONDS: return result
	controller.set_meta(&"bandit_raid_at", now)
	var registry: Dictionary = slot.control.get("faction_registry", {})
	if registry.get("version") != RegionFactionQuery.VERSION: return result
	var lab: Variant = controller.lab
	var settlement: Dictionary = Settlement.record(lab.terrain)
	if settlement.is_empty() or not settlement.has("owner_faction"): return result
	var owner := int(settlement.owner_faction)
	var open_rows: Dictionary = Bandit.open_raids(slot) # filled in from the bands' tables after a load
	for band: Variant in open_rows.keys(): # the keys as they are now: a save inside the loop reads the rows again
		if int(band) == owner: continue
		var raid: Dictionary = open_rows[band]
		if str(raid.get("site_id", "")) != str(lab.terrain.site.get("id", "")): continue
		if not Attacked.raid_open(controller, int(band)):
			if not RegionFactionQuery.is_bandit(registry, int(band)): continue
			# A raid whose days ran out undecided is over as well: the band breaks off (before, it only left with the daily
			# pass, and with no note of the raid).
			if not bool(raid.get("done", false)): Attacked.raid_done(controller, int(band))
			# 打過就記: a raid that ended any way (also by a battle one side did not stand through,
			# SiteBanditAttacked.battle_closed) is noted.
			if not bool(raid.get("noted", false)): Aftermath.note_fought(controller, int(band), raid, saver)
			_break_off(controller, int(band), raid, now, result)
			continue
		var row := {"band": int(band), "orders": [], "plundered": {}}
		var defenders: Array[Dictionary] = []
		var raiders: Array[Dictionary] = []
		# 躲起來就被搬 (Nekki 2026-12-02, A): a defender inside his house (native absent at home, on the alarm) counts as
		# standing for the half-down rule, but cannot be fought: `in_open` are the ones who can.
		var in_open := 0
		for team: Dictionary in lab.crowd_site.teams:
			if bool(team.get("departed", false)): continue
			for person: Variant in team.get("person_ids", []):
				if not _able(lab, int(person)): continue
				var body: Dictionary = lab.crowd_site.combat_target(int(person))
				if body.is_empty(): continue
				var indoors: bool = lab.crowd_site.is_at_home(int(person))
				if int(team.get("faction", -1)) == owner:
					defenders.append({"id": int(person), "cell": body.cell, "indoors": indoors})
					if not indoors: in_open += 1
				elif int(team.get("faction", -1)) == int(band) and not indoors: raiders.append({"team": int(team.team_id), "id": int(person), "cell": body.cell})
		if not raid.has("raiders"):
			if raiders.is_empty(): continue # not here yet
			raid["raiders"] = raiders.size() # who came, whom they met, and where they came in (the way back)
			raid["defenders"] = defenders.size()
			raid["from"] = raiders[0].cell
		# Half of the defenders down, or (A) nobody left in the open to fight: the band carries off the stock.
		if (defenders.size() * 2 <= int(raid.defenders) or in_open == 0) and not raiders.is_empty():
			var verdict: Dictionary = Aftermath.judge(controller, {int(band): raiders.size(), owner: 0})
			if not verdict.is_empty():
				var saved: Dictionary = Aftermath.apply(controller, verdict, saver)
				if saved.get("ok", false): row.plundered = saved.taken
				else: continue # tried again at the next look
			row["outcome"] = {"won": true, "raiders": raiders.size(), "of": int(raid.raiders), "defenders": defenders.size(), "against": int(raid.defenders), "sheltered": in_open == 0}
		elif raiders.size() * 2 < int(raid.raiders):
			row["outcome"] = {"won": false, "raiders": raiders.size(), "of": int(raid.raiders), "defenders": defenders.size(), "against": int(raid.defenders)}
		if row.has("outcome"):
			Attacked.raid_done(controller, int(band))
			Aftermath.note_fought(controller, int(band), raid, saver) # a lost raid too (a won one is noted by apply)
			slot.set_meta(&"bandit_raid_outcome", row)
			result.append(row)
			_break_off(controller, int(band), raid, now, result)
			continue
		var ordered: Dictionary = controller.get_meta(&"bandit_raid_ordered", {})
		var quiet := float(lab.terrain.site.get("combat_left", 0.0)) <= 0.0 and now - float(ordered.get(int(band), -INF)) >= ORDER_AGAIN
		var fell := false
		for team: Dictionary in lab.crowd_site.teams:
			if bool(team.get("departed", false)) or bool(team.get("solo", false)) or int(team.get("faction", -1)) != int(band) or team.get("person_ids", []).size() < 2: continue
			# 倒了就換人 (2026-12-10): a team whose attack target fell, was taken or went indoors is ordered at the next
			# defender even while the fighting goes on. The native keeps an ATTACK whose target cannot act standing where it
			# was; a soak found a band of ten standing on its fallen man's cell beside a field fence for two game days while
			# a trickle of fighting at its edge kept the fighting clock running, and the raid never ended until its days ran out.
			# A team that holds is ordered again too: the native turns an ATTACK into HOLD when the team's commander is lost
			# in the fight (out of reach, down), and with the fix above the band then stood for a hundred action seconds at a
			# time until the fighting died down.
			if not quiet and not _needs_order(lab, int(team.formation)): continue
			var captain := int(controller.team_captain_of_team(int(team.team_id)))
			var from: Dictionary = lab.crowd_site.combat_target(captain if captain > 0 else int(team.person_ids[0]))
			if from.is_empty(): continue
			var best: Dictionary = {}
			for defender: Dictionary in defenders:
				if bool(defender.indoors): continue
				if best.is_empty() or Vector2(defender.cell - from.cell).length_squared() < Vector2(best.cell - from.cell).length_squared(): best = defender
			if best.is_empty(): continue
			var done: Dictionary = lab.crowd_site.issue_order(int(team.team_id), TerrainArmy.CombatOrder.ATTACK, best.cell, int(best.id), "bandit_raid")
			if done.ok:
				row.orders.append({"team": int(team.team_id), "target": int(best.id)})
				if not quiet: fell = true
		if not row.orders.is_empty():
			ordered[int(band)] = now
			controller.set_meta(&"bandit_raid_ordered", ordered)
			if quiet and lab.terrain.site.get("notices") is Array: lab.terrain.site.notices.append("%s 劫掠本地聚落" % str(RegionFactionQuery.display(registry, int(band)).name))
			if fell: row["retargeted"] = true
			result.append(row)
	return result

## True when the formation holds (native Order::HOLD), or its ATTACK order names a target that can no longer be fought
## here: gone (the native clears a removed target), down, captive, or indoors.
static func _needs_order(lab: Variant, formation: int) -> bool:
	var state: Dictionary = lab.crowd_site.formation_state(formation)
	if int(state.get("order", -1)) == 0: return true
	if int(state.get("order", -1)) != 2: return false # native Order::ATTACK
	var target := int(state.get("target_person", -1))
	return target <= 0 or not _able(lab, target) or lab.crowd_site.is_at_home(target)

## The band's teams here walk back to where they came in (again every ORDER_AGAIN seconds), and out of the fight one of
## them is sent home every HOME_AGAIN seconds until none is left (a refused try costs a whole capture of the Site).
static func _break_off(controller: Variant, band: int, raid: Dictionary, now: float, result: Array) -> void:
	var lab: Variant = controller.lab
	var away: Array = Aftermath.away_teams(controller, band)
	if away.is_empty(): return
	if raid.has("from") and now - float(raid.get("back_at", -INF)) >= ORDER_AGAIN:
		raid["back_at"] = now
		var moved: Array = []
		for team_id: int in away:
			if lab.crowd_site.issue_order(team_id, TerrainArmy.CombatOrder.MOVE, raid.from, -1, "bandit_raid").ok: moved.append(team_id)
		result.append({"band": band, "orders": [], "plundered": {}, "back": moved})
	if float(lab.terrain.site.get("combat_left", 0.0)) > 0.0 or now - float(raid.get("home_at", -INF)) < HOME_AGAIN: return
	raid["home_at"] = now
	var home: Dictionary = Aftermath.go_home(controller, band)
	var row := {"band": band, "orders": [], "plundered": {}, "home": bool(home.get("ok", false)), "code": str(home.get("code", "")), "refusals": home.get("refusals", []), "carried": int(home.get("carried", 0)), "left": int(home.get("left", 0))}
	result.append(row)
	controller.region_slot.set_meta(&"bandit_raid_home", row)
