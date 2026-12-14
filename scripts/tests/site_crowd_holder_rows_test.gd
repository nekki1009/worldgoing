extends SceneTree
## A crowd team's dormant holder keeps the roster's rows after people leave and join (2026-12-08).
## Found by the aftercare test: two cadres left their band, and from then on every duty review warned
## "P1d crowd personnel commit refused: INVALID_ROLE". The holder (the dormant TerrainArmy that carries the team's
## offices and commander indices) kept its own array of rows from the bind while the roster's array changed, so a roster
## row index named another person in the holder: the officer list went to the native crowd as the people two rows
## earlier, and the roster's officer_service was overwritten with indices past its rows.
## A new 落草 world. Two cadres leave the player's band for a team of their own, the duty AI's personnel review runs
## (the product's own review_crowd_personnel), the world goes on two game hours, one of the two comes back.
## After each: the holder's rows are the roster's rows, the native officer list is the remaining officers in their
## order, the roster's service indices are inside its rows and name the same people, and the personnel commit is
## accepted. The Site captures for a save at the end.
## Output: SITE_CROWD_HOLDER_ROWS_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const DutyAi = preload("res://scripts/terrain_lab/site_duty_ai.gd")

var checks := 0
var _finished := false
var lab: TerrainLab
var slot: RegionSaveSlot

