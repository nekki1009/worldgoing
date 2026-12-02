extends SceneTree
## 山賊吃飯 (Nekki 2026-12-01, decision 3A; 「AB都做」 the same day), rules only: the land around a lair feeds six of
## a band's people a day (B), the people beyond them eat its hoard, a ration a head a day.
## - SiteBanditFood.food / take: only food counts, grain first; what is not there is not taken;
## - SiteBanditFood.eat (the day's meals of a lair, opened or not): a band of six or fewer never touches its hoard and is
##   never hungry; full days leave no hunger, a day without enough adds the unfed people's share of 24 hours, a fed day
##   takes 12 off; at 148 hours a third of the people, at least one, is lost each day there is still not enough, and
##   those left go on eating (a band starved down to six recovers); the given hoard is not changed;
## - (Y) the people away eat from the hoard too and are not fed by the land; a short hoard makes the band hungry by
##   their share, being away alone never does, and nobody away starves to death;
## - a hungry band (A) may raid a settlement whatever its strength, the weakest first; a party still needs the 1.2;
## - RegionBandit.fed_all writes several bands' hoard, hunger, fed day and starved people in one candidate that
##   validates; no hunger and an empty hoard drop their keys; unknown and ended bands are passed over;
## - a hungry band does not rest between raids (raid_rested, may_raid);
## - the registry refuses a wrong hunger or fed day, and a registry read back from JSON holds whole numbers;
## - RegionBandit.cool_all cools several bands in one candidate (one revision, one save): a band at heat 0, an ended
##   band and an unknown one are passed over, and nothing to cool gives back the registry itself.
## Output: REGION_BANDIT_FOOD_PASS on success; quit(1) on any failure.
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const BanditFood = preload("res://scripts/terrain_lab/site_bandit_food.gd")

var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition: return true
	printerr("REGION_BANDIT_FOOD_FAIL: ", message, " ", str(detail))
	quit(1)
	return false

func _registry() -> Dictionary:
	var band := {"faction_id": 2, "name": "匪", "color": "7a6650ff", "kind": "bandit", "leader_ref": RegionPeerage.world_person_ref("w1", 9), "nation_ref": null,
		"status": "active", "merged_into": null, "founded_at": 0.0, "ended_at": null, "duty_ai": false,
		"bandit": {"origin": "scenario", "lair": {"site_id": "atlas:10:10", "cell": [5, 5]}, "raid_ai": true, "heat": 0, "converted_from": null, "hoard": {"grain": 20, "cloth": 3}}}
	var other: Dictionary = band.duplicate(true)
	other["faction_id"] = 3
	other["name"] = "匪二"
	other["leader_ref"] = RegionPeerage.world_person_ref("w1", 10)
	other.bandit["lair"] = {"site_id": "atlas:12:10", "cell": [5, 5]}
	other.bandit["hoard"] = {"meat": 2}
	return {"version": RegionFactionQuery.VERSION, "revision": 1, "next_faction_id": 4, "migration_complete": true,
		"entries": {"2": band, "3": other}, "coverage": {"complete": false, "sources": [], "counts": null}}

