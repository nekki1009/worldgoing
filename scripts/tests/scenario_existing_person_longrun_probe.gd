extends SceneTree
## Probe (headless): a long idle run of the shipped demo A from a 選現成人物 start, to find step faults and a world that
## stands still. Births the package taking over the first person (or `--index=N`) of `-- --role=leader|head|chief|captain` (default
## leader), then runs at x16 for `--days=N` game days (default 5) with the player idle. Every game day it prints the day,
## the real seconds it took and the active Site; it fails on a step fault, or when the Region clock does not move for
## 3000 frames (a world standing still). Prints LONGRUN_PASS / LONGRUN_FAIL; quit(1) on failure or the deadline.
## `--profile`: TerrainLab's stage profile over the whole run, printed as the top 50 stages (`--profile-top=N`) in seconds a game day.
## `--profile-daily`: the same counters, printed at every day's turn (the 14 largest of the Lab and of the slot, in
## seconds for that day) and then cleared: where a slow day spent its time.
## `--profile-keys=a,b,c` (with `--profile-daily`): those counters of the day too, whatever their rank.
## `--registry`: every game day the size of the Region's books: events (pending), battles (open), parties, modes,
## observations, reports, and the rows of the fire clock's journal.
## `--drop-completed-evaluations` (an experiment, never a rule): before the run, completed evaluation events older than
## a game day are taken out of the Region's books in memory, to measure what their number costs a day.
## `--save-daily`: also save at every day's turn and fail on the first refusal.
## `--health`: every game day one line on the live Site's wounded: native deaths, deaths by bleeding, knockouts,
## team-mates' rescues, people tended by aftercare (EV_RESCUED with no rescuer) and wakes since the crowd was bound,
## and how many lie unconscious now (bandaged or not). Between the days it also logs the incidents of the live Site
## (LONGRUN incident ...): every native death, knockout, wake, rescue, capture and escape with the person's team, place
## and last striker, every opening and closing of the fighting clock, and the slot's band raid rows whenever they change.
## `--memory`: every game day one line of counters, the Labs alive and the node kinds whose count changed (_memory_line).
## `--memory-deep`: every game day the estimated bytes held by script variables, metas and static variables reachable
## from the root, and the paths that grew most since the first day (tools/memory_weight_census.gd).
## `--fire-watch`: every frame between points, the Site's fire watermark and the Lab's cursor against the world fire clock
## at the same sequence, printed to the bit where they differ (with a diag copy's writer stamps, if one is patched in).
## `--continue-from=<a saved user folder>`: no birth; that folder's region_lab is copied into user:// and its last world
## is entered as a player who loads the game does, then run for `--days` more. `--keep=<folder>`: after the last save
## the run's region_lab is copied to <folder>/region_lab (it must not exist yet). Together they run a long game in
## pieces that each fit the verifier's hour: `--days=20 --keep=A`, then `--continue-from=A --days=20 --keep=B`, ...
## `--rewind=<K>` (with `--continue-from`): the copy in user:// drops its K newest commits, so the world loads from an
## earlier save (the slot loads the highest commit). `--hours=<H>`: stop after H game hours instead of `--days`. Together
## they sweep the load of every kept commit (2026-12-10: a kept world loaded from one of them stood still).
## `--as-played=<real seconds>`: before the fast run, that long at x1 with the engine's own frames alone (no extra
## _process call), as a player who watches: every five seconds the game seconds that passed for a real second (60 at
## x1) and the Lab's action backlog (TerrainLab._action_time_remainder).
## `--flat-out`: the fast run feeds a tenth of an action second every frame whatever real time passed, so the world
## runs as fast as the machine steps it (a day's real seconds then measure the steps' cost). Without it the run is
## fed real time: a quiet day takes about 55 s however cheap its steps are (86,400 game s at x16, fed twice a frame).
## `--fights-at-x1`: while the live Site's fighting clock is open the run drops to x1, as a player who does not
## fast-forward a fight (a fight runs on action seconds: at x16 the 10-second disengage lasts 160 game minutes, and
## knockout and bleeding timers hardly move meanwhile).
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const ScenarioPeople = preload("res://scripts/main_menu/scenario_people.gd")
const Bandit = preload("res://scripts/region_lab/region_bandit.gd")
const PACKAGE := "res://assets/scenarios/demo_a/demo_a.json"

var _finished := false
## `--health`: aftercare events seen (kind 3 with no rescuer) and the crowd Site they were counted on.
var _aftercare := 0
var _health_site: Variant = null
var _health_lab: TerrainLab = null
var _health_fighting := false
var _health_raids := ""
const HEALTH_EVENTS := ["DEATH", "KO", "WAKE", "RESCUED", "CAPTURED", "ESCAPED"]

func _health_when() -> String:
	if not is_instance_valid(_health_lab) or _health_lab.terrain == null: return "?"
	var minute := int(_health_lab.terrain.site.get("minute", 0))
	return "day %d %02d:%02d" % [minute / 1440, (minute % 1440) / 60, minute % 60]

