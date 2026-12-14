extends SceneTree
## 戰後收治 (Nekki 2026-12-08, A) and the rescue's game-time count, in a running world at x16.
## Found in a 16-day run: the village head, a team of one, was knocked out by raiders and bled 25 HP a game hour until he
## died, among able people of his own faction; two villagers followed after the next raid. The native rescue is a
## team-mate's work (same formation, in sight, 4 action seconds, which at x16 were 64 game minutes).
## A new 落草 world: two cadres form a team of their own.
## - Both go down, so neither has an able team-mate. With the fighting over and their band's other people able at the
##   Site, both are bandaged about ten game minutes later with nobody's rescue counted, lose only those minutes of blood,
##   and are up again within the game hour a rescue leaves.
## - One goes down again beside the other: his team-mate's own rescue bandages him within game minutes at x16.
## Output: SITE_CROWD_AFTERCARE_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
## crowd.stats(): rescues a team-mate finished (crowd10k_gdext.cpp m_stats).
const STAT_RESCUES := 12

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
	push_error("SITE_CROWD_AFTERCARE_FAIL: %s %s" % [message, str(detail)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_CROWD_AFTERCARE OK ", checks, ": ", message)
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

func _team_of(person: int) -> Dictionary:
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

func _state(person: int) -> Dictionary:
	return lab.crowd_site.soldier_state(int(lab.crowd_site._index_by_id[person]))

func _rescues() -> int:
	return int(lab.crowd_site.crowd.stats()[STAT_RESCUES])

func _knock_out(person: int, hp: float) -> bool:
	return lab.crowd_site.set_soldier_fields(int(lab.crowd_site._index_by_id[person]), {"ko": 14400.0, "hp": hp, "bandaged": 0.0})

func _line(person: int) -> String:
	var state := _state(person)
	return "#%d hp %.2f ko %.0f bandaged %d state %d at (%.1f, %.1f)" % [person, float(state.hp), float(state.ko), int(state.bandaged), int(state.state), float(state.px), float(state.py)]

## The world goes on until `done` says so or `seconds` game seconds have passed; false on a fault or a world that stands.
func _go_on(seconds: float, done: Callable) -> bool:
	var from := _now()
	var moved_at := from
	var still_since := Time.get_ticks_msec()
	for frame: int in range(40000):
		if not await _frame(): return false
		if _now() != moved_at:
			moved_at = _now()
			still_since = Time.get_ticks_msec()
		if Time.get_ticks_msec() - still_since > 60000: return _fail("the world stands", moved_at - from)
		if done.call() or moved_at - from >= seconds: return true
	return _fail("the world is too slow", _now() - from)

func _run() -> void:
	var start := Vector2i(1170, 13252)
	if not _ok(RegionEntry.request_new_world(start, {}, "戰後收治", "", RegionData.DEFAULT_MANIFEST, {"mode": "bandit", "name": "老寨"}), "a 落草 world is requested", RegionEntry.menu_message): return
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
	if not await _go_on(300.0, func() -> bool: return false): return

	var player := int(lab.controlled_person_id())
	var cadres: Array[int] = []
	for person: Variant in _team_of(player).person_ids:
		if int(person) != player: cadres.append(int(person))
	cadres.sort()
	if not _ok(cadres.size() >= 3, "the player's band has cadres", cadres): return
	var band := int(_team_of(player).faction)
	var own: Dictionary = lab.crowd_site.detach_to_new_team(cadres[0], band)
	if not _ok(own.ok and lab.crowd_site.join_team(cadres[1], int(own.team_id)).ok, "two cadres form a team of their own", own): return
	if not await _go_on(120.0, func() -> bool: return false): return
	var pair := _team_of(cadres[0])
	if not _ok(pair.get("person_ids", []).size() == 2 and int(pair.faction) == band and int(_team_of(player).faction) == band and _team_of(player).person_ids.size() >= 2,
		"their team of two and the band's other people are of one faction", [pair.get("person_ids"), pair.get("faction"), _team_of(player).person_ids.size()]): return
	if not _ok(float(lab.terrain.site.get("combat_left", 0.0)) <= 0.0, "nobody fights at the Site"): return

	# Both down: neither has an able team-mate.
	var rescues := _rescues()
	var fell := _now()
	if not _ok(_knock_out(cadres[0], 60.0) and _knock_out(cadres[1], 60.0), "both go down at 60 HP"): return
	if not await _go_on(420.0, func() -> bool: return false): return
	for person: int in [cadres[0], cadres[1]]:
		var waiting := _state(person)
		if not _ok(int(waiting.bandaged) == 0 and float(waiting.ko) > 3600.0 and float(waiting.hp) < 60.0 - 2.4 and float(waiting.hp) > 60.0 - 3.6,
			"seven game minutes on #%d still lies and bleeds at the usual rate" % person, _line(person)): return
	if not await _go_on(360.0, func() -> bool: return int(_state(cadres[0]).bandaged) == 1 and int(_state(cadres[1]).bandaged) == 1): return
	var tended := _now() - fell
	for person: int in [cadres[0], cadres[1]]:
		var state := _state(person)
		if not _ok(int(state.bandaged) == 1 and float(state.ko) <= 3600.0 and float(state.ko) > 0.0 and float(state.hp) >= 60.0 - 5.0,
			"#%d is bandaged, having bled for ten game minutes only" % person, _line(person)): return
	if not _ok(tended >= 600.0 and tended <= 720.0, "about ten game minutes after they fell (%.0f game seconds)" % tended): return
	if not _ok(_rescues() == rescues, "nobody's 4-second rescue is counted", [rescues, _rescues()]): return
	var kept := [float(_state(cadres[0]).hp), float(_state(cadres[1]).hp)]
	if not await _go_on(3700.0, func() -> bool: return float(_state(cadres[0]).ko) <= 0.0 and float(_state(cadres[1]).ko) <= 0.0): return
	for at: int in range(2):
		var state := _state(cadres[at])
		if not _ok(float(state.ko) <= 0.0 and float(state.hp) >= float(kept[at]) - 0.001, "#%d is up again within the hour and bled no more" % cadres[at], _line(cadres[at])): return
	if not _ok(_team_of(cadres[0]).get("team_id", -1) == int(pair.team_id) and _team_of(cadres[1]).get("team_id", -2) == int(pair.team_id), "both still stand in their team"): return

	# One down beside an able team-mate: the team-mate's own rescue, in game minutes at x16.
	# Getting up is 2.2 action seconds whatever the speed: about 35 game minutes at x16. Both must stand first.
	if not await _go_on(2700.0, func() -> bool: return float(_state(cadres[0]).getup) <= 0.0 and float(_state(cadres[1]).getup) <= 0.0 and float(_state(cadres[0]).stun) < 50.0 and float(_state(cadres[1]).stun) < 50.0): return
	if not _ok(float(_state(cadres[0]).getup) <= 0.0 and float(_state(cadres[1]).getup) <= 0.0, "both are on their feet again", [_line(cadres[0]), _line(cadres[1])]): return
	var formation: Dictionary = lab.crowd_site.formation_state(int(lab.crowd_site.person_owner(cadres[0]).formation_index))
	print("SITE_CROWD_AFTERCARE the pair before the second fall: order %d routed %s; %s; %s" % [int(formation.get("order", -1)), str(formation.get("routed")), _line(cadres[0]), _line(cadres[1])])
	rescues = _rescues()
	fell = _now()
	var before := float(_state(cadres[0]).hp)
	if not _ok(_knock_out(cadres[0], before), "one of the two goes down again"): return
	if not await _go_on(1500.0, func() -> bool: return int(_state(cadres[0]).bandaged) == 1): return
	var rescued := _now() - fell
	if not _ok(int(_state(cadres[0]).bandaged) == 1 and _rescues() == rescues + 1, "his team-mate rescued him", [_line(cadres[0]), _line(cadres[1]), rescues, _rescues()]): return
	if not _ok(rescued <= 1200.0 and before - float(_state(cadres[0]).hp) < 9.0, "within game minutes at x16 (%.0f game seconds, %.2f HP)" % [rescued, before - float(_state(cadres[0]).hp)]): return

	if not _finished:
		_finished = true
		print("SITE_CROWD_AFTERCARE_PASS checks=", checks)
		TerrainArmy.release_contact_source()
		await process_frame
		quit(0)
