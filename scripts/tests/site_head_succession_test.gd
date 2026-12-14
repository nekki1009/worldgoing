extends "res://scripts/tests/site_r5_vacancy_tick_settlement_lab_test.gd"
## Nekki 2026-12-14 (「B，沒有首領時用A，但順序改成威望最高者，若相同才比統率，玩家也由一樣的規則才能當上村長」): who takes a
## vacant settlement head seat (SiteHeadSuccession).
## - The rule table: the order (prestige, then leadership, then the lower id) and the pick for an NPC leader (at once), no
##   leader (at the deadline), the player named (he takes it himself; at the deadline the next of the order) and the player
##   as the leader (he appoints; at the deadline the order without him).
## - A real founded settlement with no faction leader (no Region slot): the keeper of higher prestige is named, the founder's
##   claim is refused, nothing is seated before the deadline and the keeper takes the seat at it (closed episode, one
##   candidate, no loss events, duty AI on). With the founder named he claims the seat himself (duty AI off); when he lets a
##   later vacancy reach its deadline the keeper takes it. The founder, no leader, may not appoint. Save round trip.

const HeadSuccession := preload("res://scripts/terrain_lab/site_head_succession.gd")
const SUCCESSION_SAVE := "res://.godot-temp/site_head_succession/closed.json"

func _row(id: int, prestige: int, leadership: int) -> Dictionary:
	return {"id": id, "prestige": prestige, "leadership": leadership}

func _ids(rows: Array) -> Array:
	return rows.map(func(row: Dictionary) -> int: return int(row.id))

func _table() -> bool:
	var rows: Array = [_row(7, 10, 50), _row(5, 30, 10), _row(9, 30, 40), _row(3, 30, 40)]
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return HeadSuccession.before(a, b))
	if not _r3_check(_ids(rows) == [3, 9, 5, 7], "highest prestige first, equal prestige by leadership, then the lower id", _ids(rows)): return false
	var npc_first: Array = [_row(5, 30, 10), _row(1, 20, 90)]
	var player_first: Array = [_row(1, 40, 0), _row(5, 30, 10)]
	var cases := [
		# [ranked, leader, controlled, deadline, expected pick, label]
		[npc_first, 900, 1, false, 5, "an NPC leader appoints the first of the order at once"],
		[player_first, 900, 1, false, -1, "an NPC leader naming the player waits for him"],
		[player_first, 900, 1, true, 5, "at the deadline the NPC leader's choice passes to the next of the order"],
		[npc_first, -1, 1, false, -1, "with no leader nobody is seated before the deadline"],
		[npc_first, -1, 1, true, 5, "with no leader the first of the order takes it at the deadline"],
		[player_first, -1, 1, false, -1, "with no leader and the player first, he may take it himself"],
		[player_first, -1, 1, true, 5, "at the deadline the player who did not take it is skipped"],
		[npc_first, 1, 1, false, -1, "the player as leader appoints himself; nothing is seated for him"],
		[npc_first, 1, 1, true, 5, "a player leader who has not appointed by the deadline leaves it to the order"],
		[[_row(1, 40, 0)], 1, 1, true, -1, "with only the player in the order the seat waits for him"],
		[[], 900, 1, true, -1, "with nobody fit the seat stays vacant"],
	]
	for row: Array in cases:
		var got: int = HeadSuccession.pick(row[0], int(row[1]), int(row[2]), bool(row[3]))
		if not _r3_check(got == int(row[4]), str(row[5]), [got, row[4]]): return false
	if not _r3_check(HeadSuccession.named(npc_first, 1, 1) == 1 and HeadSuccession.named(player_first, 900, 1) == 1 and HeadSuccession.named(npc_first, -1, 1) == 5, "the rule names the player as leader, else the first of the order"): return false
	return true

func _tick_to_deadline(lab: TerrainLab, founder: int, ref: Dictionary, days: Array) -> void:
	for day: int in days:
		_set_member_proven(lab, founder, ref, day)
		DutyAI.settle_family_vacancy(lab)

