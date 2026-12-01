extends SceneTree
## 山賊吃飯 (Nekki 2026-12-01, decision 3A), rules only: a band eats its lair's hoard, a ration a head a day.
## - SiteBanditFood.food / take: only food counts, grain first; what is not there is not taken;
## - SiteBanditFood.eat (the day's meals of a lair, opened or not): full days leave no hunger, a part ration adds its
##   share of 24 hours, a fed day takes 12 off; at 148 hours a third of the people, at least one, is lost each day there
##   is still not enough, and those left go on eating; the given hoard is not changed;
## - RegionBandit.fed_all writes several bands' hoard, hunger, fed day and starved people in one candidate that
##   validates; no hunger and an empty hoard drop their keys; unknown and ended bands are passed over;
## - a hungry band does not rest between raids (raid_rested, may_raid);
## - the registry refuses a wrong hunger or fed day, and a registry read back from JSON holds whole numbers.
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

	# A lair nobody has opened, by formula.
	var given := {"grain": 20, "iron": 1}
	var two: Dictionary = BanditFood.eat(given, 0, 8, 2)
	if not _ok(two.hoard == {"grain": 4, "iron": 1} and int(two.hunger) == 0 and int(two.eaten) == 16 and int(two.lost) == 0 and given == {"grain": 20, "iron": 1}, "two full days of eight: 16 eaten, no hunger; the given hoard is not changed", two): return
	var three: Dictionary = BanditFood.eat(given, 0, 8, 3)
	if not _ok(three.hoard == {"iron": 1} and int(three.hunger) == 12 and int(three.eaten) == 20, "a half ration on the third day: 12 hours of hunger", three): return
	var five: Dictionary = BanditFood.eat(given, 0, 8, 5)
	if not _ok(int(five.hunger) == 60 and int(five.lost) == 0, "two days more without food: 60 hours", five): return
	var better: Dictionary = BanditFood.eat({"grain": 100}, 30, 8, 2)
	if not _ok(int(better.hunger) == 6 and better.hoard == {"grain": 84}, "a fed day takes 12 hours off", better): return
	var seven: Dictionary = BanditFood.eat({}, 0, 8, 7)
	if not _ok(BanditFood.STARVE_HOURS == 148 and int(seven.hunger) == 148 and int(seven.lost) == 3, "the seventh day without food: 148 hours, and three of eight are lost", seven): return
	if not _ok(int(BanditFood.eat({}, 0, 8, 6).hunger) == 144 and int(BanditFood.eat({}, 0, 8, 6).lost) == 0, "six days (144 hours) are not yet starvation"): return
	var ten: Dictionary = BanditFood.eat({}, 0, 8, 10)
	if not _ok(int(ten.lost) == 7 and int(ten.hunger) == 148, "three days more: 2, 1 and 1 follow; one is left", ten): return
	var thinned: Dictionary = BanditFood.eat({"grain": 9}, 140, 8, 2)
	if not _ok(int(thinned.lost) == 3 and int(thinned.eaten) == 9 and int(thinned.hunger) == 148 and thinned.hoard.is_empty(), "a fed day takes 12 off first (128), then one ration for eight: 148 hours and three lost", thinned): return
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

	# The registry's own rules for the two fields.
	for wrong: Array in [["hunger", 0], ["hunger", -3], ["hunger", 100001], ["hunger", "x"], ["hunger", 1.5], ["fed_day", -1], ["fed_day", "x"], ["fed_day", 0.5]]:
		var bad := _registry()
		bad.entries["2"].bandit[wrong[0]] = wrong[1]
		if not _ok(not RegionFactionQuery.validate(bad, now).ok, "refused: %s %s" % [str(wrong[0]), str(wrong[1])]): return
	var floats: Dictionary = JSON.parse_string(JSON.stringify(after))
	var back: Dictionary = RegionFactionQuery.bandit_of(floats, 2)
	if not _ok(back.hunger is int and back.fed_day is int and int(back.hunger) == 12 and int(back.fed_day) == 7, "read back from JSON: whole numbers", back): return
	print("REGION_BANDIT_FOOD_PASS: ", checks, " checks")
	quit(0)
