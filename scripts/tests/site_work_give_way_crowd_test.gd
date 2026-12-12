extends SceneTree
## Two travelling workers that meet head on in a one-cell lane: one gives way (SiteWorkTeam._work_give_way, 2026-12-13).
## Found in the soak's captain village: a carrier walking down the one-cell ramp to the depot met a worker walking up to
## a field; each route search found no way, both retried once a game minute for hours, and every other carrier waited
## for the depot (a game day took 105-120 s instead of 70).
## Fixture as site_depot_yield_crowd_test (a trial crowd Site, no active work zone, two ordinary people of the
## commander's team dispatched through the work team). A wall of static_blocked columns LANE cells wide crosses the map
## with one open lane through it; the west worker travels east to the depot's side, the east worker west to a resource
## (their tasks are written directly). Checks:
## - both meet in the lane (each route search finds no way at least once);
## - the worker with the larger person id steps aside, out of the lane;
## - both arrive. At 344cc61f they stood in the lane for good (fails "the two workers stand in the lane for good").
## Args: --crowd --crowd-test <token> --crowd-atlas-root <root>; `--patch=<res script>|<file>` (repeatable).
## Prints SITE_WORK_GIVE_WAY_CROWD_PASS / _FAIL.
const DT := 1.0 / 30.0
const LANE := 6
const WAITING := "路程或原步进预约受阻，等待"

var lab: TerrainLab
var controller: SiteController
var site: Node
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String, details: Variant = null) -> bool:
	checks += 1
	if not ok:
		printerr("SITE_WORK_GIVE_WAY_CROWD_FAIL: ", label, " ", str(details) if details != null else "")
		print("SITE_WORK_GIVE_WAY_CROWD_FAIL: ", label)
		quit(2)
	return ok

func _tick(count: int) -> bool:
	for step in range(count):
		lab._process(DT)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			printerr("SITE_WORK_GIVE_WAY_CROWD latched frame fault: ", controller._original_step_fault)
			return false
	return true

func _cell_of(identity: int) -> Vector2i:
	var person: Dictionary = controller.work_team._person(identity)
	return Vector2i(-1, -1) if person.is_empty() else Vector2i(person.cell)

func _station(identity: int, cell: Vector2i) -> bool:
	var native := int(site.crowd.soldier_index(identity))
	return native >= 0 and bool(site.set_soldier_fields(native, {"px": cell.x + 0.5, "py": cell.y + 0.5})) and bool(site.siege_approach_step(identity, cell))

## A flat open patch with nobody on it (x from origin.x - 8 to origin.x + LANE + 7, y within 3 of origin.y), and nobody
## anywhere on the wall's columns. `people`: 1 for each cell a person stands on; `column_people`: whether any does in a column.
func _open_patch(origin: Vector2i, people: PackedByteArray, column_people: PackedByteArray) -> bool:
	if origin.x - 8 < 0 or origin.y - 3 < 0 or origin.x + LANE + 8 > lab.terrain.size.x or origin.y + 4 > lab.terrain.size.y: return false
	for x: int in range(origin.x, origin.x + LANE):
		if column_people[x] != 0: return false
	for y: int in range(origin.y - 3, origin.y + 4):
		for x: int in range(origin.x - 8, origin.x + LANE + 8):
			var cell := Vector2i(x, y)
			var index := lab.terrain.index(cell)
			if not lab.terrain.is_walkable(cell) or int(lab.terrain.feature_at[index]) != 0 or people[index] != 0: return false
			for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var next := cell + direction
				if next.y > origin.y + 3 or next.x >= origin.x + LANE + 8: continue
				if not lab.terrain.can_step(cell, next) or not lab.terrain.can_step(next, cell): return false
	return true

