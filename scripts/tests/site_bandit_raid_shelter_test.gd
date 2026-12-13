extends SceneTree
## 躲起來就被搬 (Nekki 2026-12-02 「A」): a band raiding a settlement whose people have all gone indoors carries off the
## stores at once and leaves; won with nothing to carry off, it stays away from that settlement all the same.
## Found by a 30-day run as a village head: the villagers went indoors on the alarm, nobody could be fought, the raid was
## neither won nor lost, the band stood in the village for eighteen days and nobody farmed (the grain went 147 -> 0).
## A small generated scenario world opens on its empty start Site, and the nearest village is bound as a cold owner, as
## a raid's arrival binds it. The village's militia (a captain and a soldier) is turned to a band from another Site;
## everybody else of the village's faction defends. With the world standing still, the raid watch
## (SiteBanditRaidField.watch, the active Site's controller saving) is called directly:
## - with residents in the open the raid goes on and nothing is plundered (an order, the band team's commander seated by
##   hand as the native would on a step, is aimed at a resident outside);
## - 倒了就換人 (2026-12-10): with the fighting clock running and no new order due, a team whose target stands is left
##   alone, and one whose target went indoors, or that holds, is ordered at another resident in the open;
## - with all but one indoors the raid goes on (an order goes to the one still outside, never to a man indoors);
## - with all of them indoors the band wins at once: the stores go into its hoard (seed and tools stay), the raid is
##   done, the settlement is noted as raided today, so the band stays away for RAID_AGAIN_DAYS;
## - a won raid with nothing to carry off is noted all the same (SiteBanditAftermath.apply), and the hoard is unchanged;
## - 打一場不算完 (2026-12-09): a battle that closes with both sides on their feet leaves the raid open
##   (SiteBanditAttacked.battle_closed, what SiteController._battle_effects calls), and the next look goes on with it;
## - 打過就記 (2026-12-08): a raid that ends with nothing taken (a battle that left the band with nobody standing) is
##   noted at the next look, and so is a raid whose days ran out; the stores and the hoard are untouched.
## - 讀檔後還記得劫掠 (2026-12-08): a raid whose start is saved (Bandit.raid_started) is found open again by a slot that
##   has lost its rows (a load), and once it is noted it is kept as done.
## - 帶走倒地的同伴 (2026-12-08): a band team with a knocked out man goes home and takes him along
##   (SiteBanditAftermath.go_home); with nobody of it on his feet it stays where it fell.
## - 留下被俘的人 (2026-12-08): a team whose captain is held captive by the village goes home under a field captain
##   and leaves him in a team of his own, still held; set free, he goes home by himself.
## - 死光的隊不再叫回家 (2026-12-13): a band team whose people are all dead, or dead and held, is no team to send home
##   (go_home finds none); one of them alive and free again (here: knocked out) and it is one again.
## `-- --patch=<res script>|<file>` (repeatable) runs those scripts with other sources (the code as it was) in this
## process only.
## Output: SITE_BANDIT_RAID_SHELTER_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const Generator = preload("res://scripts/scenarios/demo_a_generator.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const Settlement = preload("res://scripts/terrain_lab/site_settlement.gd")
const Attacked = preload("res://scripts/terrain_lab/site_bandit_attacked.gd")
const Aftermath = preload("res://scripts/terrain_lab/site_bandit_aftermath.gd")
const RaidField = preload("res://scripts/terrain_lab/site_bandit_raid_field.gd")

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(1200.0).timeout.connect(func() -> void: _fail("1200-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	push_error("SITE_BANDIT_RAID_SHELTER_FAIL: %s %s" % [message, str(detail)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_BANDIT_RAID_SHELTER OK ", checks, ": ", message)
		return true
	return _fail(message, detail)

func _food(stock: Dictionary) -> int:
	var total := 0
	for item: String in ["grain", "wild_food", "fish", "meat"]: total += int(stock.get(item, 0))
	return total

## One look of the raid watch, as the Site at rest gives it once a game minute.
func _watch(controller: SiteController, band: int, saver: SiteController) -> Dictionary:
	controller.remove_meta(&"bandit_raid_at")
	controller.remove_meta(&"bandit_raid_ordered")
	for row: Dictionary in RaidField.watch(controller, saver):
		if int(row.band) == band: return row
	return {}

## Takes the band's note of a raid on `here` back out of its table (saved). True when it is gone.
func _take_note_back(slot: RegionSaveSlot, band: int, here: String, today: int, saver: SiteController) -> bool:
	var taken_back := Bandit._with_table(slot.control.faction_registry, band, func(row: Dictionary) -> void:
		var rows: Dictionary = row.get("raided", {})
		rows.erase(here)
		if rows.is_empty(): row.erase("raided")
		else: row["raided"] = rows, float(slot.control.logical_game_seconds))
	return taken_back.ok and saver._commit_diplomacy(taken_back, "").ok and not Bandit.raided_lately(RegionFactionQuery.bandit_of(slot.control.faction_registry, band), here, today)

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _ok(patched != null and not candidate.is_empty(), "the patch is read: %s" % argument): return
		patched.source_code = candidate
		if not _ok(patched.reload(true) == OK, "the patched script compiles: %s" % pair[0]): return
	var folder := "user://raid_shelter_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if not _ok(DirAccess.make_dir_recursive_absolute(folder.path_join("demo_a")) == OK, "scratch folder"): return
	var natural := RegionData.new()
	if not _ok(bool(natural.load_manifest(RegionData.DEFAULT_MANIFEST).ok), "the Taiwan source loads"): return
	var built: Dictionary = Generator.generate(natural, folder.path_join("demo_a"), "demo_a.json", 6, 3, 1, 20261122)
	if not _ok(built.get("ok", false), "the generator builds a small world", built): return
	if not _ok(RegionEntry.request_new_world(built.start, {}, "躲起來", "", str(built.path)), "a new world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	var open_deadline := Time.get_ticks_msec() + 900000
	while Time.get_ticks_msec() < open_deadline:
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
		if not str(RegionEntry.menu_message).is_empty():
			_fail("the world was refused", RegionEntry.menu_message)
			return
	if not _ok(lab != null, "the world is born and opens"): return
	for _frame: int in range(5): await process_frame
	lab.set_process(false) # the world stands still: only the raid watch acts
	var saver: SiteController = lab.site_controller
	var slot: RegionSaveSlot = saver.region_slot
	var here := str(lab.terrain.site.id)
	# The village: the nearest settlement Site with no garrison; bound as a cold owner, as a raid's arrival binds it.
	var village := ""
	for site: Variant in slot._marker.sites:
		var parts: PackedStringArray = str(site).split(":")
		if parts.size() != 2: continue
		var id := "%s:%s:%s" % [str(slot.pin.atlas_id), parts[0], parts[1]]
		if id == here: continue
		var loaded: Dictionary = slot._load_checked(slot.folder.path_join(str(slot._marker.sites[site].path)), Vector2i(int(parts[0]), int(parts[1])))
		if not loaded.ok or not Settlement.record(loaded.data).has("owner_faction"): continue
		var soldiers := 0
		for army: Variant in loaded.data.site.get("armies", []):
			if army is Dictionary: soldiers += army.get("units", []).size()
		if soldiers >= 30: continue # a market town's garrison (the residents are rows of the armies too)
		if village.is_empty() or Bandit.site_distance(here, id) < Bandit.site_distance(here, village): village = id
	if not _ok(not village.is_empty(), "a village %s" % village): return
	var bound: Dictionary = {}
	for attempt: int in range(6000):
		bound = lab._region_gameplay_owner_lab(village, "cold_exact")
		if bound.get("ok", false) or str(bound.get("code", "")) != "PENDING": break
		await process_frame
	if not _ok(bound.get("ok", false), "the village is bound as a cold owner", bound): return
	var field: TerrainLab = slot._region_original_labs[village]
	var controller: SiteController = field.site_controller
	var owner := int(Settlement.record(field.terrain).get("owner_faction", -1))
	var registry: Dictionary = slot.control.faction_registry
	var band := -1
	for key: Variant in registry.entries:
		var entry: Dictionary = registry.entries[key]
		if entry.get("status") == "active" and RegionFactionQuery.is_bandit(registry, int(entry.faction_id)) and (band < 0 or int(entry.faction_id) < band): band = int(entry.faction_id)
	if not _ok(owner > 0 and band > 0 and str(RegionFactionQuery.bandit_of(registry, band).lair.site_id) != village, "a village of faction %d, band %d from another Site" % [owner, band]): return
	# The band: the village's militia (a captain and a soldier) turned to the band, the soldier first; everybody else of
	# the settlement's faction defends.
	var soldier := -1
	var captain := -1
	for team: Dictionary in field.crowd_site.teams:
		if bool(team.get("departed", false)) or int(team.get("faction", -1)) != owner: continue
		var members: Array = team.get("person_ids", [])
		if members.size() != 2 or soldier > 0: continue
		captain = int(controller.team_captain_of_team(int(team.team_id)))
		for member: Variant in members:
			if int(member) != captain: soldier = int(member)
	if not _ok(soldier > 0 and captain > 0, "the village has a militia of two"): return
	var apart: Dictionary = field.crowd_site.detach_to_new_team(soldier, band)
	if not _ok(apart.get("ok", false), "the soldier stands apart as the band's", apart): return
	var joined: Dictionary = field.crowd_site.join_team(captain, int(apart.team_id), true)
	if not _ok(joined.get("ok", false), "his captain joins him", joined): return
	# A few steps of the world: the native seats the band team's captain (an order needs a commander in place).
	var live: TerrainLab = lab
	for _frame: int in range(20):
		await process_frame
		if _finished: return
		live._process(1.0 / 30.0)
		saver.person_actions.settle_after_contacts()
		if not saver._original_step_fault.is_empty(): _fail("a step fault", saver._original_step_fault); return
	var residents: Array[int] = []
	for team: Dictionary in field.crowd_site.teams:
		if bool(team.get("departed", false)) or int(team.get("faction", -1)) != owner: continue
		for member: Variant in team.get("person_ids", []): residents.append(int(member))
	if not _ok(residents.size() >= 3 and not residents.has(soldier) and not residents.has(captain), "%d people of the village defend" % residents.size()): return
	for resident: int in residents:
		if field.crowd_site.is_at_home(resident): field.crowd_site.home_leave(resident)
	var outside := residents.filter(func(id: int) -> bool: return not field.crowd_site.is_at_home(id))
	if not _ok(outside.size() == residents.size(), "every resident stands outside", [outside.size(), residents.size()]): return
	here = village
	lab = field
	var today: int = Attacked.today_of(controller)
	Attacked.note_raid(controller, band, here, today)
	var stock_before: Dictionary = Aftermath.stock_of(lab.terrain.site, owner)
	var hoard_before: Dictionary = RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("hoard", {}).duplicate()
	if not _ok(_food(stock_before) > 0, "the settlement's stores hold food", stock_before): return

	# The world stands still, so the native has not seated the band team's commander (its command stage runs on a step,
	# and an order needs him): seat the formal commander as that stage would, for the order checks; the team is put back
	# as it was after them, so the rest of the test meets the band as before.
	var unseated := {}
	for team: Dictionary in lab.crowd_site.teams:
		if bool(team.get("departed", false)) or int(team.get("faction", -1)) != band: continue
		var seat: Dictionary = lab.crowd_site.formation_state(int(team.formation))
		if int(seat.get("current_person", -1)) > 0: continue
		unseated[int(team.formation)] = [lab.crowd_site.crowd.get_formation_state(int(team.formation)), lab.crowd_site.crowd.formation_refs(int(team.formation))]
		if not _ok(int(seat.get("formal_person", -1)) > 0 and lab.crowd_site.set_formation_fields(int(team.formation), {"current_person": int(seat.formal_person), "commander_present": 1.0}), "the band team's commander takes his seat", seat): return
	# Residents in the open: the band is ordered to attack one of them; nothing is taken.
	var first: Dictionary = _watch(controller, band, saver)
	if not _ok(not first.has("outcome") and first.get("plundered", {}).is_empty(), "with the residents outside the raid goes on and nothing is taken", first): return
	print("SITE_BANDIT_RAID_SHELTER orders with everyone outside: %s" % JSON.stringify(first.get("orders", [])))
	for order: Dictionary in first.get("orders", []):
		if not _ok(residents.has(int(order.target)), "the order is aimed at a resident", order): return
	# 倒了就換人 (2026-12-10): while the fighting clock runs and no new order is due, a team whose target still stands is
	# left alone; once its target cannot be fought (here: he goes indoors) it is ordered at the next resident in the open.
	if not _ok(not first.get("orders", []).is_empty(), "the band was ordered (its commander is seated)", first): return
	var aimed := int(first.orders[0].target)
	var aimed_team: Dictionary = {}
	for team: Dictionary in lab.crowd_site.teams:
		if int(team.team_id) == int(first.orders[0].team): aimed_team = team
	var aimed_state: Dictionary = lab.crowd_site.formation_state(int(aimed_team.get("formation", -1))) if not aimed_team.is_empty() else {}
	if not _ok(int(aimed_state.get("order", -1)) == 2 and int(aimed_state.get("target_person", -1)) == aimed, "the native holds the ATTACK on him", aimed_state): return
	var fighting_before: Variant = lab.terrain.site.get("combat_left") # null: no key
	lab.terrain.site["combat_left"] = 10.0
	controller.remove_meta(&"bandit_raid_at")
	var standing := {}
	for row: Dictionary in RaidField.watch(controller, saver):
		if int(row.band) == band: standing = row
	if not _ok(standing.get("orders", []).is_empty(), "with the fight on and his target standing the team gets no new order", standing): return
	if not _ok(lab.crowd_site.home_enter(aimed), "the target goes indoors"): return
	controller.remove_meta(&"bandit_raid_at")
	var lost := {}
	for row: Dictionary in RaidField.watch(controller, saver):
		if int(row.band) == band: lost = row
	var retarget: Array = lost.get("orders", [])
	if not _ok(bool(lost.get("retargeted", false)) and retarget.size() == 1 and int(retarget[0].team) == int(aimed_team.team_id) and int(retarget[0].target) != aimed and residents.has(int(retarget[0].target)) and not lab.crowd_site.is_at_home(int(retarget[0].target)),
		"with the fight on, the team whose target went indoors is ordered at another resident in the open", lost): return
	if not _ok(int(lab.crowd_site.formation_state(int(aimed_team.formation)).get("target_person", -1)) == int(retarget[0].target), "the native follows the new target"): return
	# A team that holds (the native drops an ATTACK to HOLD when its commander is lost in the fight) is ordered again.
	var holding: Dictionary = lab.crowd_site.issue_order(int(aimed_team.team_id), TerrainArmy.CombatOrder.HOLD, Vector2i(-1, -1), -1, "test")
	if not _ok(holding.get("ok", false) and int(lab.crowd_site.formation_state(int(aimed_team.formation)).get("order", -1)) == 0, "the team is made to hold", holding): return
	controller.remove_meta(&"bandit_raid_at")
	var held := {}
	for row: Dictionary in RaidField.watch(controller, saver):
		if int(row.band) == band: held = row
	var again: Array = held.get("orders", [])
	var again_state: Dictionary = lab.crowd_site.formation_state(int(aimed_team.formation))
	if not _ok(bool(held.get("retargeted", false)) and again.size() == 1 and residents.has(int(again[0].target)) and not lab.crowd_site.is_at_home(int(again[0].target)) and int(again_state.get("order", -1)) == 2 and int(again_state.get("target_person", -1)) == int(again[0].target),
		"with the fight on, the team that holds is ordered at a resident in the open again", [held, again_state]): return
	if fighting_before == null: lab.terrain.site.erase("combat_left")
	else: lab.terrain.site["combat_left"] = fighting_before
	if not _ok(lab.crowd_site.home_leave(aimed), "he comes out again"): return

	# All but one indoors: the order goes to the one still outside; the raid goes on.
	var last := int(residents[residents.size() - 1])
	for resident: int in residents:
		if resident != last and not lab.crowd_site.home_enter(resident): _fail("resident #%d goes indoors" % resident); return
	var second: Dictionary = _watch(controller, band, saver)
	if not _ok(not second.has("outcome") and second.get("plundered", {}).is_empty(), "with one resident outside the raid goes on", second): return
	print("SITE_BANDIT_RAID_SHELTER orders with one outside: %s" % JSON.stringify(second.get("orders", [])))
	for order: Dictionary in second.get("orders", []):
		if not _ok(int(order.target) == last, "the order goes to the one outside, never to a man indoors", order): return

	for formation: int in unseated:
		if not _ok(bool(lab.crowd_site.crowd.set_formation_state(formation, unseated[formation][0], unseated[formation][1])), "the band team is put back as it was"): return

	# All of them indoors: the band carries off the stores at once.
	if not _ok(lab.crowd_site.home_enter(last), "the last resident goes indoors"): return
	var third: Dictionary = _watch(controller, band, saver)
	var plundered: Dictionary = third.get("plundered", {})
	if not _ok(bool(third.get("outcome", {}).get("won", false)) and bool(third.get("outcome", {}).get("sheltered", false)) and _food(plundered) > 0, "with everyone indoors the band wins at once and carries off food", third): return
	if not _ok(not plundered.has("seeds") and not plundered.has("tools"), "seed and tools stay", plundered): return
	var stock_after: Dictionary = Aftermath.stock_of(lab.terrain.site, owner)
	var table: Dictionary = RegionFactionQuery.bandit_of(slot.control.faction_registry, band)
	for item: String in plundered:
		if not _ok(int(stock_after.get(item, 0)) == int(stock_before.get(item, 0)) - int(plundered[item]) and int(table.get("hoard", {}).get(item, 0)) == int(hoard_before.get(item, 0)) + int(plundered[item]),
			"%d %s went from the stores into the hoard" % [int(plundered[item]), item], [stock_before, stock_after, hoard_before, table.get("hoard", {})]): return
	if not _ok(not Attacked.raid_open(controller, band), "the raid is done"): return
	if not _ok(int(table.get("raided", {}).get(here, {}).get("day", -1)) == today and Bandit.raided_lately(table, here, today + Bandit.RAID_AGAIN_DAYS - 1) and not Bandit.raided_lately(table, here, today + Bandit.RAID_AGAIN_DAYS),
		"the settlement is noted as raided today: the band stays away %d days" % Bandit.RAID_AGAIN_DAYS, table.get("raided", {})): return

	# A won raid with nothing to carry off is noted all the same.
	var cleared := Bandit._with_table(slot.control.faction_registry, band, func(row: Dictionary) -> void:
		var rows: Dictionary = row.get("raided", {})
		rows.erase(here)
		if rows.is_empty(): row.erase("raided")
		else: row["raided"] = rows, float(slot.control.logical_game_seconds))
	if not _ok(cleared.ok and saver._commit_diplomacy(cleared, "").ok and not Bandit.raided_lately(RegionFactionQuery.bandit_of(slot.control.faction_registry, band), here, today), "the note is taken back", cleared): return
	var hoard_now: Dictionary = RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("hoard", {}).duplicate()
	var empty: Dictionary = Aftermath.apply(controller, {"band": band, "owner": owner, "taken": {}}, saver)
	table = RegionFactionQuery.bandit_of(slot.control.faction_registry, band)
	if not _ok(empty.get("ok", false) and empty.get("taken", {"x": 1}).is_empty() and int(table.get("raided", {}).get(here, {}).get("day", -1)) == today and table.get("hoard", {}) == hoard_now,
		"a won raid with nothing to carry off is noted, and the hoard is unchanged", [empty, table.get("raided", {})]): return
	# 打一場不算完, 打過就記: a new raid on the village; the residents come out. A fight that dies down with both sides on
	# their feet leaves the raid open; one that left the band with nobody standing ends it, and the next look notes it.
	if not _ok(_take_note_back(slot, band, here, today, saver), "the note is taken back again"): return
	for resident: int in residents:
		if lab.crowd_site.is_at_home(resident): lab.crowd_site.home_leave(resident)
	Attacked.note_raid(controller, band, here, today)
	var stock_open: Dictionary = Aftermath.stock_of(lab.terrain.site, owner)
	var hoard_open: Dictionary = RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("hoard", {}).duplicate()
	var fourth: Dictionary = _watch(controller, band, saver)
	if not _ok(Attacked.raid_open(controller, band) and not fourth.has("outcome") and not Bandit.raided_lately(RegionFactionQuery.bandit_of(slot.control.faction_registry, band), here, today),
		"a new raid with the residents outside goes on, not noted yet", fourth): return
	var fight := {"site_id": here, "sides": {"0": {"faction": band}, "1": {"faction": owner}}}
	Attacked.battle_closed(controller, fight, {band: 2, owner: residents.size()}, owner)
	if not _ok(Attacked.raid_open(controller, band), "a battle that closes with both sides on their feet leaves the raid open", slot.get_meta(&"bandit_raids_open", {}).get(band)): return
	var fifth: Dictionary = _watch(controller, band, saver)
	if not _ok(Attacked.raid_open(controller, band) and not fifth.has("outcome") and not Bandit.raided_lately(RegionFactionQuery.bandit_of(slot.control.faction_registry, band), here, today),
		"the next look goes on with the raid: nothing decided, nothing noted", fifth): return
	Attacked.battle_closed(controller, fight, {band: 0, owner: residents.size()}, owner)
	if not _ok(not Attacked.raid_open(controller, band), "a battle that left the band with nobody standing ends the raid"): return
	_watch(controller, band, saver)
	table = RegionFactionQuery.bandit_of(slot.control.faction_registry, band)
	if not _ok(int(table.get("raided", {}).get(here, {}).get("day", -1)) == today and Bandit.raided_lately(table, here, today + Bandit.RAID_AGAIN_DAYS - 1),
		"a raid that ended with nothing taken is noted: the band stays away %d days" % Bandit.RAID_AGAIN_DAYS, table.get("raided", {})): return
	if not _ok(table.get("hoard", {}) == hoard_open and Aftermath.stock_of(lab.terrain.site, owner) == stock_open, "nothing was taken", [hoard_open, table.get("hoard", {})]): return
	# A raid whose days ran out undecided is over and noted on its own day.
	if not _ok(_take_note_back(slot, band, here, today, saver), "the note is taken back once more"): return
	Attacked.note_raid(controller, band, here, today)
	var rows_open: Dictionary = slot.get_meta(&"bandit_raids_open", {})
	rows_open[band]["day"] = today - Attacked.RAID_DAYS - 1
	if not _ok(not Attacked.raid_open(controller, band) and not bool(rows_open[band].get("done", false)), "a raid of %d days ago is open no longer" % (Attacked.RAID_DAYS + 1)): return
	_watch(controller, band, saver)
	table = RegionFactionQuery.bandit_of(slot.control.faction_registry, band)
	if not _ok(bool(slot.get_meta(&"bandit_raids_open", {})[band].get("done", false)) and int(table.get("raided", {}).get(here, {}).get("day", -1)) == maxi(0, today - Attacked.RAID_DAYS - 1),
		"a raid whose days ran out is done and noted on its own day", [slot.get_meta(&"bandit_raids_open", {})[band], table.get("raided", {})]): return
	# 讀檔後還記得劫掠: the start of a raid is saved in the band's table; a slot without its rows (as after a load) reads it
	# back, the raid is open again, and its end is kept too.
	if not _ok(_take_note_back(slot, band, here, today, saver), "the note is taken back a last time"): return
	var started := Bandit.raid_started(slot.control.faction_registry, band, int(RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("heat", 0)), here, today, float(slot.control.logical_game_seconds))
	if not _ok(started.ok and saver._commit_diplomacy(started, "").ok and RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("raid") == {"site_id": here, "day": today, "done": false},
		"the start of a raid is saved in the band's table", RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("raid")): return
	slot.remove_meta(&"bandit_raids_open")
	slot.remove_meta(&"bandit_raids_read")
	if not _ok(Attacked.raid_open(controller, band), "a slot that lost its rows finds the raid open again", slot.get_meta(&"bandit_raids_open", {})): return
	var text_form: Variant = JSON.parse_string(JSON.stringify(slot.control.faction_registry))
	if not _ok(text_form is Dictionary and RegionFactionQuery.bandit_of(text_form, band).get("raid") == {"site_id": here, "day": today, "done": false}, "the kept raid reads back whole numbers from a text form"): return
	Attacked.raid_done(controller, band)
	_watch(controller, band, saver)
	table = RegionFactionQuery.bandit_of(slot.control.faction_registry, band)
	if not _ok(table.get("raid") == {"site_id": here, "day": today, "done": true} and int(table.get("raided", {}).get(here, {}).get("day", -1)) == today, "the raid that ended is kept as done", [table.get("raid"), table.get("raided", {})]): return
	slot.remove_meta(&"bandit_raids_open")
	slot.remove_meta(&"bandit_raids_read")
	if not _ok(not Attacked.raid_open(controller, band) and bool(Bandit.open_raids(slot).get(band, {}).get("done", false)), "after another load it is still over", Bandit.open_raids(slot)): return
	# 帶走倒地的同伴 (2026-12-08): the knocked out soldier is lifted for a departure try while his captain is ready to
	# leave, and laid down as he lay when the try is refused.
	var band_team := int(apart.team_id)
	var soldier_index := int(lab.crowd_site._index_by_id[soldier])
	if not _ok(lab.crowd_site.set_soldier_fields(soldier_index, {"ko": 9000.0, "bandaged": 1.0}), "the soldier is knocked out"): return
	var can_lift := false
	var aftermath_script: GDScript = Aftermath
	for method: Dictionary in aftermath_script.get_script_method_list(): can_lift = can_lift or str(method.name) == "_lift_fallen"
	if can_lift:
		var lifted: Dictionary = Aftermath._lift_fallen(lab, band_team)
		var up: Dictionary = lab.crowd_site.soldier_state(soldier_index)
		if not _ok(lifted.people.size() == 1 and lifted.people.has(soldier_index) and float(up.ko) == 0.0 and float(up.getup) == 0.0, "his team lifts him to go home", [lifted, up.ko, up.getup]): return
		Aftermath._lay_down(lab, lifted)
		var down: Dictionary = lab.crowd_site.soldier_state(soldier_index)
		if not _ok(float(down.ko) == 9000.0 and float(down.bandaged) == 1.0, "laid down he lies as he lay", [down.ko, down.bandaged]): return
	# 至少一人站著 (2026-12-08): with nobody of the team on his feet nobody is carried, and the team lies where it fell
	# (the code as it was lifted them all: a party knocked out to the last man was gone a quarter of an hour later).
	var captain_index := int(lab.crowd_site._index_by_id[captain])
	if not _ok(lab.crowd_site.set_soldier_fields(captain_index, {"ko": 9000.0, "bandaged": 1.0}), "his captain is knocked out too"): return
	var lying: Dictionary = Aftermath.go_home(controller, band)
	if not _ok(not lying.get("ok", false) and Aftermath.away_teams(controller, band) == [band_team] and float(lab.crowd_site.soldier_state(soldier_index).ko) == 9000.0 and float(lab.crowd_site.soldier_state(captain_index).ko) == 9000.0,
		"a team with nobody on his feet stays where it fell", lying): return
	# 死光的隊 (2026-12-13): both dead, then one dead and one held. (The world stands still: nobody settles the deaths.)
	var captain_hp := float(lab.crowd_site.soldier_state(captain_index).hp)
	var soldier_hp := float(lab.crowd_site.soldier_state(soldier_index).hp)
	if not _ok(lab.crowd_site.set_soldier_fields(captain_index, {"hp": 0.0}) and lab.crowd_site.set_soldier_fields(soldier_index, {"hp": 0.0}), "both are dead"): return
	var dead_home: Dictionary = Aftermath.go_home(controller, band)
	if not _ok(Aftermath.away_teams(controller, band).is_empty() and str(dead_home.get("code", "")) == "NO_TEAM", "a team of the dead is no team to send home", [Aftermath.away_teams(controller, band), dead_home]): return
	if not _ok(lab.crowd_site.set_soldier_fields(soldier_index, {"hp": soldier_hp, "captive": 1.0}), "the soldier lives, held"): return
	if not _ok(Aftermath.away_teams(controller, band).is_empty(), "a team whose only living man is held is none", Aftermath.away_teams(controller, band)): return
	if not _ok(lab.crowd_site.set_soldier_fields(soldier_index, {"captive": 0.0}) and Aftermath.away_teams(controller, band) == [band_team], "free, knocked out, his team is one again", Aftermath.away_teams(controller, band)): return
	if not _ok(lab.crowd_site.set_soldier_fields(captain_index, {"hp": captain_hp}), "the captain lives again"): return
	if not _ok(lab.crowd_site.set_soldier_fields(captain_index, {"ko": 0.0}) and lab.crowd_site.set_soldier_fields(soldier_index, {"ko": 0.0}), "both come to"): return
	# 留下被俘的人 (2026-12-08): a third raider joins the team and is knocked out, and the soldier (the team's captain) is
	# taken captive by a resident. The team goes home under a field captain, takes the knocked out man along and leaves
	# the captured one: he stands in a one-person team of his own, still held (the code as it was refused the whole team
	# for good). Set free, he goes home by himself.
	var joiner := -1
	# (An ordinary villager: one named in the settlement's offices or succession must stay of its faction.)
	var seated := JSON.stringify([lab.terrain.site.get("settlement", {}).get("offices", {}), lab.terrain.site.get("settlement", {}).get("succession", {})])
	for resident: int in residents:
		var named := RegEx.create_from_string("(?<![0-9])%d(?![0-9])" % resident)
		if joiner >= 0 or not RaidField._able(lab, resident) or named.search(seated) != null: continue
		if controller.work_team.is_assigned(resident): controller.work_team.cancel(resident)
		if lab.crowd_site.join_team(resident, band_team, true).get("ok", false): joiner = resident
	if not _ok(joiner > 0, "a third raider joins the team"): return
	lab.terrain.site.get("housing", {}).erase(str(joiner)) # he gives up his house, as a resident who leaves does (SiteResidentExodus)
	var guard := -1
	for resident: int in residents:
		if guard < 0 and resident != joiner and RaidField._able(lab, resident): guard = resident
	if not _ok(guard > 0, "a resident stands guard"): return
	if not _ok(lab.crowd_site.set_soldier_fields(int(lab.crowd_site._index_by_id[joiner]), {"ko": 9000.0, "bandaged": 1.0}), "the third raider is knocked out"): return
	if not _ok(lab.crowd_site.set_soldier_fields(soldier_index, {"captive": 1.0, "captor_person": guard}), "a resident takes the soldier captive"): return
	lab.crowd_site.pending_captivity.append({"kind": 4, "person": soldier, "other": guard, "ammo_synced": false})
	lab.crowd_site.settle_events()
	if not _ok(lab.crowd_site.pending_captivity.is_empty() and lab.terrain.site.captivity.has(str(soldier)), "the capture is settled into a captivity record", lab.crowd_site.last_event_error): return
	var home: Dictionary = Aftermath.go_home(controller, band)
	if not _ok(home.get("ok", false) and int(home.get("team", -1)) == band_team and int(home.get("carried", 0)) == 1 and int(home.get("left", 0)) == 1,
		"the team goes home, takes the knocked out man along and leaves the captured one", home): return
	var own: Dictionary = {}
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(soldier): own = team
	soldier_index = int(lab.crowd_site._index_by_id.get(soldier, -1))
	if not _ok(not own.is_empty() and own.person_ids.size() == 1 and int(own.team_id) != band_team and int(own.faction) == band and soldier_index >= 0
			and float(lab.crowd_site.soldier_state(soldier_index).captive) > 0.0 and lab.terrain.site.captivity.has(str(soldier)),
		"the captured raider stands in a team of his own, still held", own): return
	if not _ok(Aftermath.away_teams(controller, band).is_empty(), "held, he is no team to send home", Aftermath.away_teams(controller, band)): return
	if not _ok(lab.crowd_site.set_soldier_fields(soldier_index, {"captive": 0.0, "captor_person": -1}), "he is set free"): return
	lab.crowd_site.pending_captivity.append({"kind": 5, "person": soldier, "other": guard, "ammo_synced": false})
	lab.crowd_site.settle_events()
	if not _ok(lab.crowd_site.pending_captivity.is_empty() and not lab.terrain.site.captivity.has(str(soldier)), "the release is settled", lab.crowd_site.last_event_error): return
	if not _ok(Aftermath.away_teams(controller, band) == [int(own.team_id)], "free again he is a team to send home", Aftermath.away_teams(controller, band)): return
	# (The world stands still here: the native would seat him in command of his team at its next step.)
	lab.crowd_site.set_formation_fields(int(own.formation), {"current_person": soldier, "commander_present": 1})
	var alone: Dictionary = Aftermath.go_home(controller, band)
	if not _ok(alone.get("ok", false) and int(alone.get("team", -1)) == int(own.team_id) and Aftermath.away_teams(controller, band).is_empty(), "he goes home by himself", alone): return
	if not _ok(RegionFactionQuery.validate(slot.control.faction_registry, float(slot.control.logical_game_seconds)).ok, "the registry is valid"): return
	_finished = true
	TerrainArmy.release_contact_source()
	await process_frame
	print("SITE_BANDIT_RAID_SHELTER_PASS: ", checks, " checks")
	quit(0)