func _health_person(person: int) -> String:
	if person <= 0 or _health_site == null: return str(person)
	var owner := "?"
	for team: Dictionary in _health_site.teams:
		for one: Variant in team.get("person_ids", []):
			if int(one) == person: owner = "team %d faction %d" % [int(team.get("team_id", -1)), int(team.get("faction", -1))]
	if not _health_site._index_by_id.has(person): return "%d (%s, off the field)" % [person, owner]
	var body: Dictionary = _health_site.soldier_state(int(_health_site._index_by_id[person]))
	return "%d (%s at (%.1f, %.1f) hp %.1f ko %.0f bandaged %d)" % [person, owner, float(body.get("px", 0.0)), float(body.get("py", 0.0)), float(body.get("hp", 0.0)), float(body.get("ko", 0.0)), int(body.get("bandaged", 0))]

func _health_events(values: PackedInt64Array) -> void:
	for offset: int in range(0, values.size(), 4):
		var kind := int(values[offset])
		var person := int(values[offset + 1])
		var other := int(values[offset + 2])
		if kind == 3 and other < 0: _aftercare += 1
		if kind < 0 or kind >= HEALTH_EVENTS.size() or _health_site == null: continue
		var striker := -1
		if _health_site._index_by_id.has(person) and _health_site.crowd != null and _health_site.crowd.has_method("last_striker"):
			striker = int(_health_site.crowd.last_striker(int(_health_site._index_by_id[person])))
		print("LONGRUN incident %s %s: %s; other %s; last striker %d" % [_health_when(), HEALTH_EVENTS[kind], _health_person(person), _health_person(other), striker])

## The fighting clock's edges and the slot's raid rows, once a frame.
func _health_frame(lab: TerrainLab) -> void:
	if lab.terrain == null or lab.site_controller == null or lab.site_controller.region_slot == null: return
	var fighting := float(lab.terrain.site.get("combat_left", 0.0)) > 0.0
	if fighting != _health_fighting:
		_health_fighting = fighting
		print("LONGRUN incident %s the fighting clock %s; %s" % [_health_when(), "opens" if fighting else "closes", _health_line(lab)])
	var slot: Variant = lab.site_controller.region_slot
	# Without the rows' order timers (`back_at`, `home_at` change every ten game minutes) and the refusal texts.
	var open := {}
	for band: Variant in slot.get_meta(&"bandit_raids_open", {}):
		var row: Dictionary = slot.get_meta(&"bandit_raids_open", {})[band].duplicate()
		row.erase("back_at")
		row.erase("home_at")
		open[band] = row
	var home: Dictionary = slot.get_meta(&"bandit_raid_home", {})
	var raids := JSON.stringify({"open": open, "outcome": slot.get_meta(&"bandit_raid_outcome", {}), "home": {"band": home.get("band", -1), "home": home.get("home", false), "code": home.get("code", "")}})
	if raids != _health_raids:
		_health_raids = raids
		print("LONGRUN incident %s raid rows: %s" % [_health_when(), raids.left(1500)])

func _health_watch(lab: TerrainLab) -> void:
	var site: Variant = lab.crowd_site
	_health_lab = lab
	_health_frame(lab)
	if site == null or is_same(site, _health_site): return
	_health_site = site
	if not site.events_received.is_connected(_health_events): site.events_received.connect(_health_events)

var _census_before: Dictionary = {}

func _census_key(node: Node) -> String:
	var script: Variant = node.get_script()
	return str(script.resource_path).get_file() if script is Script and not str(script.resource_path).is_empty() else node.get_class()

func _census(node: Node, into: Dictionary, labs: Array) -> void:
	var key := _census_key(node)
	into[key] = int(into.get(key, 0)) + 1
	if node is TerrainLab: labs.append(node)
	for child: Node in node.get_children(true): _census(child, into, labs)

## `--memory`: where the objects are (2026-12-09: each raid on the village left 8,000 to 13,000 objects and 75 to
## 125 MB behind). Counters, every Lab alive (in the tree or orphan) with its Site and people, and the node kinds whose
## count changed since the day before (orphans as `orphan:<kind>`).
## The size of the Region's books (`--registry`).
func _registry_line(slot: RegionSaveSlot) -> String:
	var registry: Dictionary = slot.region_registry()
	var pending := 0
	for event: Dictionary in registry.events:
		if str(event.status) == "pending": pending += 1
	var open := 0
	for battle: Dictionary in registry.battles.values():
		if str(battle.get("phase", "")) != "finished": open += 1
	return "events %d (pending %d), battles %d (open %d), parties %d, modes %d, observations %d, reports %d, journal rows %d" % [registry.events.size(), pending,
		registry.battles.size(), open, registry.parties.size(), registry.modes.size(), registry.observations.size(), registry.reports.size(), slot.control.fire_clock.journal.size()]

