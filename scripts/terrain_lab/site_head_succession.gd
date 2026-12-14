extends RefCounted
## Nekki 2026-12-14 (NPC village head vacancy, 「B，沒有首領時用A，但順序改成威望最高者，若相同才比統率，玩家也由一樣的規則才能
## 當上村長」): who takes a vacant settlement head seat.
## - The order: the owner faction's fit people inside the jurisdiction (alive, awake, free and here: Settlement.office_person_ok),
##   the highest prestige first (shown points), equal prestige by the higher leadership (統率), then the lower person id.
## - The faction leader (首領: the registry head of the owner faction, alive and free) appoints. An NPC leader names the first
##   of the order at once. A leader who is the player appoints anyone of the order himself (himself included) from the
##   settlement page.
## - With no leader (none, dead or captive) the first of the order takes the seat when the vacancy reaches its deadline
##   (the vacancy timer, three proven days).
## - The player becomes head only by the same rule: as the leader, or when he is the one the order names. Named, he takes the
##   seat himself (就任空缺首長) before the deadline; at the deadline it passes to the next of the order. A player leader who
##   has not appointed by the deadline leaves it to the order (his own name skipped).
## An NPC seated here runs his duties on the duty AI, as every NPC seat; the player's own seat leaves them to him. An episode
## that holds candidates or ballots of its own keeps the R5 contest (VacancyEpisode.decide). A nation-bound faction's head
## lives in its nation's offices and is not read here: such a faction counts as having no leader.

const Settlement := preload("res://scripts/terrain_lab/site_settlement.gd")
const Take := preload("res://scripts/terrain_lab/site_take_office.gd")
const VacancyEpisode := preload("res://scripts/terrain_lab/site_vacancy_episode.gd")
const Reputation := preload("res://scripts/terrain_lab/person_reputation.gd")
const Runtime := preload("res://scripts/terrain_lab/site_runtime.gd")

## A leader in another Site is read from its saved file once a game day: "faction:leader:day" -> the leader or -1.
static var _leader_memo := {}

## The fit people of the owner faction inside the jurisdiction in the rule's order: [{id, prestige (shown), leadership}].
static func order(lab: Variant) -> Array:
	var settlement: Dictionary = Settlement.record(lab.terrain)
	if settlement.is_empty(): return []
	var controller: Variant = lab.site_controller
	var rows: Array = []
	for identity: Variant in Settlement.faction_members(lab, int(settlement.owner_faction)):
		var id := int(identity)
		if not Settlement.office_person_ok(lab, id): continue
		var person: Dictionary = controller.person_actions._person(id, false)
		if not Settlement.cell_in_jurisdiction(lab.terrain, Vector2i(person.cell)): continue
		rows.append({"id": id, "prestige": Reputation.shown(int(controller.reputation_of(id).prestige)), "leadership": leadership(person.get("body"))})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return before(a, b))
	return rows

static func before(a: Dictionary, b: Dictionary) -> bool:
	if int(a.prestige) != int(b.prestige): return int(a.prestige) > int(b.prestige)
	if int(a.leadership) != int(b.leadership): return int(a.leadership) > int(b.leadership)
	return int(a.id) < int(b.id)

## The leadership (統率) of a person body (a Dictionary or an Object); 0 when absent.
static func leadership(body: Variant) -> int:
	if body == null: return 0
	var abilities: Variant = body.get("command_abilities")
	return int(abilities.get("leadership", 0)) if abilities is Dictionary else 0

## The faction leader who may appoint: the registry head, alive and not held captive; -1 for none.
static func leader_of(lab: Variant, faction: int) -> int:
	var controller: Variant = lab.site_controller
	var slot: Variant = controller.region_slot
	if slot == null: return -1
	var head: Dictionary = RegionPeerage.head_of(slot.control.get("faction_registry", {}), faction)
	if not head.get("ok", false) or head.get("person_ref") == null: return -1
	var leader := int(slot.person_id_of_ref(head.person_ref))
	if leader <= 0: return -1
	var person: Dictionary = controller.person_actions._person(leader, false)
	if not person.is_empty(): return leader if float(person.hp) > 0.0 and not bool(person.captive) else -1
	var key := "%d:%d:%d" % [faction, leader, int(controller.reputation_day())]
	if not _leader_memo.has(key):
		if _leader_memo.size() >= 64: _leader_memo.clear()
		_leader_memo[key] = leader if _alive_elsewhere(slot, leader) else -1
	return int(_leader_memo[key])

## A person of another Site, from its saved file: present there, alive and free. On the road (a travelling party) he counts
## as alive; unknown, as not.
static func _alive_elsewhere(slot: Variant, person_id: int) -> bool:
	var reference: Dictionary = slot.person_reference(person_id)
	if reference.is_empty(): return false
	var resolved: Dictionary = slot.resolve_person_reference(reference)
	if not resolved.get("ok", false) or str(resolved.get("status", "")) != "current": return false
	var location: Variant = resolved.get("location", {})
	if not location is Dictionary or str(location.get("kind", "")) != "site": return true
	var parts := str(location.get("id", "")).rsplit(":", true, 2)
	if parts.size() != 3 or not parts[1].is_valid_int() or not parts[2].is_valid_int(): return false
	var site := Vector2i(int(parts[1]), int(parts[2]))
	var loaded: Dictionary = slot._load_checked(slot.site_path(site), site)
	if not loaded.get("ok", false): return false
	var body: Variant = RegionTravel._body_records(loaded.data.site).get(person_id, {})
	return body is Dictionary and float(body.get("hp", 0.0)) > 0.0 and not bool(body.get("captive", false))