func _run() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(3))
	var args := OS.get_cmdline_user_args()
	if not check(args.has("--crowd") and args.has("--crowd-test"), "isolated crowd startup required"): return
	for argument: String in args:
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("SITE_WORK_GIVE_WAY_CROWD patched %s with %s" % [pair[0], pair[1]])
	lab = load("res://scenes/terrain_lab/TerrainLab.tscn").instantiate()
	lab.npc = TerrainTestNPC.new()
	lab.pause_when_unfocused = false
	root.add_child(lab)
	current_scene = lab
	lab.set_process(false)
	for actor: TerrainTestCharacter in lab.combat_actors: actor.set_process(false)
	controller = lab.site_controller
	site = lab.crowd_site
	controller._auto_save_blocked = true
	var deployed: Dictionary = lab.deploy_trial_armies([
		{"faction": 0, "count": 8, "troop_type": "melee_infantry", "female_percent": 0, "training": 80.0, "ai_enabled": false, "attack": false, "entry": "west"},
		{"faction": 1, "count": 4, "female_percent": 0, "training": 80.0, "ai_enabled": false, "attack": false, "entry": "east"}])
	if not check(deployed.ok and site.active and site.command_teams().size() == 2, "a crowd Site deploys two teams", deployed): return
	if not check(_tick(900), "the teams march in with no latched fault"): return
	var team: Dictionary = site._team_by_id(int(site.command_teams()[0].team_id))
	var owner: RefCounted = site.person_owner(int(team.person_ids[0]))
	var commander: int = owner.combat_identity(owner.current_commander)
	var workers: Array[int] = []
	for identity: Variant in team.person_ids:
		if int(identity) != commander and int(identity) != lab.controlled_person_id() and not site._actors.has(int(identity)) and workers.size() < 2: workers.append(int(identity))
	workers.sort()
	if not check(workers.size() == 2, "two ordinary crowd people of the commander's team", [team.person_ids, commander]): return
	var west := workers[0]
	var east := workers[1]
	for zone: Dictionary in lab.terrain.site.zones: zone["active"] = false # no work to find

	# An open patch for the lane near the commander.
	var home := _cell_of(commander)
	var people := PackedByteArray()
	people.resize(lab.terrain.size.x * lab.terrain.size.y)
	var column_people := PackedByteArray()
	column_people.resize(lab.terrain.size.x)
	for y: int in range(lab.terrain.size.y):
		for x: int in range(lab.terrain.size.x):
			if site.siege_people_block(Vector2i(x, y), []):
				people[lab.terrain.index(Vector2i(x, y))] = 1
				column_people[x] = 1
	var origin := Vector2i(-1, -1)
	for radius: int in range(6, 80):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if origin.x >= 0 or maxi(absi(dx), absi(dy)) != radius: continue
				if _open_patch(home + Vector2i(dx, dy), people, column_people): origin = home + Vector2i(dx, dy)
		if origin.x >= 0: break
	if not check(origin.x >= 0, "the trial Site has an open patch for the lane", [home, lab.terrain.size]): return
	if lab.terrain.static_blocked.is_empty(): lab.terrain.static_blocked.resize(lab.terrain.size.x * lab.terrain.size.y)
	var lane: Array[Vector2i] = []
	for x: int in range(origin.x, origin.x + LANE):
		lane.append(Vector2i(x, origin.y))
		for y: int in range(lab.terrain.size.y):
			if y != origin.y: lab.terrain.static_blocked[lab.terrain.index(Vector2i(x, y))] = 1
	# Eight steps from each end of the lane and off each other's way, so both set out on a route through the lane at once.
	var starts := {west: Vector2i(origin.x - 6, origin.y - 2), east: Vector2i(origin.x + LANE + 5, origin.y - 2)}
	var goals := {west: Vector2i(origin.x + LANE + 5, origin.y + 2), east: Vector2i(origin.x - 6, origin.y + 2)}
	for walker: int in [west, east]:
		if not check(_station(walker, starts[walker]), "worker %d is stationed at %s" % [walker, starts[walker]]): return
	if not check(_tick(30), "the stationed workers settle with no fault"): return
	for walker: int in [west, east]:
		if not check(_cell_of(walker) == starts[walker], "worker %d stands at %s" % [walker, starts[walker]], _cell_of(walker)): return
	# The depot just past the west worker's end; the east worker's target a resource of the Site.
	var depot: Vector2i = goals[west] + Vector2i(1, 0)
	lab.terrain.site["depot_cell"] = lab.terrain.index(depot)
	var resource_key := ""
	for at: Variant in lab.terrain.resources_at.keys():
		var keys: Array = lab.terrain.resources_at[at]
		if not keys.is_empty():
			resource_key = str(keys[0])
			break
	if not check(not resource_key.is_empty(), "the trial Site has a resource"): return

	var previous := lab.controlled_person_id()
	lab.terrain.site["controlled_person_id"] = commander
	var dispatched: Array[int] = [west, east]
	var assigned: Dictionary = controller.work_team.assign(owner, dispatched, commander)
	lab.terrain.site["controlled_person_id"] = previous
	if not check(bool(assigned.get("ok", false)), "the two are dispatched through the work team", assigned): return
	var targets := {west: "depot", east: resource_key}
	for walker: int in [west, east]:
		var person: Dictionary = controller.work_team._person(walker)
		person.row["work_task"] = {"version": 1, "zone": -1, "target": targets[walker], "action": "harvest",
			"work_cell": lab.terrain.index(goals[walker]), "cell": lab.terrain.index(starts[walker]),
			"mode": "travel", "progress": 0.0, "status": "test travel"}

	var arrived := {}
	var refused := {}
	var aside := {}
	var stuck := 0
	var trail: Array = []
	for round: int in range(160):
		if not check(_tick(10), "the Site steps with no latched fault"): return
		var both_waiting := true
		var notes: Array = []
		var asides: Variant = controller.work_team.get("_aside")
		for walker: int in [west, east]:
			var person: Dictionary = controller.work_team._person(walker)
			var task: Dictionary = person.row.get("work_task", {})
			if Vector2i(person.cell) == goals[walker]: arrived[walker] = round
			if str(task.get("status", "")) == WAITING: refused[walker] = true
			if asides is Dictionary and asides.has(walker): aside[walker] = asides[walker]
			if arrived.has(walker) or controller.work_team._moving(person) or str(task.get("status", "")) != WAITING: both_waiting = false
			notes.append("%d:%s %s" % [walker, str(person.cell), str(task.get("status", "-"))])
		var note := " | ".join(notes)
		if trail.is_empty() or str(trail.back()).get_slice("@", 0) != note: trail.append("%s@%d" % [note, round])
		stuck = stuck + 1 if both_waiting else 0
		if arrived.size() == 2: break
		if not check(stuck < 30, "the two workers stand in the lane for good", {"lane": [lane[0], lane.back()], "trail": trail.slice(maxi(0, trail.size() - 12))}): return
	if not check(refused.has(west) and refused.has(east), "both workers met: each found no way at least once", {"refused": refused.keys(), "trail": trail.slice(0, 30)}): return
	if not check(aside.has(east) and not aside.has(west), "the larger person id gave way", {"aside": aside, "trail": trail.slice(0, 30)}): return
	if not check(not lane.has(aside[east]), "he stepped aside out of the lane", aside[east]): return
	if not check(arrived.size() == 2, "both arrive", {"arrived": arrived, "trail": trail.slice(maxi(0, trail.size() - 20))}): return
	print("SITE_WORK_GIVE_WAY_CROWD_PASS: %d checks; west arrived in round %d, east in round %d, east stepped aside to %s" % [checks, int(arrived[west]), int(arrived[east]), aside[east]])
	quit(0)