func _initialize() -> void:
	create_timer(600.0).timeout.connect(func() -> void: _fail("600-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	push_error("SITE_CROWD_HOLDER_ROWS_FAIL: %s %s" % [message, str(detail)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_CROWD_HOLDER_ROWS OK ", checks, ": ", message)
		return true
	return _fail(message, detail)

func _frame() -> bool:
	await process_frame
	if _finished: return false
	lab._process(1.0 / 30.0)
	lab.site_controller.person_actions.settle_after_contacts()
	if not lab.site_controller._original_step_fault.is_empty(): return _fail("a step fault", lab.site_controller._original_step_fault)
	return true

func _now() -> float:
	return float(slot.control.logical_game_seconds)

## The world goes on for `seconds` game seconds; false on a fault or a world that stands.
func _go_on(seconds: float) -> bool:
	var from := _now()
	var moved_at := from
	var still_since := Time.get_ticks_msec()
	for frame: int in range(40000):
		if not await _frame(): return false
		if _now() != moved_at:
			moved_at = _now()
			still_since = Time.get_ticks_msec()
		if Time.get_ticks_msec() - still_since > 60000: return _fail("the world stands", moved_at - from)
		if moved_at - from >= seconds: return true
	return _fail("the world is too slow", _now() - from)

func _team_of(person: int) -> Dictionary:
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

func _people(rows: Array) -> Array:
	var ids: Array = []
	for row: Dictionary in rows: ids.append(int(row.person_id))
	return ids

## The band's team after a review: every fact a stale holder got wrong.
func _band_checks(label: String, team_id: int, holder: Variant, expected_people: Array, expected_officers: Array, exact_officers: bool) -> bool:
	var crowd: Variant = lab.crowd_site
	var roster: Dictionary = crowd.native_roster(team_id)
	var people := _people(roster.units)
	var owner: Variant = crowd.native_owner(team_id)
	var officers: Array = []
	for identity: Variant in crowd.formation_state(int(owner.formation_index)).get("officer_persons", []): officers.append(int(identity))
	if not _ok(people == expected_people and _people(holder.combat_units) == people, label + ": the holder's rows are the roster's rows", [people, _people(holder.combat_units), expected_people]): return false
	var kept: Array = officers.filter(func(identity: int) -> bool: return expected_officers.has(identity))
	var strangers: Array = officers.filter(func(identity: int) -> bool: return not people.has(identity))
	if not _ok(strangers.is_empty() and kept == expected_officers and (not exact_officers or officers == expected_officers),
		label + ": the native officer list is the band's own officers in their order", [officers, expected_officers]): return false
	var service_people: Array = []
	var inside := true
	for index: Variant in roster.get("officer_service", []):
		if int(index) < 0 or int(index) >= roster.units.size(): inside = false
		else: service_people.append(int(roster.units[int(index)].person_id))
	var missing: Array = expected_officers.filter(func(identity: int) -> bool: return not service_people.has(identity))
	if not _ok(inside and missing.is_empty(), label + ": the roster's service indices are inside its rows and name the officers", [roster.get("officer_service"), service_people, expected_officers]): return false
	var posts: Array = crowd.roster_post_holders(team_id).keys()
	var gone: Array = posts.filter(func(identity: Variant) -> bool: return not people.has(int(identity)))
	if not _ok(gone.is_empty(), label + ": every post holder is in the band", [posts, people]): return false
	crowd.project_team_holder(holder)
	var committed: Dictionary = crowd.commit_team_personnel(team_id, holder, crowd.roster_post_holders(team_id))
	return _ok(committed.get("ok", false) == true, label + ": the personnel commit is accepted", committed)

func _run() -> void:
	var start := Vector2i(1170, 13252)
	if not _ok(RegionEntry.request_new_world(start, {}, "隊伍名冊", "", RegionData.DEFAULT_MANIFEST, {"mode": "bandit", "name": "老寨"}), "a 落草 world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	for frame: int in range(6000):
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if not _ok(lab != null, "the new world opens", RegionEntry.menu_message): return
	for frame: int in range(5): await process_frame
	lab.set_process(false) # stepped by _frame alone
	slot = lab.site_controller.region_slot
	lab.simulation_speed = 16.0
	if not await _go_on(300.0): return

	var crowd: Variant = lab.crowd_site
	var player := int(lab.controlled_person_id())
	var band_team: Dictionary = _team_of(player)
	var team_id := int(band_team.get("team_id", -1))
	var band := int(band_team.get("faction", -1))
	var everyone: Array = _people(crowd.native_roster(team_id).get("units", []))
	var cadres: Array = everyone.filter(func(identity: int) -> bool: return identity != player)
	var holder: Variant = crowd.team_holder(team_id)
	if not _ok(cadres.size() >= 4 and holder != null, "the player's band has cadres and a holder", [everyone, holder]): return
	var owner: Variant = crowd.native_owner(team_id)
	var officers: Array = []
	for identity: Variant in crowd.formation_state(int(owner.formation_index)).get("officer_persons", []): officers.append(int(identity))
	if not _ok(officers.has(cadres[0]) and officers.has(cadres[1]) and officers.size() >= 4, "the two who will leave are officers of the band, and others are too", [officers, cadres]): return
	DutyAi.review_crowd_personnel(lab, player)
	if not _band_checks("whole", team_id, holder, everyone, officers, true): return

	# Two cadres leave for a team of their own.
	var own: Dictionary = crowd.detach_to_new_team(int(cadres[0]), band)
	if not _ok(own.get("ok", false) == true and crowd.join_team(int(cadres[1]), int(own.team_id)).get("ok", false) == true, "two cadres leave for a team of their own", own): return
	var remaining: Array = everyone.filter(func(identity: int) -> bool: return identity != int(cadres[0]) and identity != int(cadres[1]))
	var remaining_officers: Array = officers.filter(func(identity: int) -> bool: return remaining.has(identity))
	DutyAi.review_crowd_personnel(lab, player)
	if not _band_checks("two gone", team_id, holder, remaining, remaining_officers, true): return
	if not await _go_on(7200.0): return
	DutyAi.review_crowd_personnel(lab, player)
	if not _band_checks("two game hours on", team_id, holder, remaining, remaining_officers, true): return

	# One comes back: the roster grows by a row at its end.
	var back: Dictionary = crowd.join_team(int(cadres[1]), team_id)
	if not _ok(back.get("ok", false) == true, "one of the two comes back", back): return
	var rejoined: Array = remaining.duplicate()
	rejoined.append(int(cadres[1]))
	DutyAi.review_crowd_personnel(lab, player)
	if not _band_checks("one back", team_id, holder, rejoined, remaining_officers, false): return
	if not await _go_on(1800.0): return
	if not _band_checks("half a game hour on", team_id, holder, rejoined, remaining_officers, false): return
	var captured: Dictionary = lab.site_controller._capture_for_save()
	if not _ok(captured.get("ok", false) == true, "the Site captures for a save", [captured.get("code", ""), captured.get("message", "")]): return

	if not _finished:
		_finished = true
		print("SITE_CROWD_HOLDER_ROWS_PASS checks=", checks)
		TerrainArmy.release_contact_source()
		await process_frame
		quit(0)