## `--fire-watch`: every frame between points, the live Site's fire watermark and the Lab's fire cursor against the
## world's fire clock at the same sequence. Where they differ, prints all three to the bit (var_to_bytes hex) and the
## last stamps a diag copy of region_save_slot.gd left in Engine meta (2026-12-10: a kept leader world loaded with
## the Site's watermark one ULP below the world clock and stood still).
var _fire_watch_seen := 0
func _fire_watch(lab: TerrainLab, slot: RegionSaveSlot, frames: int) -> void:
	var fire: Dictionary = lab.terrain.site.get("fire_settlement", {})
	var clock: Dictionary = slot.control.fire_clock
	if fire.is_empty() or int(fire.get("sequence", -1)) != int(clock.sequence): return
	var world := float(clock.action_seconds)
	if float(fire.action_seconds) == world and lab.fire_action_cursor == world: return
	_fire_watch_seen += 1
	if _fire_watch_seen > 12 and _fire_watch_seen % 1000 != 0: return
	print("LONGRUN fire watch %d, frame %d: seq %d world %s Site %s cursor %s (Site - world %s, cursor - world %s), game %.6f; stamps %s" % [_fire_watch_seen, frames,
		int(clock.sequence), var_to_bytes(world).hex_encode(), var_to_bytes(float(fire.action_seconds)).hex_encode(), var_to_bytes(lab.fire_action_cursor).hex_encode(),
		str(float(fire.action_seconds) - world), str(lab.fire_action_cursor - world), float(slot.control.logical_game_seconds),
		" | ".join(PackedStringArray(Engine.get_meta(&"fire_stamp_log", [])).slice(-6))])

func _memory_line(lab: TerrainLab) -> String:
	var now := {}
	var labs: Array = []
	_census(root, now, labs)
	var inside := labs.size()
	for id: Variant in Node.get_orphan_node_ids():
		var node := instance_from_id(int(id)) as Node
		if node == null: continue
		var key := "orphan:" + _census_key(node)
		now[key] = int(now.get(key, 0)) + 1
		if node is TerrainLab: labs.append(node)
	var lab_rows: Array[String] = []
	for index: int in range(labs.size()):
		var one: TerrainLab = labs[index]
		var people := -1
		if one.crowd_site != null and one.crowd_site.active and one.crowd_site.crowd != null: people = int(one.crowd_site.crowd.soldier_count())
		var site_id := str(one.terrain.site.get("id", "?")) if one.terrain != null else "no terrain"
		var kept := ""
		var slot: Variant = lab.site_controller.region_slot
		if slot != null and one != lab and slot._region_original_labs.get(site_id) == one: kept = " kept by %s" % str(slot.idle_release_block(site_id))
		lab_rows.append("%s%s people %d%s" % ["" if index < inside else "orphan ", site_id, people, kept])
	var changes: Array = []
	for key: Variant in now:
		if int(now[key]) != int(_census_before.get(key, 0)): changes.append([absi(int(now[key]) - int(_census_before.get(key, 0))), "%s %+d (%d)" % [str(key), int(now[key]) - int(_census_before.get(key, 0)), int(now[key])]])
	for key: Variant in _census_before:
		if not now.has(key): changes.append([int(_census_before[key]), "%s %+d (0)" % [str(key), -int(_census_before[key])]])
	changes.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) > int(y[0]))
	var first := _census_before.is_empty()
	_census_before = now
	var rows: Array[String] = []
	for change: Array in changes.slice(0, 16): rows.append(str(change[1]))
	var held: Array[String] = []
	for field: String in ["_region_owner_bind_tickets", "_region_party_bind_candidates", "_region_owner_source_receipts", "_region_cold_isolated", "_region_cold_formal", "_region_duty_transient", "_region_private_duty_ledger"]:
		var value: Variant = lab.get(field)
		if value is Dictionary and not value.is_empty(): held.append("%s %d" % [field, value.size()])
	return "static %.0f MB, objects %d, nodes %d, orphan nodes %d, resources %d; Labs %d: %s; teams here %d (departed %d), native rows %d; held: %s; node kinds %s: %s" % [
		OS.get_static_memory_usage() / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), labs.size(), "; ".join(lab_rows),
		lab.crowd_site.teams.size(), lab.crowd_site.teams.filter(func(team: Dictionary) -> bool: return bool(team.get("departed", false))).size(),
		int(lab.crowd_site.crowd.soldier_count()) if lab.crowd_site.crowd != null else -1, ", ".join(held) if not held.is_empty() else "nothing",
		"at the start" if first else "changed", ", ".join(rows) if not first else "%d kinds" % now.size()]