## The person the rule seats now, or -1 to wait. `ranked` as order(); `leader` -1 for none; `controlled` the player;
## `deadline` whether the vacancy reached its deadline.
static func pick(ranked: Array, leader: int, controlled: int, deadline: bool) -> int:
	if ranked.is_empty(): return -1
	var first := int(ranked[0].id)
	if (leader > 0 and leader == controlled) or first == controlled:
		return _first_other(ranked, controlled) if deadline else -1
	return first if leader > 0 or deadline else -1

static func _first_other(ranked: Array, controlled: int) -> int:
	for row: Dictionary in ranked:
		if int(row.id) != controlled: return int(row.id)
	return -1

## The person the rule names for the seat now: the player as the leader (he appoints, himself included), else the first of
## the order; -1 for nobody.
static func named(ranked: Array, leader: int, controlled: int) -> int:
	if leader > 0 and leader == controlled: return controlled
	return int(ranked[0].id) if not ranked.is_empty() else -1

## May `person_id` (the player) take the vacant seat himself? Only when the rule names him.
static func may_take(lab: Variant, person_id: int) -> Dictionary:
	var settlement: Dictionary = Settlement.record(lab.terrain)
	if settlement.is_empty(): return Runtime.fail("NO_TARGET", "尚未建制聚落")
	var ranked := order(lab)
	var leader := leader_of(lab, int(settlement.owner_faction))
	var who := named(ranked, leader, int(lab.controlled_person_id()))
	if who == person_id and person_id > 0: return Runtime.ok()
	var next := "目前沒有合格人選" if who <= 0 else "目前是原人物 #%d" % who
	if leader > 0: return Runtime.fail("NOT_CHOSEN", "首長由勢力首領 #%d 任命，依威望（同分比統率）任命管轄內第一人；%s" % [leader, next])
	return Runtime.fail("NOT_CHOSEN", "勢力沒有首領：由管轄內威望最高者就任（同分比統率）；%s" % next)

## The player as the faction leader appoints `person_id` (anyone of the order, himself included) to the vacant seat.
static func appoint(lab: Variant, requester_id: int, person_id: int) -> Dictionary:
	var peace: Dictionary = Settlement._peace_guard(lab, [requester_id, person_id])
	if not peace.ok: return peace
	var settlement: Dictionary = Settlement.record(lab.terrain)
	if settlement.is_empty() or int(settlement.level) <= 0: return Runtime.fail("NO_TARGET", "尚未建制聚落")
	if requester_id <= 0 or requester_id != int(lab.controlled_person_id()): return Runtime.fail("NO_AUTHORITY")
	if int(SiteOffices.head_position(settlement.offices).holder) > 0: return Runtime.fail("BUSY", "首長在任")
	if leader_of(lab, int(settlement.owner_faction)) != requester_id: return Runtime.fail("NOT_LEADER", "只有勢力首領能任命首長")
	var listed := false
	for row: Dictionary in order(lab): listed = listed or int(row.id) == person_id
	if not listed: return Runtime.fail("NO_TARGET", "須是在管轄內清醒自由的同陣營原人物")
	return _seat(lab, settlement, person_id)

## One commit: the head seat takes the person (any other seat he held is cleared), one revision step, the duty AI on for an
## NPC. The open episode is cancelled as an appointment at the next observation.
static func _seat(lab: Variant, settlement: Dictionary, person_id: int) -> Dictionary:
	var person: Dictionary = lab.site_controller.person_actions._person(person_id, false)
	if person.is_empty(): return Runtime.fail("NO_TARGET", "原人物不在此地")
	var committed: Dictionary = Take.commit_head(settlement.offices, person_id)
	if not committed.ok: return committed
	settlement["offices"] = committed.offices
	settlement.offices.duty_ai = not bool(person.player)
	return Runtime.ok("原人物 #%d 就任「%s」" % [person_id, str(SiteOffices.head_position(settlement.offices).name)], {"person": person_id})

## The duty AI tick on an open settlement episode (after its observation and proven day). Returns the seating result, or ok
## with nothing done.
static func step(lab: Variant, open: Dictionary) -> Dictionary:
	if open.is_empty() or str(open.get("status", "")) != "open" or not open.candidates.is_empty() or not open.ballots.is_empty(): return Runtime.ok()
	var settlement: Dictionary = Settlement.record(lab.terrain)
	if settlement.is_empty() or int(settlement.level) <= 0: return Runtime.ok()
	if int(SiteOffices.head_position(settlement.offices).get("holder", -1)) > 0: return Runtime.ok() # held, its holder only away
	var controlled := int(lab.controlled_person_id())
	var leader := leader_of(lab, int(settlement.owner_faction))
	var deadline := str(open.timer.status) == "deadline_reached"
	var chosen := pick(order(lab), leader, controlled, deadline)
	if chosen <= 0: return Runtime.ok()
	if leader > 0 and leader != controlled: return _seat(lab, settlement, chosen) # the NPC leader appoints
	# The order at the deadline: the episode closes with its one candidate, who takes the seat (no losers).
	var site: Dictionary = lab.terrain.site
	var before: Dictionary = site.vacancy_episodes.duplicate(true)
	var stood: Dictionary = VacancyEpisode.add_candidate(open, chosen)
	if not stood.ok: return stood
	var episodes: Dictionary = before.duplicate(true)
	episodes[str(open.episode_id)] = stood.episode
	site["vacancy_episodes"] = episodes
	var taken: Dictionary = Take.take_settlement_head(lab, chosen, chosen, {"kind": "vacancy_contest", "episode_id": str(open.episode_id)})
	if not taken.ok: site["vacancy_episodes"] = before
	return taken
