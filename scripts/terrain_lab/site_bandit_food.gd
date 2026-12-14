extends RefCounted
## 山賊吃飯 (Nekki 2026-12-01, decision 3A): a band eats its lair's hoard, a ration a head a day. Until now a band was
## never hungry (found by an unattended run as a chief: fifteen days without a meal).
## One settlement for every lair, opened or not: once a game day RegionBanditFormula.day takes the day's rations of the
## people at the lair out of the hoard (`eat` below) and keeps the band's hunger in its table, in hours as SiteSustain
## counts them: +24 a day without food, less for a part ration, -12 a fed day. A hungry band does not rest between raids
## (RegionBandit.raid_rested). At STARVE_HOURS (48 hours of hunger and the 100 hours a starving body lasts) a third of
## the people at the lair, at least one, is lost each day there is still not enough; they are dead in the lair as the
## people lost in a formula raid are (`fallen`, RegionBanditFormula.settle_fallen: soldiers first, the chief last).
## The band's table keeps `hunger` (hours, whole) and `fed_day` (the game day its food is settled through).
## A band's people have no supply ledger of their own: the hoard is their one store, at the lair and away.
## 靠山吃山 (Nekki 2026-12-01 「AB都做」, B): the land around a lair feeds FORAGE_PEOPLE of its people every day (hunting
## and gathering); only the people beyond them eat the hoard. A band no larger never goes hungry; a larger one that runs
## out of food is hungry by the share of its people nothing feeds, and when it starves down to what the land feeds it
## recovers. (Asked because eight of a scenario's fifteen bands, six to eight people, could never beat a village by the
## 1.2 of a raid: with 3A alone they ate their hoard in a week and were all dead around day 15.)
## No class_name on purpose: callers preload it.
const ResidentLife = preload("res://scripts/terrain_lab/site_resident_life.gd")

const STARVE_HOURS := 148
const FORAGE_PEOPLE := 6
## The meals of a lair nobody has opened are written to the registry at the latest every so many days (a write is a save).
const COMMIT_DAYS := 5

static func food(hoard: Dictionary) -> int:
	var total := 0
	for item: String in ResidentLife.FOOD_ORDER: total += maxi(0, int(hoard.get(item, 0)))
	return total

## Takes up to `count` rations out of `hoard` (changed in place), grain first. Returns {item: n} taken.
static func take(hoard: Dictionary, count: int) -> Dictionary:
	var taken := {}
	var need := count
	for item: String in ResidentLife.FOOD_ORDER:
		if need <= 0: break
		var n := mini(need, int(hoard.get(item, 0)))
		if n <= 0: continue
		hoard[item] = int(hoard[item]) - n
		if int(hoard[item]) <= 0: hoard.erase(item)
		taken[item] = n
		need -= n
	return taken

## `days` days of `eaters` people at the lair and `away` people of the band away from it on `hoard`. Pure: {hoard (a
## copy after the meals), hunger (hours, at most STARVE_HOURS), eaten (rations out of the hoard), foraged (rations the
## land gave), lost (people starved at the lair; those left go on eating)}.
## 山賊吃飯 Y (Nekki 2026-12-02 「依建議」): the people away carry no food; the meals they miss on the way they eat out of
## the hoard when they are back. Accounted day by day, as if they ate at home (the account is the same): the land does
## not feed them, a short hoard makes the band hungry by their share too, and being away alone never does. Only people
## at the lair starve to death (they are the ones in the lair's file).
static func eat(hoard: Dictionary, hunger: int, eaters: int, days: int, away: int = 0) -> Dictionary:
	var left: Dictionary = hoard.duplicate()
	var result := {"hoard": left, "hunger": clampi(hunger, 0, STARVE_HOURS), "eaten": 0, "foraged": 0, "lost": 0}
	var mouths := eaters
	var abroad := maxi(0, away)
	for _day: int in range(maxi(0, days)):
		if mouths + abroad <= 0: break
		var foraged := mini(mouths, FORAGE_PEOPLE)
		result.foraged = int(result.foraged) + foraged
		var need := mouths - foraged + abroad
		var eaten := 0
		for n: Variant in take(left, need).values(): eaten += int(n)
		result.eaten = int(result.eaten) + eaten
		if eaten >= need:
			result.hunger = maxi(0, int(result.hunger) - 12)
			continue
		result.hunger = mini(STARVE_HOURS, int(result.hunger) + roundi(24.0 * float(need - eaten) / float(mouths + abroad)))
		if int(result.hunger) >= STARVE_HOURS and mouths > 0:
			var gone := mini(mouths, maxi(1, ceili(float(mouths) / 3.0)))
			result.lost = int(result.lost) + gone
			mouths -= gone
	return result
