extends SceneTree
## 讓出交庫位 (2026-12-09) on a crowd Site, and the pocket check of SiteRuntime._reachable_work.
## Found in the 12/09 soak's 37-person town: four workers who had deposited and found no more work stood on the four
## cells beside the depot for hours; nobody else could deliver, and every carrier searched the whole Site for the depot
## once a game minute.
## Here, on a trial crowd Site with no work zone: four dispatched workers stand on the four cells beside the depot and a
## fifth two cells east of it.
## - Before they are dispatched the depot is sealed: _reachable_work answers "none" with the pocket check after a handful
##   of probes, and the same without it after searching the Site.
## - Dispatched, each of the four finds no work and steps one cell away: straight out, and the east one (whose straight
##   cell the fifth holds) to the side. The fifth, two cells away, stays.
## - With the cells free _reachable_work finds the same deposit cell with the pocket check and without.
## - Nobody moves again in the following game minutes; no step fault is latched.
## Args: --crowd --crowd-test <token> --crowd-atlas-root <root>; `--patch=<res script>|<file>` for the red run.
## Prints SITE_DEPOT_YIELD_CROWD_PASS / _FAIL.
const DT := 1.0 / 30.0
const Runtime = preload("res://scripts/terrain_lab/site_runtime.gd")

var lab: TerrainLab
var controller: SiteController
var site: Node
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String, details: Variant = null) -> bool:
	checks += 1
	if not ok:
		printerr("SITE_DEPOT_YIELD_CROWD_FAIL: ", label, " ", str(details) if details != null else "")
		print("SITE_DEPOT_YIELD_CROWD_FAIL: ", label)
		quit(2)
	return ok

func _tick(count: int) -> bool:
	for step in range(count):
		lab._process(DT)
		controller.person_actions.settle_after_contacts()
		if not controller._original_step_fault.is_empty():
			printerr("SITE_DEPOT_YIELD_CROWD latched frame fault: ", controller._original_step_fault)
			return false
	return true

func _cell_of(identity: int) -> Vector2i:
	var person: Dictionary = controller.work_team._person(identity)
	return Vector2i(-1, -1) if person.is_empty() else Vector2i(person.cell)

func _station(identity: int, cell: Vector2i) -> bool:
	var native := int(site.crowd.soldier_index(identity))
	return native >= 0 and bool(site.set_soldier_fields(native, {"px": cell.x + 0.5, "py": cell.y + 0.5})) and bool(site.siege_approach_step(identity, cell))

## An open cell for the depot: it and every cell within three steps walkable, without a feature, with nobody on it.
func _open_depot(around: Vector2i) -> Vector2i:
	for radius: int in range(3, 24):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius: continue
				var depot := around + Vector2i(dx, dy)
				var open := true
				for oy: int in range(-3, 4):
					for ox: int in range(-3, 4):
						if absi(ox) + absi(oy) > 3: continue
						var cell := depot + Vector2i(ox, oy)
						if not lab.terrain.is_walkable(cell) or int(lab.terrain.feature_at[lab.terrain.index(cell)]) != 0 or not lab.terrain.resources_at.get(lab.terrain.index(cell), []).is_empty() \
								or site.siege_people_block(cell, []): open = false
				for direction: Vector2i in TerrainData.DIRECTIONS:
					if not lab.terrain.can_step(depot, depot + direction) or not lab.terrain.can_step(depot + direction, depot + direction * 2): open = false
				if open: return depot
	return Vector2i(-1, -1)

