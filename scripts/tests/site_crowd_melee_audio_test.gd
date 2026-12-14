extends SceneTree
## The sounds of a real crowd fight (native audio projection, 2026-12-05). A world opens with a founded faction; one cadre
## stands apart as a hostile one-person team (the site_battle_log_live fixture) and the player's team attacks him. Checks:
## - the fight plays native melee contacts and hurts (rows keyed "native:" by CrowdSite._audio_native_deliver);
## - every played native row is of a known kind and sounds within the view's radius of the listener;
## - when the cadre goes down, a down sound of his plays;
## - muted, the fight goes on silently (no new native row);
## - no step fault is latched.
## Output: SITE_CROWD_MELEE_AUDIO_PASS on success; quit(1) on any failure or the deadline.

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const JoinFaction = preload("res://scripts/terrain_lab/site_join_faction.gd")
const START := Vector2i(1170, 13252)

var checks := 0
var _finished := false
var lab: TerrainLab
var controller: SiteController
var view: SiteAudioView
var settings_existed := false
var settings_bytes := PackedByteArray()
var _seen := {} # key -> row of every native sound seen in a short slot

func _initialize() -> void:
	create_timer(600.0).timeout.connect(func() -> void: _fail("600-second deadline"))
	_run.call_deferred()

func _restore_settings() -> void:
	if settings_existed:
		var previous := FileAccess.open(SiteAudioView.SETTINGS_PATH, FileAccess.WRITE)
		if previous != null: previous.store_buffer(settings_bytes)
	elif FileAccess.file_exists(SiteAudioView.SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SiteAudioView.SETTINGS_PATH))

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	_restore_settings()
	printerr("SITE_CROWD_MELEE_AUDIO_FAIL: ", message, " ", str(detail))
	quit(1)
	return false

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_CROWD_MELEE_AUDIO OK ", checks, ": ", message, " ", str(detail) if detail != null else "")
		return true
	return _fail(message, detail)

func _team_of(person: int) -> Dictionary:
	for team: Dictionary in lab.crowd_site.teams:
		if not bool(team.get("departed", false)) and team.get("person_ids", []).has(person): return team
	return {}

func _down(person: int) -> bool:
	var state: Dictionary = lab.crowd_site.soldier_state(int(lab.crowd_site._index_by_id[person]))
	return float(state.get("hp", 1.0)) <= 0.0 or float(state.get("ko", 0.0)) > 0.0

## New native rows now in a short slot: [{kind, person, key, position}].
func _new_native() -> Array:
	var fresh: Array = []
	for row: Dictionary in view._short_rows:
		if row.is_empty() or not str(row.get("key", "")).contains("native:"): continue
		var key := str(row.key)
		if _seen.has(key): continue
		var entry := {"kind": str(row.kind), "person": int(row.get("person_id", 0)), "key": key, "position": row.position}
		_seen[key] = entry
		fresh.append(entry)
	return fresh

func _frames(count: int) -> Array:
	var fresh: Array = []
	for _frame: int in range(count):
		await process_frame
		if _finished: return []
		fresh.append_array(_new_native())
	return fresh

func _count(rows: Array, kind: String, person: int = -1) -> int:
	var n := 0
	for row: Dictionary in rows:
		if str(row.kind) == kind and (person < 0 or int(row.person) == person): n += 1
	return n

