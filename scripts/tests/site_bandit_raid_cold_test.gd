extends SceneTree
## A band really raids a settlement on a Site nobody watches (O2, 2026-11-24). A small generated scenario world (6
## settlements, 3 bands, 1 town) opens on its empty start Site; the player's team and the five cadres stand with the band
## of the lowest id and the cadres are sent as a raid to the nearest settlement without a garrison (the band dispatch that
## a far raid uses, site_bandit_far_raid.gd). Checks:
## - the raid travels, enters the settlement's Site and that Site's owner binds;
## - it engages the residents, the battle closes, and either the band takes the stock into its hoard, or (more than half
##   of the raiders down first: SiteBanditRaidField breaks off with nothing) the band's people leave the Site for home
##   and its hoard is unchanged. Five raiders against two soldiers and ten residents win most fights, not all (2026-12-02:
##   3 of 10 runs lost); either outcome is a correct far raid. Which one is printed.
## - 解圍 (2026-12-09): while the raid stood there the Region's books held an open siege of the village; once nobody
##   of the band is left on its Site alive and free (gone, dead or held; a knocked out raider still lies there) the
##   siege is finished and no battle keeps the Site from the idle release.
## - the lift holds (2026-12-09): for the next game quarter of an hour no siege of the village opens again and no new
##   siege record of it is written, while the raid's arrival is still on record.
## `-- --raiders-fall`: once the Region holds the siege, every raider on the village's Site falls there, knocked out and
## bleeding to death (a band that died in the village it raided: the bodies stay, its arrival stays on record). The run
## then checks the lift and that it holds, and passes without the plunder outcome.
## Prints what stands there every two game hours; when the battle ends in neither it prints SITE_BANDIT_RAID_COLD_OBSERVED
## and quit(1). `-- --patch=<res script>|<file>` runs that script with the source of <file> (to show a check failing on
## the code as it was); nothing is written.
## Output: SITE_BANDIT_RAID_COLD_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const Generator = preload("res://scripts/scenarios/demo_a_generator.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const Attacked = preload("res://scripts/terrain_lab/site_bandit_attacked.gd")
const Settlement = preload("res://scripts/terrain_lab/site_settlement.gd")
const Aftermath = preload("res://scripts/terrain_lab/site_bandit_aftermath.gd")
const BanditFormula = preload("res://scripts/region_lab/region_bandit_formula.gd")

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(3300.0).timeout.connect(func() -> void: _fail("3300-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	push_error("SITE_BANDIT_RAID_COLD_FAIL: %s %s" % [message, str(detail)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_BANDIT_RAID_COLD OK ", checks, ": ", message)
		return true
	return _fail(message, detail)

func _team_of(lab: TerrainLab, person: int) -> Dictionary:
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

## What stands on the target Site: people by faction, orders, places and the battle.
func _field_report(field: Variant) -> Dictionary:
	var report := {"bound": field != null and is_instance_valid(field)}
	if not report.bound or field.crowd_site == null or not field.crowd_site.active: return report
	var rows: Array = []
	for team: Dictionary in field.crowd_site.teams:
		var alive := 0
		var at: Array = []
		for person: Variant in team.get("person_ids", []):
			var body: Dictionary = field.crowd_site.combat_target(int(person))
			if body.is_empty() or float(body.get("hp", 0.0)) <= 0.0: continue
			alive += 1
			if at.is_empty(): at = [body.cell.x, body.cell.y]
		rows.append({"faction": int(team.get("faction", -1)), "alive": alive, "people": team.get("person_ids", []).size(), "first_at": at, "order": field.crowd_site.formation_state(int(team.formation)).get("order"), "departed": bool(team.get("departed", false))})
	report["teams"] = rows
	report["battle_open"] = field.crowd_site.battle.open
	report["participants"] = field.crowd_site.battle.participants.size()
	report["combat_left"] = float(field.terrain.site.get("combat_left", 0.0))
	report["grain"] = int(Aftermath.stock_of(field.terrain.site, int(Settlement.record(field.terrain).get("owner_faction", -1))).get("grain", 0))
	report["owner"] = int(Settlement.record(field.terrain).get("owner_faction", -1))
	return report

## The Region's battles of `site` that are not finished (ids).
func _open_battles(slot: RegionSaveSlot, site: String) -> Array:
	var found: Array = []
	for id: String in slot.region_registry().battles:
		var battle: Dictionary = slot.region_registry().battles[id]
		if str(battle.get("site_id", "")) == site and str(battle.get("phase", "")) != "finished": found.append("%s %s" % [id, str(battle.get("phase", ""))])
	return found

## How many of the band's people are on the target Site alive and not held (on their feet or knocked out).
func _fit_raiders(field: Variant, band: int) -> int:
	if field == null or not is_instance_valid(field) or field.crowd_site == null or not field.crowd_site.active: return 0
	var fit := 0
	for team: Dictionary in field.crowd_site.teams:
		if int(team.get("faction", -1)) != band or bool(team.get("departed", false)): continue
		for person: Variant in team.get("person_ids", []):
			var raider: Dictionary = field.site_controller.person_actions._person(int(person), false)
			if not raider.is_empty() and float(raider.hp) > 0.0 and not bool(raider.captive) and raider.body.get("site_exited") != true and raider.body.get("departed") != true: fit += 1
	return fit

## Every raider on the target falls there: knocked out, unbandaged and a breath from death, so he bleeds to death where he
## lies. Returns how many fell.
func _raiders_fall(field: Variant, band: int) -> int:
	var fell := 0
	for team: Dictionary in field.crowd_site.teams:
		if int(team.get("faction", -1)) != band or bool(team.get("departed", false)): continue
		for person: Variant in team.get("person_ids", []):
			var index := int(field.crowd_site._index_by_id.get(int(person), -1))
			if index >= 0 and field.crowd_site.set_soldier_fields(index, {"hp": 0.02, "ko": 14400.0, "bandaged": 0.0}): fell += 1
	return fell

## The siege records of a Site, finished or not.
func _siege_records(slot: RegionSaveSlot, site: String) -> int:
	var count := 0
	for battle: Dictionary in slot.region_registry().battles.values():
		if str(battle.get("site_id", "")) == site and str(battle.get("kind", "")) == "siege": count += 1
	return count

func _run() -> void:
	var fall := "--raiders-fall" in OS.get_cmdline_user_args()
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _ok(patched != null and not candidate.is_empty(), "the patch is read: %s" % argument): return
		patched.source_code = candidate
		if not _ok(patched.reload(true) == OK, "the patched script compiles"): return
	var folder := "user://raid_cold_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if not _ok(DirAccess.make_dir_recursive_absolute(folder.path_join("demo_a")) == OK, "scratch folder"): return
	var natural := RegionData.new()
	if not _ok(bool(natural.load_manifest(RegionData.DEFAULT_MANIFEST).ok), "the Taiwan source loads"): return
	var built: Dictionary = Generator.generate(natural, folder.path_join("demo_a"), "demo_a.json", 6, 3, 1, 20261122)
	if not _ok(built.get("ok", false), "the generator builds a small world", built): return
	if not _ok(RegionEntry.request_new_world(built.start, {}, "劫掠全程", "", str(built.path)), "a new world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	var open_deadline := Time.get_ticks_msec() + 1200000 # by the clock: beside another run the birth takes more frames
	while Time.get_ticks_msec() < open_deadline:
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if not _ok(lab != null, "the world is born and opens"): return
	for _frame: int in range(5): await process_frame
	var controller: SiteController = lab.site_controller
	var slot: RegionSaveSlot = controller.region_slot
	var here := str(lab.terrain.site.id)
	var player := int(lab.controlled_person_id())
	var cadres: Array = []
	for person: Variant in _team_of(lab, player).get("person_ids", []):
		if int(person) != player: cadres.append(int(person))
	cadres.sort()
	if not _ok(cadres.size() >= 5, "the player has five cadres", cadres): return
	# The band and the settlement it raids: the nearest settlement Site whose owner keeps no garrison there.
	var registry: Dictionary = slot.control.faction_registry
	var band := -1
	for key: Variant in registry.entries:
		var entry: Dictionary = registry.entries[key]
		if entry.get("status") == "active" and RegionFactionQuery.is_bandit(registry, int(entry.faction_id)) and (band < 0 or int(entry.faction_id) < band): band = int(entry.faction_id)
	var target := ""
	var stock_before := -1
	for site: Variant in slot._marker.sites:
		var parts: PackedStringArray = str(site).split(":")
		if parts.size() != 2: continue
		var at := Vector2i(int(parts[0]), int(parts[1]))
		var id := "%s:%d:%d" % [str(slot.pin.atlas_id), at.x, at.y]
		if id == here: continue
		var loaded: Dictionary = slot._load_checked(slot.folder.path_join(str(slot._marker.sites[site].path)), at)
		if not loaded.ok: continue
		var found: Dictionary = Settlement.record(loaded.data)
		if found.is_empty() or not found.has("owner_faction") or int(found.owner_faction) == band: continue
		var soldiers := 0
		for army: Variant in loaded.data.site.get("armies", []):
			if not army is Dictionary or int(army.get("faction_id", -1)) != int(found.owner_faction): continue
			for unit: Variant in army.get("units", []):
				if unit is Dictionary and str(unit.get("military_role", "")) != "civilian": soldiers += 1
		if soldiers >= 10: continue # a market town's garrison
		if target.is_empty() or Bandit.site_distance(here, id) < Bandit.site_distance(here, target):
			target = id
			stock_before = int(Aftermath.stock_of(loaded.data.site, int(found.owner_faction)).get("grain", 0))
	if not _ok(band > 0 and not target.is_empty() and Bandit.site_distance(here, target) >= 1, "band %d will raid %s, %d Sites away; its stock holds %d grain" % [band, target, Bandit.site_distance(here, target), stock_before]): return
	var parts_at: PackedStringArray = target.split(":")
	var goal := Vector2i(int(parts_at[parts_at.size() - 2]), int(parts_at[parts_at.size() - 1]))
	# The player's team and the raid stand with the band (a band team beside another faction would fight).
	var relabeled: Dictionary = lab.relabel_team_faction(int(_team_of(lab, player).team_id), band)
	if not _ok(relabeled.ok and controller._commit_diplomacy({"ok": true, "registry": slot.control.faction_registry}, "").ok, "the player's team stands with the band", relabeled): return
	var apart: Dictionary = lab.crowd_site.detach_to_new_team(int(cadres[0]), band)
	if not _ok(apart.ok, "#%d stands apart as the band's" % int(cadres[0]), apart): return
	var raid_team := int(apart.team_id)
	for person: Variant in cadres.slice(1, 5):
		if not _ok(lab.crowd_site.join_team(int(person), raid_team, true).ok, "#%d joins the raid" % int(person)): return
	if not _ok(lab.crowd_site.hand_over_captain(raid_team, int(cadres[0])).ok, "#%d leads the raid" % int(cadres[0])): return
	if not _ok(controller._commit_diplomacy({"ok": true, "registry": slot.control.faction_registry}, "").ok, "the raid is saved"): return
	for _frame: int in range(300): await process_frame
	var here_at: Dictionary = slot._coordinate(lab.terrain)
	var dispatched: Dictionary = {}
	var token := "band_raid_test"
	for attempt: int in range(31):
		var captain := int(controller.team_captain_of_team(raid_team))
		var body: Dictionary = lab.crowd_site.combat_target(captain) if captain > 0 else {}
		if not body.is_empty():
			var component: int = RegionTravelSite.start_component(slot, here_at.site, body.cell, lab.terrain)
			dispatched = slot.prepare_npc_region_dispatch(lab, "captain:band", raid_team, goal, component, [], token)
			if dispatched.get("ok", false): dispatched = slot.commit_npc_region_dispatch(dispatched)
			if dispatched.get("ok", false): break
		for _frame: int in range(60): await process_frame
	if not _ok(dispatched.get("ok", false), "the raid of five leaves for %s" % target, dispatched): return
	Attacked.note_raid(controller, band, target, int(float(slot.control.logical_game_seconds) / Bandit.DAY))
	# 山賊吃飯 Y: the band's people away from its lair, counted for its meals: the five on the road and the band's people
	# still standing here.
	var band_here := 0
	for team: Dictionary in lab.crowd_site.teams:
		if bool(team.get("departed", false)) or int(team.get("faction", -1)) != band: continue
		for member: Variant in team.get("person_ids", []):
			if float(lab.crowd_site.combat_target(int(member)).get("hp", 0.0)) > 0.0: band_here += 1
	var away_now: Dictionary = BanditFormula.away_by_band(slot, slot.control.faction_registry)
	if not _ok(int(away_now.get(band, -1)) == band_here + 5, "the band's people away are counted for its meals: %d here and 5 on the road" % band_here, away_now): return
	var hoard_before := int(RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("hoard", {}).get("grain", 0))

	lab.simulation_speed = 4.0
	var started_clock := float(slot.control.logical_game_seconds)
	var entered := false
	for frame: int in range(120000):
		await process_frame
		if _finished: return
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			_fail("a frame fault on the way", controller._original_step_fault)
			return
		if str(slot.region_registry().parties.get(token, {}).get("phase", "")) == "entered":
			entered = true
			break
	if not _ok(entered, "the raid entered the settlement's Site after %.1f game hours" % ((float(slot.control.logical_game_seconds) - started_clock) / 3600.0)): return
	var field: Variant = null
	var arrived_clock := float(slot.control.logical_game_seconds)
	var next_report := 0.0
	var fought := false
	var broke_off := false
	var besieged: Array = [] # the open battles of the target seen while the raid stood there
	var beat := Time.get_ticks_msec()
	for frame: int in range(60000):
		await process_frame
		if _finished: return
		if Time.get_ticks_msec() - beat > 20000: # real time: a standing clock shows
			beat = Time.get_ticks_msec()
			print("SITE_BANDIT_RAID_COLD BEAT %d s frame %d clock %.3f h owners %s replay '%s' events %d" % [beat / 1000, frame, (float(slot.control.logical_game_seconds) - arrived_clock) / 3600.0, str(slot._region_original_labs.keys()), lab._cold_replay_id, slot.pending_region_events().size()])
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			_fail("a frame fault during the raid", controller._original_step_fault)
			return
		field = slot._region_original_labs.get(target)
		var hours := (float(slot.control.logical_game_seconds) - arrived_clock) / 3600.0
		if hours >= next_report:
			next_report += 2.0
			print("SITE_BANDIT_RAID_COLD RAID hours=%.1f %s" % [hours, JSON.stringify(_field_report(field)).left(1500)])
		var active: bool = field != null and is_instance_valid(field) and field.crowd_site != null and field.crowd_site.active
		if active and field.crowd_site.battle.open: fought = true
		if besieged.is_empty(): besieged = _open_battles(slot, target)
		# --raiders-fall: once the Region holds the siege, the band falls in the village and bleeds to death there.
		if fall and active and not besieged.is_empty():
			if not _ok(_raiders_fall(field, band) > 0, "the raiders in the village fall there, knocked out and bleeding to death"): return
			break
		if fought and active and not field.crowd_site.battle.open and field.site_controller.battle_effects_due.is_empty() and int(RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("hoard", {}).get("grain", 0)) != hoard_before: break
		# The band lost: none of its people stands there any more (they broke off and left for home).
		if fought and active and not field.crowd_site.battle.open:
			var seen := 0
			var standing := 0
			for team: Dictionary in field.crowd_site.teams:
				if int(team.get("faction", -1)) != band: continue
				seen += 1
				if not bool(team.get("departed", false)): standing += 1
			if seen > 0 and standing == 0:
				broke_off = true
				break
		if hours >= 12.0: break
	# 解圍: the world goes on until nobody of the band is left on the target alive and free; the siege must then be over.
	var lifted := false
	var lift_clock := float(slot.control.logical_game_seconds)
	var gone_frames := 0
	var lift_records := _siege_records(slot, target)
	for frame: int in range(60000):
		field = slot._region_original_labs.get(target)
		if _siege_records(slot, target) != lift_records: break # a new siege of the village opened (checked below)
		if _fit_raiders(field, band) == 0:
			gone_frames += 1
			if _open_battles(slot, target).is_empty():
				lifted = true
				break
			# The band left long ago and the village is still besieged. A band that fell there is lifted at the next
			# region point after the last of it died: a game minute is up to 450 frames here.
			if gone_frames > (2400 if fall else 400): break
		else: gone_frames = 0
		if (float(slot.control.logical_game_seconds) - lift_clock) / 3600.0 >= 12.0: break
		await process_frame
		if _finished: return
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			_fail("a frame fault after the raid", controller._original_step_fault)
			return
	print("SITE_BANDIT_RAID_COLD SIEGE seen %s; %.1f game hours later raiders left there %d, open %s, release block '%s'" % [str(besieged), (float(slot.control.logical_game_seconds) - lift_clock) / 3600.0, _fit_raiders(field, band), str(_open_battles(slot, target)), slot.idle_release_block(target)])
	if not _ok(not besieged.is_empty(), "while the raid stood there the Region held an open siege of the village", besieged): return
	if not _ok(_siege_records(slot, target) == lift_records, "no new siege of the village is opened while it is lifted", [lift_records, _siege_records(slot, target), _open_battles(slot, target)]): return
	if not _ok(lifted, "with no raider left there alive and free the village is no longer besieged", [_fit_raiders(field, band), _open_battles(slot, target)]): return
	if not _ok(slot.idle_release_block(target) != "REGION_BATTLE", "no battle keeps the village's Site from the idle release", slot.idle_release_block(target)): return
	# The lift holds: the next game quarter of an hour opens no siege of the village again and writes no new siege record.
	var records := _siege_records(slot, target)
	var hold_clock := float(slot.control.logical_game_seconds)
	var reopened: Array = []
	for frame: int in range(12000):
		if float(slot.control.logical_game_seconds) - hold_clock >= 900.0: break
		await process_frame
		if _finished: return
		lab._process(1.0 / 30.0)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			_fail("a frame fault after the lift", controller._original_step_fault)
			return
		reopened = _open_battles(slot, target)
		if not reopened.is_empty() or _siege_records(slot, target) != records: break
	var held := float(slot.control.logical_game_seconds) - hold_clock
	if not _ok(reopened.is_empty() and _siege_records(slot, target) == records, "%.0f game seconds after the lift the village is not besieged again and keeps %d siege records" % [held, records], [reopened, _siege_records(slot, target)]): return
	if not _ok(held >= 300.0, "the lift is watched for at least five game minutes (%.0f s)" % held): return
	var final_report := _field_report(field)
	var hoard_after := int(RegionFactionQuery.bandit_of(slot.control.faction_registry, band).get("hoard", {}).get("grain", 0))
	print("SITE_BANDIT_RAID_COLD FINAL fought=%s hoard %d -> %d stock %d -> %d %s" % [str(fought), hoard_before, hoard_after, stock_before, int(final_report.get("grain", -1)), JSON.stringify(final_report).left(1500)])
	TerrainArmy.release_contact_source()
	await process_frame
	_finished = true
	if fall:
		print("SITE_BANDIT_RAID_COLD_PASS: ", checks, " checks; the band fell in the village, the siege was lifted and stays lifted")
		quit(0)
		return
	if broke_off and hoard_after == hoard_before:
		print("SITE_BANDIT_RAID_COLD_PASS: ", checks, " checks; the band lost, broke off and left for home with nothing")
		quit(0)
		return
	if hoard_after <= hoard_before:
		print("SITE_BANDIT_RAID_COLD_OBSERVED: the raid did not plunder")
		quit(1)
		return
	print("SITE_BANDIT_RAID_COLD_PASS: ", checks, " checks; the band plundered")
	quit(0)