func _health_line(lab: TerrainLab) -> String:
	var site: Variant = lab.crowd_site
	if site == null or not bool(site.active) or site.crowd == null: return "no live crowd"
	var stats: PackedFloat64Array = site.crowd.stats()
	var lying := 0
	var bandaged := 0
	for soldier: int in range(int(site.crowd.soldier_count())):
		var state: Dictionary = site.soldier_state(soldier)
		if float(state.get("hp", 0.0)) <= 0.0 or float(state.get("ko", 0.0)) <= 0.0: continue
		lying += 1
		if int(state.get("bandaged", 0)) == 1: bandaged += 1
	return "people %d on the field %d, deaths %d (bled %d), knockouts %d, rescues %d, aftercare %d, wakes %d, lying now %d (%d bandaged)" % [
		int(stats[0]), int(stats[1]), int(stats[7]), int(stats[8]), int(stats[9]), int(stats[12]), _aftercare, int(stats[39]), lying, bandaged]

func _arg(name: String, fallback: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--" + name + "="): return argument.get_slice("=", 1)
	return fallback

func _initialize() -> void:
	create_timer(3300.0).timeout.connect(func() -> void: _fail("3300-second deadline"))
	_run.call_deferred()

func _copy_tree(from: String, to: String) -> bool:
	var source := DirAccess.open(from)
	if source == null or DirAccess.make_dir_recursive_absolute(to) != OK: return false
	for file: String in source.get_files():
		if source.copy(from.path_join(file), to.path_join(file)) != OK: return false
	for folder: String in source.get_directories():
		if not _copy_tree(from.path_join(folder), to.path_join(folder)): return false
	return true

## Every slot under `worlds` (worlds/<world>/slots/<slot>/commits) drops its `count` newest commits; the commit each now
## loads, per slot (empty when a slot has no more than `count` commits).
func _rewind_commits(worlds: String, count: int) -> PackedStringArray:
	var loads := PackedStringArray()
	for world: String in DirAccess.get_directories_at(worlds):
		var slots := worlds.path_join(world).path_join("slots")
		for slot_name: String in DirAccess.get_directories_at(slots):
			var commits := slots.path_join(slot_name).path_join("commits")
			var files: Array[String] = []
			for name: String in DirAccess.get_files_at(commits):
				if name.ends_with(".json") and name.trim_suffix(".json").length() == 20 and name.trim_suffix(".json").is_valid_int(): files.append(name)
			files.sort()
			if files.size() <= count: return PackedStringArray()
			for index: int in count:
				if DirAccess.remove_absolute(commits.path_join(files.pop_back())) != OK: return PackedStringArray()
			loads.append("%s/%s %s" % [world, slot_name, files.back()])
	return loads

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	push_error("LONGRUN_FAIL %s %s" % [message, JSON.stringify(detail).left(1500) if detail != null else ""])
	# The verifier's log garbles non-ASCII text: the refusal's own message again as UTF-8 hex.
	if detail is Dictionary and detail.has("message"): print("LONGRUN_FAIL_HEX " + str(detail.message).to_utf8_buffer().hex_encode())
	TerrainArmy.release_contact_source()
	quit(1)

## `--roster-trace`: every change of a native formation's formal roster or of its number of native slots at the live
## Site, with the team entry that owns the formation (a departed team's formation must come back to roster 0 before the
## team returns: ArmyCrowd.site_formation_reuse refuses otherwise; 2026-12-01).
var _rosters := {}
func _trace_rosters(lab: TerrainLab, frame: int) -> void:
	var site: Variant = lab.crowd_site
	if site == null or not bool(site.active) or site.crowd == null or not site.crowd.has_method("formation_info"): return
	var slots := {}
	var memberships: PackedInt32Array = site.crowd.memberships()
	for soldier: int in range(memberships.size() / 3): slots[int(memberships[soldier * 3])] = int(slots.get(int(memberships[soldier * 3]), 0)) + 1
	var seen := {}
	for formation: int in range(int(site.crowd.formation_count())):
		var info: PackedInt32Array = site.crowd.formation_info(formation)
		var now := [int(info[4]) if info.size() >= 5 else -1, int(slots.get(formation, 0))]
		var key := "%s:%d" % [str(lab.terrain.site.get("id", "")), formation]
		seen[key] = true
		if _rosters.get(key) == now: continue
		var owner := ""
		for team: Dictionary in site.teams:
			if int(team.get("formation", -1)) == formation: owner = "team %d%s%s, away %d + %d" % [int(team.get("team_id", -1)), " departed" if bool(team.get("departed", false)) else "", " solo" if bool(team.get("solo", false)) else "", team.get("person_ids", []).size(), team.get("departed_person_ids", []).size()]
		# Each native slot of the formation: [person id, still mapped at the Site, hp, absent kind, fatigue-bound count].
		var detail: Array = []
		var ids: PackedInt64Array = site.crowd.person_ids()
		for soldier: int in range(mini(ids.size(), memberships.size() / 3)):
			if int(memberships[soldier * 3]) != formation: continue
			var absent: PackedFloat64Array = site.crowd.site_person_absent_state(soldier) if site.crowd.has_method("site_person_absent_state") else PackedFloat64Array()
			detail.append([int(ids[soldier]), site.contains_person(int(ids[soldier])), snappedf(float(site.soldier_state(soldier).get("hp", -1.0)), 0.01), int(absent[1]) if absent.size() == 2 and absent[0] > 0.0 else 0])
		var state: Dictionary = site.formation_state(formation)
		print("ROSTER frame %d minute %s formation %d: roster/slots %s -> %s (%s) fatigue_count %s slots %s" % [frame, str(lab.terrain.site.get("minute")), formation, str(_rosters.get(key, "new")), str(now), owner, str(state.get("fatigue_count", "?")), str(detail).left(900)])
		_rosters[key] = now

## How `identity` was fed (his supply ledger's cohort and food), for the death report: starved or killed.
func _feeding_of(lab: TerrainLab, identity: int) -> String:
	var site: Dictionary = lab.terrain.site
	for key: String in site.get("team_supply", {}):
		var entry: Dictionary = site.team_supply[key]
		for cohort: Dictionary in entry.get("sustain", {}).get("cohorts", []):
			if identity in cohort.ids or float(identity) in cohort.ids:
				return "Fed by team %s: hunger %.2f h, coverage %.2f, %d people in the cohort, food %s" % [key, float(cohort.hunger), float(cohort.coverage), cohort.ids.size(), JSON.stringify(entry.get("inventory", entry.get("locations", {}))).left(300)]
	var personal: Dictionary = site.get("person_supply", {}).get(str(identity), {})
	for cohort: Dictionary in personal.get("cohorts", []):
		return "Fed alone: hunger %.2f h, coverage %.2f" % [float(cohort.hunger), float(cohort.coverage)]
	return "No supply ledger holds him"

func _run() -> void:
	# `--patch=<res script>|<file>` (diagnostic, as scenario_food_log_probe): this process runs that script with the source
	# of <file>; nothing is written to disk.
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if patched == null or candidate.is_empty():
			print("LONGRUN_FAIL the patch was not read: %s" % argument)
			quit(1)
			return
		patched.source_code = candidate
		if patched.reload(true) != OK:
			print("LONGRUN_FAIL the patch does not compile: %s" % argument)
			quit(1)
			return
		print("LONGRUN patched %s with %s" % [pair[0], pair[1]])
	var role := _arg("role", "leader")
	var days := int(_arg("days", "5"))
	var hours := float(_arg("hours", "0"))
	var person: Dictionary = {}
	var skip := int(_arg("index", "0")) # `--index=N`: the N-th person of the role (0 = the first), another Site
	for row: Dictionary in ScenarioPeople.people(PACKAGE).get("people", []):
		if str(row.role) != role: continue
		if skip > 0:
			skip -= 1
			continue
		person = row
		break
	var continued := _arg("continue-from", "")
	var keep := _arg("keep", "")
	if not keep.is_empty() and DirAccess.dir_exists_absolute(keep.path_join("region_lab")): return _fail("the folder to keep the world in already holds one", keep)
	if not continued.is_empty():
		if person.is_empty() or not _copy_tree(continued.path_join("region_lab"), "user://region_lab"):
			return _fail("the saved world was not copied", continued)
		var rewind := int(_arg("rewind", "0"))
		if rewind > 0:
			var rewound := _rewind_commits("user://region_lab/worlds", rewind)
			if rewound.is_empty(): return _fail("the copied world has no %d commits to drop" % rewind)
			print("LONGRUN rewound %d commits: loads %s" % [rewind, ", ".join(rewound)])
		if not RegionEntry.request_resume():
			return _fail("the saved world was not entered", [continued, RegionEntry.menu_message])
	elif person.is_empty() or not RegionEntry.request_new_world(person.site, {"name": str(person.name)}, "長跑", "", PACKAGE, {"mode": "neutral"}, {"surname": str(person.name).left(1)}, {"free_points": false, "template": "", "scenario": {"id": "demo_a_kaiken", "version": 1}}, [], {"name": str(person.name)}):
		return _fail("refused", RegionEntry.menu_message)
	change_scene_to_file(SITE)
	var lab: TerrainLab = null
	var deadline := Time.get_ticks_msec() + int(float(_arg("born-seconds", "600")) * 1000.0) # `--born-seconds=N`: how long the opening may take
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var scene := current_scene as TerrainLab
		if not continued.is_empty() and not str(RegionEntry.menu_message).is_empty(): return _fail("the saved world was refused", RegionEntry.menu_message)
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if lab == null:
		# What the opening waits on (2026-12-11: a world whose fire clock started past 65536 s never opened, silently).
		var opening := current_scene as TerrainLab
		var held := {"menu": str(RegionEntry.menu_message), "scene": str(current_scene.name) if current_scene != null else ""}
		if opening != null and opening.site_controller != null:
			held["boot"] = opening.site_controller._boot_request.keys()
			held["slot"] = opening.site_controller.region_slot != null
			held["crowd"] = opening.crowd_site != null and opening.crowd_site.active
			held["message"] = str(opening.site_controller.message.text) if opening.site_controller.message != null else ""
			held["refused"] = opening.get_meta(&"last_refused_result") if opening.has_meta(&"last_refused_result") else null
		return _fail("not born", held)
	for _frame: int in range(5): await process_frame
	var controller: SiteController = lab.site_controller
	var slot: RegionSaveSlot = controller.region_slot
	lab.simulation_speed = 16.0
	var first_day := int(float(slot.control.logical_game_seconds) / Bandit.DAY)
	var last_day := first_day
	var last_clock := float(slot.control.logical_game_seconds)
	var start_clock := last_clock
	var max_lag := 0.0
	var gap_trace := "--gap-trace" in OS.get_cmdline_user_args()
	var last_gap := 0.0
	var gap_clock := 0.0
	var gap_terrain := 0
	var still := 0
	var started_ms := Time.get_ticks_msec()
	var day_ms := started_ms
	var frames := 0
	var save_due := -1 # the frame a daily save became due (`--save-daily`), -1 when none waits
	var profile_daily := "--profile-daily" in OS.get_cmdline_user_args()
	if "--profile" in OS.get_cmdline_user_args() or profile_daily:
		lab.combat_profile_enabled = true
		lab.combat_profile_usec = {}
		slot.profile_enabled = true # the Region slot's own stages (qe_*, ...), printed with the Lab's
		slot.profile_usec = {}
	var profile_keys: PackedStringArray = _arg("profile-keys", "").split(",", false)
	var registry_line := "--registry" in OS.get_cmdline_user_args()
	if "--drop-completed-evaluations" in OS.get_cmdline_user_args():
		var books: Dictionary = slot.region_registry()
		var before: int = books.events.size()
		var horizon := float(slot.control.logical_game_seconds) - Bandit.DAY
		books.events = books.events.filter(func(event: Dictionary) -> bool: return not (str(event.kind) == "evaluation" and str(event.status) == "complete" and float(event.at) < horizon))
		print("LONGRUN experiment: %d of %d events dropped (completed evaluations older than a game day)" % [before - books.events.size(), before])
	var roster_trace := "--roster-trace" in OS.get_cmdline_user_args()
	var health := "--health" in OS.get_cmdline_user_args()
	var fights_at_x1 := "--fights-at-x1" in OS.get_cmdline_user_args()
	var memory := "--memory" in OS.get_cmdline_user_args()
	var fire_watch := "--fire-watch" in OS.get_cmdline_user_args()
	var deep: RefCounted = load("res://scripts/tests/tools/memory_weight_census.gd").new() if "--memory-deep" in OS.get_cmdline_user_args() else null
	if deep != null: print("LONGRUN deep day 0: %s" % deep.call("line", lab))
	var flat_out := "--flat-out" in OS.get_cmdline_user_args()
	print("LONGRUN %s %s at %s, day %d" % [role, str(person.name), str(person.site), first_day])
	var as_played := float(_arg("as-played", "0"))
	if as_played > 0.0:
		lab.simulation_speed = 1.0
		var begin_ms := Time.get_ticks_msec()
		var begin_game := float(slot.control.logical_game_seconds)
		var begin_backlog := float(lab._action_time_remainder)
		var watched := 0
		var slice_ms := begin_ms
		var slice_game := begin_game
		var slice_frames := 0
		while float(Time.get_ticks_msec() - begin_ms) < as_played * 1000.0:
			await process_frame
			if _finished: return
			watched += 1
			var now_ms := Time.get_ticks_msec()
			if now_ms - slice_ms < 5000: continue
			var game := float(slot.control.logical_game_seconds)
			print("LONGRUN as played: %.1f game seconds a real second over %.1f s and %d frames (x1 is 60.0), backlog %.3f action s" % [
				(game - slice_game) * 1000.0 / float(now_ms - slice_ms), float(now_ms - slice_ms) / 1000.0, watched - slice_frames, float(lab._action_time_remainder)])
			slice_ms = now_ms
			slice_game = game
			slice_frames = watched
		var played_ms := Time.get_ticks_msec() - begin_ms
		print("LONGRUN as played total: %d frames in %.1f s, %.1f game seconds a real second (x1 is 60.0), backlog %.3f -> %.3f action s" % [
			watched, float(played_ms) / 1000.0, (float(slot.control.logical_game_seconds) - begin_game) * 1000.0 / float(maxi(1, played_ms)), begin_backlog, float(lab._action_time_remainder)])
		lab.simulation_speed = 16.0
		first_day = int(float(slot.control.logical_game_seconds) / Bandit.DAY)
		last_day = first_day
		last_clock = float(slot.control.logical_game_seconds)
		started_ms = Time.get_ticks_msec()
		day_ms = started_ms
	for frame: int in range(4000000):
		await process_frame
		if _finished: return
		if fights_at_x1 and lab.terrain != null: lab.simulation_speed = 1.0 if float(lab.terrain.site.get("combat_left", 0.0)) > 0.0 else 16.0
		if flat_out:
			lab._reset_action_elapsed_input() # the next call takes its delta as given, not the real time since the last
			lab._process(0.1)
		else: lab._process(1.0 / 30.0)
		frames += 1
		controller.person_actions.settle_after_contacts()
		if roster_trace: _trace_rosters(lab, frames)
		if health: _health_watch(lab)
		if fire_watch and lab._region_point_pending.is_empty(): _fire_watch(lab, slot, frames)
		if not controller._original_step_fault.is_empty():
			return _fail("a step fault on day %d" % (last_day - first_day), controller._original_step_fault)
		# An autosave refused for a broken state (not BUSY or a pending handoff) is shown on the Site only: fail on it.
		var refused: Variant = lab.get_meta(&"last_refused_result") if lab.has_meta(&"last_refused_result") else null
		if refused is Dictionary and str(refused.get("code", "")) in ["UNSTABLE_REGION_SNAPSHOT_JSON", "CORRUPT_SAVE", "SAVE_IO"]:
			return _fail("a save was refused on day %d" % (last_day - first_day), refused)
		if save_due >= 0:
			var daily: Dictionary = controller.save_to(controller.save_path)
			if daily.get("ok", false): save_due = -1
			elif str(daily.get("code", "")) != "BUSY": return _fail("the world does not save on day %d" % (last_day - first_day), daily)
			elif frame - save_due >= 6000: return _fail("the world stays BUSY for a save for 6000 frames on day %d" % (last_day - first_day), daily)
		var clock := float(slot.control.logical_game_seconds)
		if hours > 0.0 and clock - start_clock >= hours * 3600.0:
			print("LONGRUN %.1f game hours in %.0f s" % [(clock - start_clock) / 3600.0, float(Time.get_ticks_msec() - started_ms) / 1000.0])
			break
		if lab._region_point_pending.is_empty(): # between points the Site clock should read the world's
			var frame_lag := clock - (float(lab.terrain.site.get("minute", 0)) + float(lab.terrain.site.get("phase", 0.0))) * 60.0
			if absf(frame_lag) > absf(max_lag): max_lag = frame_lag
			# `--gap-trace` (diagnostic): the frame where the gap moves by more than 10 us, and what that frame did.
			if gap_trace and absf(frame_lag - last_gap) > 0.00001:
				print("LONGRUN_GAP frame %d clock %.9f (was %.9f) gap %.9f (was %.9f) terrain %s (was %s) minute %s phase %.12f save_due %d events %d message %s refused %s" % [frame, clock, gap_clock, frame_lag, last_gap,
					str(lab.terrain.get_instance_id()), str(gap_terrain), str(lab.terrain.site.get("minute")), float(lab.terrain.site.get("phase", 0.0)), save_due, slot.pending_region_events().size(),
					str(controller.message.text).left(160) if controller.message != null else "", str(lab.get_meta(&"last_refused_result", {})).left(200)])
			last_gap = frame_lag
			gap_clock = clock
			gap_terrain = lab.terrain.get_instance_id()
		if clock > last_clock:
			last_clock = clock
			still = 0
		else:
			still += 1
			# The controlled person died: the game waits for the player's choice (the family dialog pauses the tree). That is
			# the play's own end, not a standstill; the run ends here and says so (found 2026-11-29: a head killed on day 5 read
			# as "the world stands still").
			if still == 300 and paused:
				var death: Dictionary = controller.family_continuity.death_tick()
				if death.get("ok", false) and str(death.get("status", "")) == "DEAD":
					_finished = true
					if health: print("LONGRUN health at the death, Site %s: %s" % [str(lab.terrain.site.get("id", "")), _health_line(lab)])
					print("LONGRUN the controlled person %d died on day %d (clock %.3f, Site minute %s); the game waits for the player's choice. %s" % [int(death.person_id), last_day - first_day, clock, str(lab.terrain.site.get("minute")), _feeding_of(lab, int(death.person_id))])
					print("LONGRUN_PASS %s ended by the controlled person's death after %d days in %.0f s" % [role, last_day - first_day, float(Time.get_ticks_msec() - started_ms) / 1000.0])
					TerrainArmy.release_contact_source()
					await process_frame
					quit(0)
					return
			if still == 300 or still >= 3000:
				# What the world waits on: the last refusal, a pending point or Region event, the Site's own clocks.
				var why := {"site": str(lab.terrain.site.get("id", "")), "pending": controller.region_operation_pending(), "paused": bool(lab.terrain.site.get("paused", false)),
					"tree_paused": paused, "minute": lab.terrain.site.get("minute"), "phase": lab.terrain.site.get("phase"), "combat_left": lab.terrain.site.get("combat_left"),
					"point_pending": lab._region_point_pending.keys(), "boot": controller._boot_request.keys(), "events": slot.pending_region_events().size(),
					"refused": lab.get_meta(&"last_refused_result") if lab.has_meta(&"last_refused_result") else null, "message": str(controller.message.text) if controller.message != null else ""}
				if still == 300: print("LONGRUN still for 300 frames on day %d (clock %.3f): %s" % [last_day - first_day, clock, JSON.stringify(why).left(3000)])
				else: return _fail("the world stands still on day %d (clock %.3f)" % [last_day - first_day, clock], why)
		var day := int(clock / Bandit.DAY)
		if day == last_day: continue
		last_day = day
		var now_ms := Time.get_ticks_msec()
		# The world's clock ahead of the Site's own minute clock, the largest seen between points this day (2026-12-04: a lag
		# of 2.1e-4 s stood the world still).
		print("LONGRUN day %d in %.1f s (total %.0f s, %d frames), Site %s, world ahead of the Site clock by at most %.9f s" % [day - first_day, float(now_ms - day_ms) / 1000.0, float(now_ms - started_ms) / 1000.0, frames, str(lab.terrain.site.get("id", "")), max_lag])
		if health: print("LONGRUN health day %d, Site %s: %s; memory static %.0f MB, objects %d" % [day - first_day, str(lab.terrain.site.get("id", "")), _health_line(lab),
			OS.get_static_memory_usage() / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT))])
		if memory: print("LONGRUN memory day %d: %s" % [day - first_day, _memory_line(lab)])
		if deep != null:
			var deep_ms := Time.get_ticks_msec()
			var deep_line: String = deep.call("line", lab)
			print("LONGRUN deep day %d (%d ms): %s" % [day - first_day, Time.get_ticks_msec() - deep_ms, deep_line])
		if registry_line: print("LONGRUN registry day %d: %s" % [day - first_day, _registry_line(slot)])
		if profile_daily and not profile_keys.is_empty():
			print("LONGRUN day %d keys: %s" % [day - first_day, ", ".join(Array(profile_keys).map(func(name: Variant) -> String: return "%s %.2f" % [str(name), float(lab.combat_profile_usec.get(name, slot.profile_usec.get(name, 0))) / 1000000.0]))])
		if profile_daily:
			for pair: Array in [["stages", lab.combat_profile_usec], ["slot stages", slot.profile_usec]]:
				var counters: Dictionary = pair[1]
				var names: Array = counters.keys()
				names.sort_custom(func(x: Variant, y: Variant) -> bool: return float(counters[x]) > float(counters[y]))
				print("LONGRUN day %d %s: %s" % [day - first_day, str(pair[0]), ", ".join(names.slice(0, 14).map(func(name: Variant) -> String: return "%s %.1f" % [str(name), float(counters[name]) / 1000000.0]))])
				counters.clear()
		max_lag = 0.0
		day_ms = now_ms
		if day - first_day >= days: break
		# `--save-daily`: the world saves at every day's turn too (an autosave refusal names its cause at once). BUSY (a fall,
		# a walk or a relic hand-over under way) is asked again every frame, as the autosave does, for up to 6000 frames.
		if "--save-daily" in OS.get_cmdline_user_args(): save_due = frame
	var saved: Dictionary = controller.save_to(controller.save_path)
	if not saved.get("ok", false): return _fail("the world does not save", saved)
	if not keep.is_empty():
		for _frame: int in range(5): await process_frame
		if not _copy_tree("user://region_lab", keep.path_join("region_lab")): return _fail("the world was not kept", keep)
		print("LONGRUN kept the world in %s (day %d)" % [keep, last_day])
	if lab.combat_profile_enabled:
		var stages: Array = lab.combat_profile_usec.keys()
		stages.sort_custom(func(x: Variant, y: Variant) -> bool: return float(lab.combat_profile_usec[x]) > float(lab.combat_profile_usec[y]))
		var run_days := maxf(1.0, float(last_day - first_day))
		for stage: Variant in stages.slice(0, int(_arg("profile-top", "50"))): print("LONGRUN stage %s %.2f s a game day" % [str(stage), float(lab.combat_profile_usec[stage]) / 1000000.0 / run_days])
		var slot_stages: Array = slot.profile_usec.keys()
		slot_stages.sort_custom(func(x: Variant, y: Variant) -> bool: return float(slot.profile_usec[x]) > float(slot.profile_usec[y]))
		for stage: Variant in slot_stages.slice(0, 30): print("LONGRUN slot stage %s %.2f s a game day" % [str(stage), float(slot.profile_usec[stage]) / 1000000.0 / run_days])
	print("LONGRUN memory: static %.0f MB, objects %d" % [OS.get_static_memory_usage() / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	print("LONGRUN_PASS %s %d days in %.0f s" % [role, last_day - first_day, float(Time.get_ticks_msec() - started_ms) / 1000.0])
	_finished = true
	TerrainArmy.release_contact_source()
	await process_frame
	quit(0)