## _reachable_work's answer and how many cells it asked `inner` about, with the pocket check or without.
func _reach(from: Vector2i, candidates: Array[Vector2i], inner: Callable, pocket: bool) -> Array:
	var count := [0]
	var counted := func(cell: Vector2i) -> bool:
		count[0] += 1
		return bool(inner.call(cell))
	Runtime.reach_pocket_test_enabled = pocket
	var found: Vector2i = Runtime._reachable_work(lab.terrain, from, candidates, counted)
	Runtime.reach_pocket_test_enabled = true
	return [found, int(count[0])]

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
		print("SITE_DEPOT_YIELD_CROWD patched %s with %s" % [pair[0], pair[1]])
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
		if int(identity) != commander and int(identity) != lab.controlled_person_id() and not site._actors.has(int(identity)) and workers.size() < 5: workers.append(int(identity))
	if not check(workers.size() == 5, "five ordinary crowd people of the commander's team", [team.person_ids, commander]): return
	for zone: Dictionary in lab.terrain.site.zones: zone["active"] = false # no work to find
	var depot := _open_depot(_cell_of(commander))
	if not check(depot.x >= 0, "the trial Site has an open place for a depot"): return
	lab.terrain.site["depot_cell"] = lab.terrain.index(depot)
	var beside: Array[Vector2i] = [depot + Vector2i.UP, depot + Vector2i.RIGHT, depot + Vector2i.DOWN, depot + Vector2i.LEFT]
	var fifth := depot + Vector2i(2, 0)
	for at: int in range(4):
		if not check(_station(workers[at], beside[at]), "a worker is stationed beside the depot", beside[at]): return
	if not check(_station(workers[4], fifth), "the fifth is stationed two cells east of the depot", fifth): return
	if not check(_tick(20), "the stationed people settle with no fault"): return
	for at: int in range(4):
		if not check(_cell_of(workers[at]) == beside[at], "the worker stands beside the depot", [_cell_of(workers[at]), beside[at]]): return
	if not check(_cell_of(workers[4]) == fifth, "the fifth stands two cells east", _cell_of(workers[4])): return

	# The sealed depot: the same "none", after a handful of probes instead of a search of the Site.
	var candidates: Array[Vector2i] = [depot]
	candidates.append_array(beside)
	var asker: Dictionary = controller.work_team._person(workers[4])
	var sealed_fast: Array = _reach(fifth, candidates, controller.work_team._search_occupied(asker.owner, int(asker.unit), {}), true)
	var sealed_slow: Array = _reach(fifth, candidates, controller.work_team._search_occupied(asker.owner, int(asker.unit), {}), false)
	if not check(sealed_fast[0] == Vector2i(-1, -1) and sealed_slow[0] == Vector2i(-1, -1), "a depot with a person on each cell beside it is out of reach, with the pocket check and without", [sealed_fast, sealed_slow]): return
	if not check(int(sealed_fast[1]) <= 16 and int(sealed_slow[1]) >= 200, "the pocket check answers after a handful of probes; the search asks about the Site", [sealed_fast[1], sealed_slow[1]]): return

	# Dispatched with no work to find, the four beside the depot step away; the fifth stays.
	var previous := lab.controlled_person_id()
	lab.terrain.site["controlled_person_id"] = commander
	var assigned: Dictionary = controller.work_team.assign(owner, workers, commander)
	lab.terrain.site["controlled_person_id"] = previous
	if not check(bool(assigned.get("ok", false)), "the five are dispatched through the work team", assigned): return
	var left := false
	for round: int in range(40):
		if not check(_tick(15), "the Site steps with no latched fault"): return
		left = true
		for at: int in range(4):
			var cell := _cell_of(workers[at])
			var person: Dictionary = controller.work_team._person(workers[at])
			if absi(cell.x - depot.x) + absi(cell.y - depot.y) <= 1 or controller.work_team._moving(person): left = false
		if left: break
	var cells: Array[Vector2i] = []
	for identity: int in workers: cells.append(_cell_of(identity))
	if not check(left, "the four idle workers leave the cells beside the depot", cells): return
	if not check(cells[0] == depot + Vector2i(0, -2) and cells[2] == depot + Vector2i(0, 2) and cells[3] == depot + Vector2i(-2, 0), "three step straight out", cells): return
	if not check(cells[1] == depot + Vector2i(1, 1), "the east one, whose straight cell is held, steps to the side", cells): return
	if not check(cells[4] == fifth, "the fifth, two cells away, stays", cells): return
	for identity: int in workers:
		if not check(controller.work_team.is_assigned(identity), "every worker is still dispatched", identity): return

	# With the cells free the depot is found, the same cell either way.
	asker = controller.work_team._person(workers[4])
	var open_fast: Array = _reach(fifth, candidates, controller.work_team._search_occupied(asker.owner, int(asker.unit), {}), true)
	var open_slow: Array = _reach(fifth, candidates, controller.work_team._search_occupied(asker.owner, int(asker.unit), {}), false)
	if not check(open_fast[0] == open_slow[0] and open_fast[0] == depot + Vector2i.RIGHT, "with the cells free the nearest deposit cell is found, with the pocket check and without", [open_fast, open_slow]): return

	# Two cells from the depot nobody moves again.
	if not check(_tick(240), "eight more game minutes with no latched fault"): return
	for at: int in range(5):
		if not check(_cell_of(workers[at]) == cells[at], "nobody moves again", [at, _cell_of(workers[at]), cells[at]]): return
	print("SITE_DEPOT_YIELD_CROWD_PASS: %d checks; sealed depot %d probes with the pocket check, %d without" % [checks, int(sealed_fast[1]), int(sealed_slow[1])])
	quit(0)