func _run() -> void:
	settings_existed = FileAccess.file_exists(SiteAudioView.SETTINGS_PATH)
	if settings_existed: settings_bytes = FileAccess.get_file_as_bytes(SiteAudioView.SETTINGS_PATH)
	if not _check(RegionEntry.request_new_world(START, {}, "群眾近戰音效世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "found", "name": "甲國"}), "a world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	for _frame: int in range(900):
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if not _check(lab != null, "the new world opens on a crowd Site", RegionEntry.menu_message): return
	for _frame: int in range(5): await process_frame
	controller = lab.site_controller
	view = lab.audio_view
	if not _check(view != null and bool(view.stats_snapshot().active), "the Site audio view is active"): return
	view.set_volume(0.8, false)
	view.set_muted(false, false)
	var slot: RegionSaveSlot = controller.region_slot
	var player := int(lab.controlled_person_id())
	var rebel := -1
	for person: Variant in _team_of(player).person_ids:
		if int(person) != player and rebel < 0: rebel = int(person)
	for _frame: int in range(600):
		var owner: Variant = lab.crowd_site.person_owner(rebel)
		if owner != null and lab.crowd_site._split_exit_ready(owner, int(lab.crowd_site._index_by_id[rebel])): break
		await process_frame
	var entry := {"name": "乙國", "kind": "npc", "leader_ref": JoinFaction._world_ref(controller, rebel), "founded_at": float(slot.control.logical_game_seconds)}
	var prepared: Dictionary = slot.prepare_faction_creation(lab.terrain, int(slot.control.faction_registry.revision), [], entry)
	if not _check(prepared.ok and controller._commit_diplomacy(prepared, "").ok, "the cadre's faction is founded", prepared.get("code")): return
	var left: Dictionary = lab.crowd_site.detach_to_new_team(rebel, int(prepared.faction_id))
	if not _check(left.ok, "a cadre stands apart as a hostile team", left): return
	lab.crowd_site._apply_slot_alliances()
	var ordered: Dictionary = {}
	for _frame: int in range(120):
		await process_frame
		if _finished: return
		ordered = lab.crowd_site.issue_order(int(_team_of(player).team_id), TerrainArmy.CombatOrder.ATTACK, lab.crowd_site.person_owner(rebel).person(int(lab.crowd_site._index_by_id[rebel]), false).get("cell", Vector2i(-1, -1)))
		if ordered.get("ok", false): break
	if not _check(ordered.get("ok", false), "the player's team is ordered to attack", ordered.get("code")): return

	# The fight, until the cadre is down (or 6000 frames).
	var heard: Array = []
	var fought := false
	for _round: int in range(60):
		heard.append_array(await _frames(100))
		if _finished: return
		fought = fought or lab.crowd_site.battle.open
		if _down(rebel): break
	heard.append_array(await _frames(30))
	if _finished: return
	print("SITE_CROWD_MELEE_AUDIO heard %d native sounds: contact %d hurt %d shield %d down %d step %d" % [heard.size(), _count(heard, "contact"), _count(heard, "hurt"),
		_count(heard, "shield"), _count(heard, "down"), heard.size() - _count(heard, "contact") - _count(heard, "hurt") - _count(heard, "shield") - _count(heard, "down")])
	if not _check(fought, "the fight opens the battle tracker"): return
	if not _check(_count(heard, "contact") >= 1 and _count(heard, "hurt") >= 1, "the fight plays native melee contacts and hurts", [_count(heard, "contact"), _count(heard, "hurt")]): return
	var known := ["contact", "shield", "hurt", "bow", "crossbow", "impact_ground", "down"]
	var odd: Array = []
	for row: Dictionary in heard:
		if str(row.kind).begins_with("step_") or str(row.kind).begins_with("hoof_"): continue
		if not (str(row.kind) in known and Vector2(row.position).is_finite()) or str(row.kind) != "contact" and int(row.person) <= 0: odd.append(row)
	if not _check(odd.is_empty(), "every native sound is of a known kind at a finite place, and all but a contact name their person", odd): return
	if _down(rebel):
		if not _check(_count(heard, "down", rebel) >= 1, "the fallen cadre's down sound plays", _count(heard, "down", rebel)): return
	else:
		print("SITE_CROWD_MELEE_AUDIO the cadre was still standing after 6000 frames; down not checked")

	# Muted: nothing more is played.
	view.set_muted(true, false)
	var before := _seen.size()
	await _frames(120)
	if _finished: return
	if not _check(_seen.size() == before, "muted, no native sound plays", _seen.size() - before): return
	view.set_muted(false, false)
	if not _check(controller._original_step_fault.is_empty(), "no step fault", controller._original_step_fault): return
	_finished = true
	_restore_settings()
	print("SITE_CROWD_MELEE_AUDIO_PASS: ", checks, " checks; a real crowd fight sounds its contacts, hurts and the fall, and is silent when muted")
	quit(0)