func _run() -> void:
	deadline = Time.get_ticks_msec() + 120000
	if not _table(): return
	var data: TerrainData = _building_fixture()
	if not _r3_check(not _r3_failed and data != null, "inherited terrain setup failed"): return
	var lab: TerrainLab = _building_lab(data)
	if not _r3_check(not _r3_failed and lab != null, "inherited lab setup failed"): return
	var controller: SiteController = lab.site_controller
	var founder: int = int(lab.controlled_person_id())
	var keeper: int = int(lab.npc.person_id)
	if not _r3_check(founder > 0 and keeper > 0 and founder != keeper, "two distinct real people"): return
	var today: int = floori(float(int(data.site.minute)) / 1440.0)
	var founded: Dictionary = Settlement.found(lab, founder, _seat_center_cells(data), {"layout_version": 1, "quarter": 0}, Callable(), "席位聚落")
	if not _r3_check(bool(founded.ok), "settlement founded: " + str(founded)): return
	_complete_key(data, str(founded.feature))
	if not _r3_check(not _r3_failed and int(SiteOffices.head_position(data.site.settlement.offices).holder) == founder, "centre complete and the founder seated"): return
	var owner := int(data.site.settlement.owner_faction)
	lab.npc.faction_id = owner
	var settlement_ref: Dictionary = {"kind": "settlement", "site_id": str(data.site.id), "org_id": str(data.site.settlement.settlement_id)}
	var keeper_cell := Vector2i(lab._combat_target(keeper).get("cell", Vector2i(-1, -1)))
	if not _r3_check(Settlement.cell_in_jurisdiction(data, keeper_cell), "the keeper stands inside the jurisdiction", keeper_cell): return
	if not _r3_check(HeadSuccession.leader_of(lab, owner) == -1, "without a Region slot the faction has no leader"): return

	# 1. The keeper has the higher prestige: he is named, the founder may not claim, he takes the seat at the deadline.
	controller.adjust_reputation(keeper, 20.0, 0.0)
	var ranked: Array = HeadSuccession.order(lab)
	if not _r3_check(_ids(ranked) == [keeper, founder], "the order puts the keeper of higher prestige first", ranked): return
	SiteOffices.head_position(data.site.settlement.offices).holder = -1
	var refused: Dictionary = Settlement.claim_head(lab, founder)
	if not _r3_check(str(refused.code) == "NOT_CHOSEN" and int(SiteOffices.head_position(data.site.settlement.offices).holder) == -1, "the founder's claim is refused when the order names the keeper", refused): return
	var take_refused: Dictionary = Take.take_settlement_head(lab, founder, founder, {"kind": "controlled", "seat": "head"})
	if not _r3_check(str(take_refused.code) == "NOT_CHOSEN", "a controlled take is refused the same way", take_refused): return
	var appoint_refused: Dictionary = HeadSuccession.appoint(lab, founder, keeper)
	if not _r3_check(str(appoint_refused.code) == "NOT_LEADER", "without a leader the founder may not appoint", appoint_refused): return
	DutyAI.settle_family_vacancy(lab)
	var open: Dictionary = VacancyEpisode.find_open(data.site.vacancy_episodes, "settlement", str(data.site.id))
	if not _r3_check(not open.is_empty() and int(SiteOffices.head_position(data.site.settlement.offices).holder) == -1, "the tick opens an episode and seats nobody before the deadline", open): return
	var key: String = str(open.episode_id)
	var revision_before: int = int(data.site.settlement.offices.revision)
	_tick_to_deadline(lab, founder, settlement_ref, [today + 1, today + 2])
	if not _r3_check(int(SiteOffices.head_position(data.site.settlement.offices).holder) == -1 and str(data.site.vacancy_episodes[key].status) == "open", "two proven days still seat nobody", data.site.vacancy_episodes[key]): return
	_tick_to_deadline(lab, founder, settlement_ref, [today + 4])
	var closed: Dictionary = data.site.vacancy_episodes[key]
	if not _r3_check(int(SiteOffices.head_position(data.site.settlement.offices).holder) == keeper, "at the deadline the keeper takes the seat", closed): return
	if not _r3_check(str(closed.status) == "closed" and int(closed.winner) == keeper and closed.candidates == [keeper] and closed.ballots.is_empty(), "the episode closes with him as its one candidate", closed): return
	if not _r3_check(bool(data.site.settlement.offices.duty_ai) and int(data.site.settlement.offices.revision) == revision_before + 1, "his duties run on the duty AI; one revision step"): return
	if not _r3_check(not _has_loss(lab, keeper, key) and not _has_loss(lab, founder, key), "nobody gets a vacancy-loss event"): return

	# 2. The founder rises above him: named, he claims the seat himself before any deadline.
	controller.adjust_reputation(founder, 40.0, 0.0)
	if not _r3_check(_ids(HeadSuccession.order(lab)) == [founder, keeper], "the founder now leads the order", HeadSuccession.order(lab)): return
	SiteOffices.head_position(data.site.settlement.offices).holder = -1
	DutyAI.settle_family_vacancy(lab)
	var second: Dictionary = VacancyEpisode.find_open(data.site.vacancy_episodes, "settlement", str(data.site.id))
	if not _r3_check(not second.is_empty() and int(SiteOffices.head_position(data.site.settlement.offices).holder) == -1, "a second episode opens; the keeper is not seated over the named founder", second): return
	var claimed: Dictionary = Settlement.claim_head(lab, founder)
	if not _r3_check(bool(claimed.ok) and int(SiteOffices.head_position(data.site.settlement.offices).holder) == founder and not bool(data.site.settlement.offices.duty_ai), "named, the founder claims the seat; its duties are his", claimed): return
	DutyAI.settle_family_vacancy(lab)
	if not _r3_check(str(data.site.vacancy_episodes[str(second.episode_id)].get("status", "")) == "cancelled", "his seat cancels the episode as an appointment", data.site.vacancy_episodes[str(second.episode_id)]): return

	# 3. He leaves the seat and lets the vacancy reach its deadline: it passes to the keeper, next of the order.
	SiteOffices.head_position(data.site.settlement.offices).holder = -1
	DutyAI.settle_family_vacancy(lab)
	var third: Dictionary = VacancyEpisode.find_open(data.site.vacancy_episodes, "settlement", str(data.site.id))
	if not _r3_check(not third.is_empty(), "a third episode opens", data.site.vacancy_episodes): return
	_tick_to_deadline(lab, founder, settlement_ref, [today + 6, today + 7, today + 8])
	if not _r3_check(int(SiteOffices.head_position(data.site.settlement.offices).holder) == keeper and str(data.site.vacancy_episodes[str(third.episode_id)].status) == "closed", "unclaimed at the deadline, the seat passes to the keeper", data.site.vacancy_episodes[str(third.episode_id)]): return
	if not _r3_check(bool(data.site.settlement.offices.duty_ai), "the keeper's duties run on the duty AI"): return

	var saved: Dictionary = controller.save_to(SUCCESSION_SAVE)
	if not _r3_check(bool(saved.get("ok", false)), "the closed episodes save: %s" % str(saved)): return
	var loaded: Dictionary = Store.load_site(SUCCESSION_SAVE)
	if not _r3_check(bool(loaded.get("ok", false)), "the closed episodes load: %s" % str(loaded.get("message", ""))): return
	if not _r3_check(int(SiteOffices.head_position(loaded.data.site.settlement.offices).holder) == keeper and str(loaded.data.site.vacancy_episodes[key].status) == "closed", "the seat and the closed episodes survive the round trip"): return
	print("SITE HEAD SUCCESSION PASS: the order and pick table; a keeper of higher prestige is named and seated at the deadline (no loss events, duty AI on); the founder's claim is refused until he leads the order, then his own claim seats him; an unclaimed later vacancy passes to the next; no appointment without a leader; save round trip")
	quit(0)
