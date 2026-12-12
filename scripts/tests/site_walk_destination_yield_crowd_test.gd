extends SceneTree
## A worker with nothing to do steps off the cell a waiting walk must end on (SiteWorkTeam._leave_walk_destination,
## 2026-12-13). Found in the soak's captain village on day 335: a resident walking home stood at the top of the village's
## one ramp for days, because a worker waiting for a field to grow again stood on his door's slot; nobody else could
## cross the ramp, and a game day took 1,100 s.
## Here, on a trial crowd Site with no work zone (fixture as site_depot_yield_crowd_test): one person of the commander's
## team walks to an open cell (SitePersonActions.begin_cart_walk) and another is stationed on that cell first.
## - The walker is refused his end and waits (WAIT_OCCUPANCY) beside it.
## - The stationed one is dispatched through the work team, finds no work and steps one cell off the walker's end.
## - The walker then arrives; no step fault is latched.
## At dc2f0764 the worker stayed on the cell and the walker waited for good (fails "the worker steps one cell off the walk's end").
## Args: --crowd --crowd-test <token> --crowd-atlas-root <root>; `--patch=<res script>|<file>` (repeatable) for the red run.
## Prints SITE_WALK_DESTINATION_YIELD_CROWD_PASS / _FAIL.
const DT := 1.0 / 30.0

var lab: TerrainLab
var controller: SiteController
var site: Node
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String, details: Variant = null) -> bool:
	checks += 1
	if not ok:
		printerr("SITE_WALK_DESTINATION_YIELD_CROWD_FAIL: ", label, " ", str(details) if details != null else "")
		print("SITE_WALK_DESTINATION_YIELD_CROWD_FAIL: ", label)
		quit(2)
	return ok

func _tick(count: int) -> bool:
	for step in range(count):
		lab._process(DT)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			printerr("SITE_WALK_DESTINATION_YIELD_CROWD latched frame fault: ", controller._original_step_fault)
			return false
	return true

func _cell_of(identity: int) -> Vector2i:
	var person: Dictionary = controller.person_actions._person(identity, false)
	return Vector2i(-1, -1) if person.is_empty() else Vector2i(person.cell)

func _station(identity: int, cell: Vector2i) -> bool:
	var native := int(site.crowd.soldier_index(identity))
	return native >= 0 and bool(site.set_soldier_fields(native, {"px": cell.x + 0.5, "py": cell.y + 0.5})) and bool(site.siege_approach_step(identity, cell))

## An open cell: it and every cell within three steps walkable, without a feature or resource, with nobody on it.
func _open_cell(around: Vector2i) -> Vector2i:
	for radius: int in range(4, 24):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius: continue
				var centre := around + Vector2i(dx, dy)
				var open := true
				for oy: int in range(-3, 4):
					for ox: int in range(-3, 4):
						if absi(ox) + absi(oy) > 3: continue
						var cell := centre + Vector2i(ox, oy)
						if not lab.terrain.is_walkable(cell) or int(lab.terrain.feature_at[lab.terrain.index(cell)]) != 0 or not lab.terrain.resources_at.get(lab.terrain.index(cell), []).is_empty() \
								or site.siege_people_block(cell, []): open = false
				for direction: Vector2i in TerrainData.DIRECTIONS:
					if not lab.terrain.can_step(centre, centre + direction) or not lab.terrain.can_step(centre + direction, centre + direction * 2): open = false
				if open: return centre
	return Vector2i(-1, -1)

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
		print("SITE_WALK_DESTINATION_YIELD_CROWD patched %s with %s" % [pair[0], pair[1]])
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
	var people: Array[int] = []
	for identity: Variant in team.person_ids:
		if int(identity) != commander and int(identity) != lab.controlled_person_id() and not site._actors.has(int(identity)) and people.size() < 2: people.append(int(identity))
	if not check(people.size() == 2, "two ordinary crowd people of the commander's team", [team.person_ids, commander]): return
	var walker := people[0]
	var worker := people[1]
	for zone: Dictionary in lab.terrain.site.zones: zone["active"] = false # no work to find
	var end := _open_cell(_cell_of(commander))
	if not check(end.x >= 0, "the trial Site has an open cell to walk to"): return
	var actions: RefCounted = controller.person_actions

	# The walk begins with its end free; then the worker is stationed on that end.
	var begun: Dictionary = actions.begin_cart_walk(walker, end, commander)
	if not check(bool(begun.get("ok", false)), "the walk to the open cell begins", begun): return
	if not check(_station(worker, end), "the worker is stationed on the walk's end", end): return
	var waited := false
	for round: int in range(40):
		if not check(_tick(15), "the Site steps with no latched fault"): return
		var job: Dictionary = actions._jobs.get(str(walker), {})
		if str(job.get("paused", "")) == "WAIT_OCCUPANCY" and _cell_of(walker) != end and not bool(actions._person(walker, false).moving): waited = true
		if waited and round >= 8: break
	if not check(_cell_of(worker) == end, "the worker stands on the walk's end", [_cell_of(worker), end]): return
	if not check(waited, "the walker is refused his end and waits", [_cell_of(walker), actions._jobs.get(str(walker), {}).get("paused")]): return

	# Dispatched with no work to find, the worker steps off; the walker arrives.
	var previous := lab.controlled_person_id()
	lab.terrain.site["controlled_person_id"] = commander
	var dispatched: Array[int] = [worker]
	var assigned: Dictionary = controller.work_team.assign(owner, dispatched, commander)
	lab.terrain.site["controlled_person_id"] = previous
	if not check(bool(assigned.get("ok", false)), "the worker is dispatched through the work team", assigned): return
	var arrived := -1
	var stepped := Vector2i(-1, -1)
	for round: int in range(80):
		if not check(_tick(15), "the Site steps with no latched fault"): return
		if stepped.x < 0 and _cell_of(worker) != end: stepped = _cell_of(worker)
		if _cell_of(walker) == end:
			arrived = round
			break
	if not check(stepped.x >= 0 and absi(stepped.x - end.x) + absi(stepped.y - end.y) == 1, "the worker steps one cell off the walk's end", [stepped, end]): return
	if not check(arrived >= 0, "the walker reaches the cell the worker held", {"walker": _cell_of(walker), "worker": _cell_of(worker), "end": end, "job": actions._jobs.get(str(walker), {}).get("paused")}): return
	if not check(controller.work_team.is_assigned(worker), "the worker is still dispatched", worker): return
	print("SITE_WALK_DESTINATION_YIELD_CROWD_PASS: %d checks; the worker stepped to %s, the walker arrived %d rounds later" % [checks, stepped, arrived])
	quit(0)
