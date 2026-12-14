extends SceneTree
## A team whose able captain stands out of his formation's reach seats a field captain when it is to leave
## (SiteController.departure_captain, 隊長走散 2026-12-14). The native counts a captain away from his formation absent: the
## team has no commander, takes no order and every departure was refused NO_COMMANDER (found on captain 3's day 320: a
## band's captain and three men walked to the Site's edge after the raid while five held in the village, and the band's
## go_home was refused every quarter of an hour; the village's wounded bled out with nobody bandaging them and the
## lingering raiders fought again). A 落草 world opens as in site_field_captain_test; the captain leads two soldiers in a
## team away from the band's lair. Checks:
## - the captain is put far from his two men: the native keeps him the formal captain but counts no commander, and the
##   team takes no order;
## - in battle nobody is seated and the captain stays the answer (as before);
## - out of battle the follower first by prestige, then by the lower id, becomes an officer and the team's captain; the
##   old captain stays a member of the team (an officer);
## - the native keeps the new captain as the current commander after settling command again;
## - the band's next day sends the whole team home, the old captain with it.
## Output: SITE_STRAYED_CAPTAIN_PASS on success; quit(1) on any failure or the deadline.

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const BanditDay = preload("res://scripts/terrain_lab/site_bandit_day.gd")
const Aftermath = preload("res://scripts/terrain_lab/site_bandit_aftermath.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const JoinFaction = preload("res://scripts/terrain_lab/site_join_faction.gd")
const Grid = preload("res://scripts/region_lab/region_grid.gd")
const START := Vector2i(1170, 13252)

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: _fail("300-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("SITE_STRAYED_CAPTAIN_FAIL: ", message, " ", str(detail).left(1200))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_STRAYED_CAPTAIN OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _team_of(lab: TerrainLab, person: int) -> Dictionary:
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

func _role(lab: TerrainLab, person: int) -> int:
	return int(lab.crowd_site.soldier_state(int(lab.crowd_site._index_by_id.get(person, -1))).get("military_role", -1))

func _run() -> void:
	var requested: bool = RegionEntry.request_new_world(START, {}, "補位世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "bandit", "name": "老寨"})
	if not _check(requested, "a 落草 world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	for _frame: int in range(900):
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if not _check(lab != null, "the new world opens", RegionEntry.menu_message): return
	for _frame: int in range(5): await process_frame
	var controller: SiteController = lab.site_controller
	var slot: RegionSaveSlot = controller.region_slot
	var player := int(lab.controlled_person_id())
	var band := int(_team_of(lab, player).faction)
	var cadres: Array[int] = []
	for person: Variant in _team_of(lab, player).person_ids:
		if int(person) != player: cadres.append(int(person))
	cadres.sort()
	if not _check(cadres.size() >= 5, "the player's band has five cadres", cadres): return
	var now := float(slot.control.logical_game_seconds)
	# The chief stands apart alone (a one-person team is never sent anywhere); the captain leads two followers.
	var chief := cadres[0]
	if not _check(lab.crowd_site.detach_to_new_team(chief, band).ok, "the chief stands apart"): return
	var captain := cadres[1]
	var followers: Array[int] = [cadres[2], cadres[3]]
	var apart: Dictionary = lab.crowd_site.detach_to_new_team(captain, band)
	if not _check(apart.ok, "the captain stands apart in a team of the band", apart): return
	var team_id := int(apart.team_id)
	for person: int in followers:
		if not _check(lab.crowd_site.join_team(person, team_id).ok, "#%d joins the captain" % person): return
	var succeeded: Dictionary = Bandit.succeed(slot.control.faction_registry, band, JoinFaction._world_ref(controller, chief), now)
	if not _check(succeeded.ok and controller._commit_diplomacy(succeeded, "").ok, "a cadre is the band's chief now", succeeded): return
	var raiding: Dictionary = Bandit._with_table(slot.control.faction_registry, band, func(table: Dictionary) -> void: table.raid_ai = true, now)
	if not _check(raiding.ok and controller._commit_diplomacy(raiding, "").ok, "the band's raid AI is on", raiding): return
	var here: Dictionary = slot._coordinate(lab.terrain)
	var lair_site := ""
	for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		var next: Vector2i = here.site + step
		var summary: Dictionary = slot.source.get_site_summary(next.x, next.y)
		if summary.get("ok", false) and str(summary.get("status", "")) in ["land", "mixed"]:
			lair_site = Grid.site_id(str(slot.pin.atlas_id), next)
			break
	var moved: Dictionary = Bandit.move_lair(slot.control.faction_registry, band, lair_site, Vector2i(64, 64), now)
	if not _check(not lair_site.is_empty() and moved.ok and controller._commit_diplomacy(moved, "").ok, "the lair moves to a neighbouring Site", moved): return
	if not _check(Aftermath.away_teams(controller, band).has(team_id), "the captain's team is away from the lair (the player's own is never sent)", Aftermath.away_teams(controller, band)): return

	for _frame: int in range(900):
		var ready := true
		for person: Variant in _team_of(lab, captain).person_ids:
			var owner: Variant = lab.crowd_site.person_owner(int(person))
			if owner == null or not lab.crowd_site._split_exit_ready(owner, int(lab.crowd_site._index_by_id[int(person)])): ready = false
		if ready: break
		await process_frame
	for _frame: int in range(10): await process_frame # the native seats the captain on its next step
	if not _check(controller.team_captain_of_team(team_id) == captain, "the captain leads the team", controller.team_captain_of_team(team_id)): return
	for person: int in followers:
		if not _check(lab.crowd_site.native_set_military_role(person, "soldier").ok and _role(lab, person) == 0, "#%d is a soldier" % person): return

	# The captain walks off: he is put far from his two men (a walkable cell some 30 cells away).
	var formation := int(_team_of(lab, captain).formation)
	var index := int(lab.crowd_site._index_by_id[captain])
	var start: Dictionary = lab.crowd_site.soldier_state(index)
	var here_cell := Vector2i(floori(float(start.px)), floori(float(start.py)))
	var away := Vector2i(-1, -1)
	for reach: int in [30, 26, 34, 22, 38]:
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var cell: Vector2i = here_cell + step * reach
			if lab.terrain.is_walkable(cell):
				away = cell
				break
		if away.x >= 0: break
	if not _check(away.x >= 0, "a walkable cell far from the team", here_cell): return
	if not _check(bool(lab.crowd_site.set_soldier_fields(index, {"px": float(away.x) + 0.5, "py": float(away.y) + 0.5})), "the captain stands far away", away): return
	var absent := false
	for _frame: int in range(240): # the native settles command every 15 steps
		await process_frame
		if not bool(lab.crowd_site.formation_state(formation).get("commander_present", 1)):
			absent = true
			break
	var state: Dictionary = lab.crowd_site.formation_state(formation)
	if not _check(absent and int(state.get("formal_person", -1)) == captain and int(state.get("current_person", -1)) == -1, "the native keeps him the formal captain but counts no commander", state): return
	if not _check(not bool(lab.crowd_site.crowd.get_soldier_presence(index)), "he is not with his formation", lab.crowd_site.soldier_state(index)): return
	var refused: Dictionary = lab.crowd_site.issue_order(team_id, TerrainArmy.CombatOrder.HOLD, Vector2i(-1, -1), -1, "bandit_home")
	if not _check(not refused.get("ok", false), "the team takes no order", refused): return
	# In battle nobody is seated, and the strayed captain stays the answer (as before).
	var combat_before: Variant = lab.terrain.site.get("combat_left", null)
	lab.terrain.site["combat_left"] = 5.0
	var in_battle := controller.departure_captain(team_id)
	if combat_before == null: lab.terrain.site.erase("combat_left")
	else: lab.terrain.site["combat_left"] = combat_before
	if not _check(in_battle == captain and int(lab.crowd_site.formation_state(formation).get("formal_person", -1)) == captain, "in battle nobody is seated", in_battle): return

	# Out of battle: the follower first by prestige, then by the lower id.
	var expected := -1
	var best_prestige := -1
	for person: int in followers:
		if not _check(bool(lab.crowd_site.crowd.get_soldier_presence(int(lab.crowd_site._index_by_id[person]))), "#%d stands with the formation" % person): return
		var prestige := int(controller.reputation_of(person).prestige)
		if expected < 0 or prestige > best_prestige or prestige == best_prestige and person < expected:
			expected = person
			best_prestige = prestige
	var seated := controller.departure_captain(team_id)
	if not _check(seated == expected and controller.team_captain_of_team(team_id) == expected, "#%d is the field captain" % expected, seated): return
	if not _check(_role(lab, expected) == 1, "the field captain is an officer now", _role(lab, expected)): return
	if not _check(int(_team_of(lab, captain).get("team_id", -1)) == team_id and _role(lab, captain) == 1, "the old captain stays a member of the team, an officer", _team_of(lab, captain)): return
	for _frame: int in range(40): await process_frame
	state = lab.crowd_site.formation_state(formation)
	if not _check(int(state.get("formal_person", -1)) == expected and int(state.get("current_person", -1)) == expected, "the native keeps him as the current commander after settling command", state): return
	if not _check(controller.departure_captain(team_id) == expected, "asking again changes nothing"): return

	var day: Dictionary = BanditDay.run(controller, 41)
	var row: Dictionary = {}
	for action: Dictionary in day.actions:
		if int(action.band) == band: row = action
	if not _check(str(row.get("action", "")) == "go_home" and row.ok and int(row.team) == team_id and _team_of(lab, expected).is_empty() and _team_of(lab, captain).is_empty(), "the band's next day sends the whole team home under him, the old captain with it", day): return
	_finished = true
	print("SITE_STRAYED_CAPTAIN_PASS: ", checks, " checks; a team whose captain strayed goes home under a field captain")
	quit(0)