func _run() -> void:
	# What counts as food, and the order it is eaten in.
	if not _ok(BanditFood.food({"grain": 5, "fish": 2, "cloth": 9, "coin": 4}) == 7 and BanditFood.food({}) == 0, "only food counts"): return
	var hoard := {"grain": 5, "fish": 2, "cloth": 9}
	var taken: Dictionary = BanditFood.take(hoard, 6)
	if not _ok(taken == {"grain": 5, "fish": 1} and hoard == {"fish": 1, "cloth": 9}, "grain first, then the rest; an emptied food leaves no key", [taken, hoard]): return
	if not _ok(BanditFood.take(hoard, 5) == {"fish": 1} and hoard == {"cloth": 9} and BanditFood.take(hoard, 5).is_empty(), "what is not there is not taken", hoard): return

	# A lair nobody has opened, by formula. The land feeds six; the two others of eight eat the hoard.
	if not _ok(BanditFood.FORAGE_PEOPLE == 6, "the land feeds six people a day"): return
	var given := {"grain": 20, "iron": 1}
	var two: Dictionary = BanditFood.eat(given, 0, 8, 2)
	if not _ok(two.hoard == {"grain": 16, "iron": 1} and int(two.hunger) == 0 and int(two.eaten) == 4 and int(two.foraged) == 12 and int(two.lost) == 0 and given == {"grain": 20, "iron": 1}, "two days of eight: 4 out of the hoard, 12 from the land, no hunger; the given hoard is not changed", two): return
	var small: Dictionary = BanditFood.eat(given, 0, 6, 30)
	if not _ok(small.hoard == given and int(small.hunger) == 0 and int(small.eaten) == 0 and int(small.foraged) == 180 and int(small.lost) == 0, "a band of six lives off the land: thirty days, the hoard untouched", small): return
	var empty_small: Dictionary = BanditFood.eat({}, 40, 5, 3)
	if not _ok(int(empty_small.hunger) == 4 and int(empty_small.lost) == 0, "five people without a hoard are fed: an old hunger goes, 12 hours a day", empty_small): return
	var short: Dictionary = BanditFood.eat({"grain": 5}, 0, 8, 3)
	if not _ok(short.hoard.is_empty() and int(short.eaten) == 5 and int(short.hunger) == 3, "the third day one of eight goes without: 3 hours of hunger", short): return
	var five: Dictionary = BanditFood.eat({}, 0, 8, 5)
	if not _ok(int(five.hunger) == 30 and int(five.lost) == 0 and int(five.eaten) == 0, "five days without a hoard: two of eight unfed, 6 hours a day", five): return
	var better: Dictionary = BanditFood.eat({"grain": 100}, 30, 8, 2)
	if not _ok(int(better.hunger) == 6 and better.hoard == {"grain": 96}, "a fed day takes 12 hours off", better): return
	if not _ok(BanditFood.STARVE_HOURS == 148 and int(BanditFood.eat({}, 0, 8, 24).hunger) == 144 and int(BanditFood.eat({}, 0, 8, 24).lost) == 0, "twenty-four such days (144 hours) are not yet starvation"): return
	var starved: Dictionary = BanditFood.eat({}, 0, 8, 25)
	if not _ok(int(starved.hunger) == 148 and int(starved.lost) == 3, "the twenty-fifth: 148 hours, and three of eight are lost", starved): return
	var after_loss: Dictionary = BanditFood.eat({}, 0, 8, 27)
	if not _ok(int(after_loss.lost) == 3 and int(after_loss.hunger) == 124, "the five left live off the land: nobody else is lost and the hunger goes", after_loss): return
	var ten: Dictionary = BanditFood.eat({}, 0, 10, 15)
	if not _ok(int(ten.hunger) == 148 and int(ten.lost) == 4, "ten without a hoard: 10 hours a day, four lost on the fifteenth day, six left", ten): return
	var thinned: Dictionary = BanditFood.eat({"grain": 3}, 146, 8, 2)
	if not _ok(int(thinned.lost) == 0 and int(thinned.eaten) == 3 and int(thinned.hunger) == 137 and thinned.hoard.is_empty(), "a fed day takes 12 off first (134), then one ration for two: 3 hours more", thinned): return
	# Y: the people away eat from the hoard, the land feeds only those at home.
	var abroad: Dictionary = BanditFood.eat({"grain": 20}, 0, 4, 2, 3)
	if not _ok(abroad.hoard == {"grain": 14} and int(abroad.eaten) == 6 and int(abroad.foraged) == 8 and int(abroad.hunger) == 0, "four at home live off the land, three away eat 6 of the hoard in two days", abroad): return
	var none_home: Dictionary = BanditFood.eat({"grain": 2}, 0, 0, 1, 5)
	if not _ok(none_home.hoard.is_empty() and int(none_home.foraged) == 0 and int(none_home.hunger) == 14, "five away and nobody home: 2 rations, three unfed, 14 hours", none_home): return
	var short_away: Dictionary = BanditFood.eat({}, 0, 4, 1, 4)
	if not _ok(int(short_away.hunger) == 12 and int(short_away.lost) == 0, "four home fed by the land, four away with no hoard: 12 hours", short_away): return
	var all_away: Dictionary = BanditFood.eat({}, 0, 0, 20, 5)
	if not _ok(int(all_away.hunger) == BanditFood.STARVE_HOURS and int(all_away.lost) == 0, "everyone away with no hoard: hungry to the limit, nobody dies away", all_away): return
	if not _ok(BanditFood.eat({"grain": 50}, 0, 3, 5, 3).hunger == 0, "being away with a hoard that feeds them makes nobody hungry"): return
	var nobody: Dictionary = BanditFood.eat(given, 7, 0, 5)
	var no_days: Dictionary = BanditFood.eat(given, 7, 8, 0)
	if not _ok(nobody.hoard == given and int(nobody.hunger) == 7 and no_days.hoard == given and int(no_days.hunger) == 7, "nobody to feed, or no day owed, changes nothing"): return

	# Written to the registry in one candidate.
	var registry := _registry()
	var now := 8.0 * Bandit.DAY
	if not _ok(RegionFactionQuery.validate(registry, now).ok, "the registry validates", RegionFactionQuery.validate(registry, now)): return
	var written: Dictionary = Bandit.fed_all(registry, [{"band": 2, "hoard": {"grain": 4, "cloth": 3}, "hunger": 12, "day": 7, "lost": 0},
		{"band": 3, "hoard": {}, "hunger": 168, "day": 7, "lost": 6}, {"band": 99, "hoard": {"grain": 1}, "hunger": 0, "day": 7, "lost": 0}], now)
	if not _ok(written.get("ok", false), "two bands' meals are written at once", written): return
	var after: Dictionary = written.registry
	var first: Dictionary = RegionFactionQuery.bandit_of(after, 2)
	var second: Dictionary = RegionFactionQuery.bandit_of(after, 3)
	if not _ok(first.hoard == {"grain": 4, "cloth": 3} and int(first.hunger) == 12 and int(first.fed_day) == 7 and not first.has("fallen"), "the first band's hoard, hunger and fed day", first): return
	if not _ok(not second.has("hoard") and int(second.hunger) == 168 and int(second.fed_day) == 7 and int(second.fallen) == 6, "the starved band: no hoard left, its people lost", second): return
	if not _ok(int(after.revision) == int(registry.revision) + 1 and RegionFactionQuery.validate(after, now).ok and RegionFactionQuery.bandit_of(registry, 2).hoard == {"grain": 20, "cloth": 3} and not RegionFactionQuery.bandit_of(registry, 2).has("fed_day"),
		"one revision; the candidate validates; the registry it came from is as it was"): return
	var fed_again: Dictionary = Bandit.fed_all(after, [{"band": 2, "hoard": {"grain": 60}, "hunger": 0, "day": 9, "lost": 0}, {"band": 3, "hoard": {}, "hunger": 168, "day": 9, "lost": 1}], now)
	if not _ok(fed_again.get("ok", false) and not RegionFactionQuery.bandit_of(fed_again.registry, 2).has("hunger") and int(RegionFactionQuery.bandit_of(fed_again.registry, 2).fed_day) == 9
		and int(RegionFactionQuery.bandit_of(fed_again.registry, 3).fallen) == 7, "no hunger drops its key; the lost add up", fed_again): return
	if not _ok(is_same(Bandit.fed_all(registry, [], now).registry, registry), "no meal, no candidate"): return

	# A hungry band does not rest between raids.
	var rested: Dictionary = RegionFactionQuery.bandit_of(registry, 2)
	rested["raided"] = {"atlas:11:10": {"day": 5, "taken": {"grain": 3}, "source": "f"}}
	if not _ok(not Bandit.raid_rested(rested, 8) and Bandit.raid_rested(rested, 5 + Bandit.RAID_REST_DAYS), "a fed band rests ten days after a raid"): return
	rested["hunger"] = 12
	if not _ok(Bandit.raid_rested(rested, 8), "a hungry band does not"): return
	var raided := _registry()
	raided.entries["2"].bandit["raided"] = {"atlas:11:10": {"day": 5, "taken": {"grain": 3}, "source": "f"}}
	var village := {"kind": "settlement", "id": "v", "site_id": "atlas:10:11", "strength": 2.0}
	var same := {"kind": "settlement", "id": "s", "site_id": "atlas:11:10", "strength": 2.0}
	if not _ok(not Bandit.may_raid(raided, 2, village, 12.0, 8), "fed and just back from a raid: no raid"): return
	raided.entries["2"].bandit["hunger"] = 30
	if not _ok(Bandit.may_raid(raided, 2, village, 12.0, 8) and not Bandit.may_raid(raided, 2, same, 12.0, 8), "hungry: another settlement at once, the same one still not"): return
	# 餓了就硬搶 (A): a hungry band goes for a settlement whatever its strength, the weakest first; a fed one needs the 1.2.
	var strong := {"kind": "settlement", "id": "strong", "site_id": "atlas:10:11", "strength": 30.0}
	var weaker := {"kind": "settlement", "id": "weaker", "site_id": "atlas:10:12", "strength": 9.0}
	var road := {"kind": "party", "id": "road", "site_id": "atlas:10:10", "strength": 9.0, "token": "p"}
	var easy := {"kind": "settlement", "id": "easy", "site_id": "atlas:10:12", "strength": 2.0}
	var near := {"kind": "settlement", "id": "near", "site_id": "atlas:10:11", "strength": 4.0}
	if not _ok(Bandit.may_raid(raided, 2, strong, 6.0, 8) and Bandit.may_raid(raided, 2, weaker, 6.0, 8) and not Bandit.may_raid(raided, 2, road, 6.0, 8), "hungry: a settlement far stronger is a target, a party of the same strength is not", raided.entries["2"].bandit): return
	if not _ok(str(Bandit.pick_raid(raided, 2, [strong, weaker, road], 6.0, 8).get("id", "")) == "weaker", "hungry: the weakest settlement, though the stronger one is nearer"): return
	if not _ok(str(Bandit.pick_raid(raided, 2, [near, easy], 12.0, 8).get("id", "")) == "easy", "hungry and strong enough for both: still the weakest first"): return
	var calm := _registry()
	if not _ok(not Bandit.may_raid(calm, 2, strong, 6.0, 8) and not Bandit.may_raid(calm, 2, weaker, 6.0, 8) and Bandit.may_raid(calm, 2, near, 6.0, 8), "fed: only a settlement it is 1.2 times as strong as"): return
	if not _ok(str(Bandit.pick_raid(calm, 2, [near, easy], 12.0, 8).get("id", "")) == "near", "fed: the nearest first, as before"): return

	# The registry's own rules for the two fields.
	for wrong: Array in [["hunger", 0], ["hunger", -3], ["hunger", 100001], ["hunger", "x"], ["hunger", 1.5], ["fed_day", -1], ["fed_day", "x"], ["fed_day", 0.5]]:
		var bad := _registry()
		bad.entries["2"].bandit[wrong[0]] = wrong[1]
		if not _ok(not RegionFactionQuery.validate(bad, now).ok, "refused: %s %s" % [str(wrong[0]), str(wrong[1])]): return
	var floats: Dictionary = JSON.parse_string(JSON.stringify(after))
	var back: Dictionary = RegionFactionQuery.bandit_of(floats, 2)
	if not _ok(back.hunger is int and back.fed_day is int and int(back.hunger) == 12 and int(back.fed_day) == 7, "read back from JSON: whole numbers", back): return
	# The 10th day's cooling of every band: one candidate.
	var warm := _registry()
	warm.entries["2"].bandit["heat"] = 40
	warm.entries["3"].bandit["heat"] = 3
	var cooled_both: Dictionary = Bandit.cool_all(warm, [2, 3, 99], 10, now)
	if not _ok(cooled_both.get("ok", false) and cooled_both.cooled == [2, 3] and int(cooled_both.registry.revision) == int(warm.revision) + 1
		and int(RegionFactionQuery.bandit_of(cooled_both.registry, 2).heat) == 35 and int(RegionFactionQuery.bandit_of(cooled_both.registry, 3).heat) == 0
		and int(RegionFactionQuery.bandit_of(warm, 2).heat) == 40 and RegionFactionQuery.validate(cooled_both.registry, now).ok, "two bands cool in one revision; the given registry is as it was", cooled_both): return
	var cold := _registry()
	cold.entries["2"].bandit["heat"] = 0
	cold.entries["3"]["status"] = "extinct"
	cold.entries["3"]["ended_at"] = 1.0
	var none: Dictionary = Bandit.cool_all(cold, [2, 3], 10, now)
	if not _ok(none.get("ok", false) and none.cooled.is_empty() and is_same(none.registry, cold), "a band at heat 0 and an ended band: nothing to cool, no candidate", none): return
	var nine_days: Dictionary = Bandit.cool_all(warm, [2], 9, now)
	if not _ok(nine_days.get("ok", false) and nine_days.cooled.is_empty(), "nine quiet days cool nothing"): return
	print("REGION_BANDIT_FOOD_PASS: ", checks, " checks")
	quit(0)
