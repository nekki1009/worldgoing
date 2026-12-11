extends SceneTree
## 平民 C3c on a crowd Site: drafted residents join the defenders' team and go back on release. A world opens with a
## founded faction (the player captains his cadres). Two cadres stand apart as the residents' team (the first is its
## captain), one cadre stands apart as an armed neutral (the danger). A test-only settlement stand-in (never saved)
## makes the player its head. Checks:
## - the player drafts: both residents are soldiers; the one who is not his own team's captain leaves the residents'
##   team for the player's (the defenders') team; the record keeps both team ids and passes the save rules;
## - a drafted member still lying when the danger passes cannot change teams: the release leaves him a drafted soldier
##   with the defenders and releases the other (2026-12-09: turned civilian where he lay, he stayed in a team of soldiers
##   with a house of his own, and that team got no daily rations);
## - once he is up the next release takes him home: a civilian again, back in the residents' team, the record cleared;
## - drafted again, the head's seat then left empty (nobody can decide, OFFICE_PAUSED) and the drafted member in the
##   defenders' team dead: while the danger stays the controller's alarm check keeps them drafted; once it passes the
##   same check releases them without a decider, the dead one is dropped, the record cleared (2026-12-11: a village whose
##   head fell in the raid kept its militia drafted for good; the soldiers' team got no rations and four starved).
## Output: SITE_MILITIA_CROWD_PASS on success; quit(1) on any failure or the deadline. `--patch=<res script>|<file>` for
## the red run (.godot-temp/probe/old/site_militia_release_role_first.gd.txt fails the lying-member check; the
## 2026-12-11 parent's site_militia.gd and site_controller.gd fail the unattended release).

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const Militia = preload("res://scripts/terrain_lab/site_militia.gd")
const START := Vector2i(1170, 13252)

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void: _fail("300-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("SITE_MILITIA_CROWD_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_MILITIA_CROWD OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _team_of(lab: TerrainLab, person: int) -> Dictionary:
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

func _role(controller: SiteController, identity: int) -> String:
	return Militia._role(controller.person_actions._person(identity, false))

func _run() -> void:
	# `--patch=<res script>|<file>` (the red run): the script's source is replaced before the world opens.
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("SITE_MILITIA_CROWD patched %s with %s" % [pair[0], pair[1]])
	if not _check(RegionEntry.request_new_world(START, {}, "鄉勇群眾世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "found", "name": "甲國"}), "a world is requested", RegionEntry.menu_message): return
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
	var player := int(lab.controlled_person_id())
	var defenders: Dictionary = _team_of(lab, player)
	var own := int(defenders.faction)
	var cadres: Array[int] = []
	for person: Variant in defenders.person_ids:
		if int(person) != player: cadres.append(int(person))
	cadres.sort()
	if not _check(cadres.size() >= 3, "the player has three cadres", cadres): return
	var first := cadres[0]
	var second := cadres[1]
	var raider := cadres[2]
	var apart: Dictionary = lab.crowd_site.detach_to_new_team(first, own)
	if not _check(apart.ok, "the first resident stands apart", apart): return
	var moved: Dictionary = lab.crowd_site.join_team(second, int(apart.team_id))
	if not _check(moved.ok and lab.crowd_site.join_team(player, int(apart.team_id)).get("code", "") == "CAPTAIN_REQUIRED", "the second resident moves straight across to him; a formal captain cannot", moved): return
	var home := int(apart.team_id)
	if not _check(lab.crowd_site.native_set_military_role(first, "civilian").ok and lab.crowd_site.native_set_military_role(second, "civilian").ok, "both are civilians"): return
	if not _check(lab.crowd_site.detach_to_new_team(raider, RegionFactionQuery.NEUTRAL_FACTION_ID).ok, "an armed neutral stands on the Site"): return
	lab.terrain.site["settlement"] = {"version": 1, "settlement_id": "militia_village", "center_id": "c", "level": 2, "name": "測試村", "owner_faction": own,
		"offices": SiteOffices.default_offices("settlement", player, false), "fall_record": SiteSettlement.empty_fall_record()}
	lab.terrain.site["housing"] = {str(first): {"version": 1, "house_id": "h1", "cell": 0}, str(second): {"version": 1, "house_id": "h1", "cell": 1}}

	var drafted: Dictionary = Militia.draft(lab, player)
	if not _check(drafted.ok and _role(controller, first) == "soldier" and _role(controller, second) == "soldier", "the player drafts both residents", drafted): return
	var record: Dictionary = lab.terrain.site.get(Militia.SECTION, {})
	if not _check(int(_team_of(lab, second).team_id) == int(defenders.team_id) and int(_team_of(lab, first).team_id) == home, "the drafted member joins the defenders; the residents' own captain stays", [_team_of(lab, second), _team_of(lab, first)]): return
	if not _check(int(record.get("home", -1)) == home and int(record.get("into", -1)) == int(defenders.team_id) and Militia.validate(lab.terrain.site).ok, "the record keeps both teams and passes the save rules", record): return

	var lying := int(lab.crowd_site._index_by_id[second])
	if not _check(lab.crowd_site.set_soldier_fields(lying, {"ko": 14400.0, "hp": 80.0, "bandaged": 0.0}), "the drafted member is knocked out"): return
	if not _check(lab.crowd_site.native_set_military_role(raider, "civilian").ok, "the danger passes"): return
	var early: Dictionary = Militia.release(lab, player)
	var kept: Array = lab.terrain.site.get(Militia.SECTION, {}).get("drafted", [])
	if not _check(early.ok and _role(controller, first) == "civilian" and _role(controller, second) == "soldier" and int(_team_of(lab, second).team_id) == int(defenders.team_id) and kept.size() == 1 and int(kept[0]) == second and Militia.validate(lab.terrain.site).ok, "the lying member stays a drafted soldier with the defenders; the other is released", [early, _team_of(lab, second), lab.terrain.site.get(Militia.SECTION)]): return
	if not _check(lab.crowd_site.set_soldier_fields(lying, {"ko": 0.0}), "he gets up"): return
	var released: Dictionary = Militia.release(lab, player)
	if not _check(released.ok and _role(controller, first) == "civilian" and _role(controller, second) == "civilian" and int(_team_of(lab, second).team_id) == home and not lab.terrain.site.has(Militia.SECTION), "released once up: a civilian again, back in the residents' team, the record cleared", [released, _team_of(lab, second)]): return

	# Drafted again; then nobody can decide and the moved member dies.
	if not _check(lab.crowd_site.native_set_military_role(raider, "soldier").ok, "the danger is back"): return
	var again: Dictionary = Militia.draft(lab, player)
	if not _check(again.ok and int(_team_of(lab, second).team_id) == int(defenders.team_id) and _role(controller, first) == "soldier", "drafted again", again): return
	SiteOffices.head_position(lab.terrain.site.settlement.offices)["holder"] = -1
	var nobody: Dictionary = Militia.authority(lab, -1)
	if not _check(not nobody.ok and str(nobody.get("code", "")) == "OFFICE_PAUSED", "with the head's seat empty nobody can decide", nobody): return
	if not _check(lab.crowd_site.set_soldier_fields(int(lab.crowd_site._index_by_id[second]), {"hp": 0.0, "ko": 0.0}) and float(controller.person_actions._person(second, false).hp) <= 0.0, "the drafted member in the defenders' team dies"): return
	controller._militia_auto(false)
	if not _check(lab.terrain.site.has(Militia.SECTION) and _role(controller, first) == "soldier", "while the danger stays they stay drafted", lab.terrain.site.get(Militia.SECTION)): return
	if not _check(lab.crowd_site.native_set_military_role(raider, "civilian").ok, "the danger passes again"): return
	SiteOffices.head_position(lab.terrain.site.settlement.offices)["holder"] = player
	controller._militia_auto(false)
	if not _check(lab.terrain.site.has(Militia.SECTION) and _role(controller, first) == "soldier", "with a decider (the controlled head) the alarm check leaves the release to him", lab.terrain.site.get(Militia.SECTION)): return
	SiteOffices.head_position(lab.terrain.site.settlement.offices)["holder"] = -1
	controller._militia_auto(false)
	if not _check(not lab.terrain.site.has(Militia.SECTION) and _role(controller, first) == "civilian" and int(_team_of(lab, first).team_id) == home, "the alarm check releases them without a decider; the dead one is dropped", [lab.terrain.site.get(Militia.SECTION), _role(controller, first)]): return
	lab.terrain.site.erase("settlement")
	lab.terrain.site.erase("housing")
	_finished = true
	print("SITE_MILITIA_CROWD_PASS: ", checks, " checks; drafted residents join the defenders and go back, a lying one once he is up, all without a decider once the alarm is over")
	quit(0)
