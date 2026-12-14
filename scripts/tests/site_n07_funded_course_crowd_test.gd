extends "res://scripts/tests/site_nation_first_earned_base.gd"
## First N07 by a funded course on the native crowd, by real whole-Lab points (2026-12-03). It replaces
## site_n07_funded_lesson_terminal_point_test, whose GD army stepped the retired grid simulation and whose terminal
## contract was the GD contact-job prefix. Prior-world inputs only: the Family knows F07 and the controlled teacher has
## learned it; the nation knows N01 and N02. Two students, one finite 4-grain source, 300 s and 2 grain per seat; the
## first completed seat earns N07, the second is an ordinary seat of the same order; cold save keeps it all.

func _station(f: Dictionary, identity: int, cell: Vector2i) -> void:
	var lab: TerrainLab = f.lab
	var native := int(lab.crowd_site.crowd.soldier_index(identity))
	_check(native >= 0 and lab.crowd_site.set_soldier_fields(native, {"px": cell.x + 0.5, "py": cell.y + 0.5}), "Crowd fixture station of the same native person")
	var held: bool = lab.crowd_site.siege_approach_step(identity, cell)
	if not held: print("N07_CROWD_DIAG hold refused: " + str(_hold_facts(f, identity, cell)))
	_check(held, "The stationed person holds the camp contact")

## Failure detail only: what native sees at a refused station hold.
func _hold_facts(f: Dictionary, identity: int, cell: Vector2i) -> Dictionary:
	var lab: TerrainLab = f.lab
	var native := int(lab.crowd_site.crowd.soldier_index(identity))
	var sharers: Array = []
	for other: Variant in lab.crowd_site._index_by_id:
		var j := int(lab.crowd_site._index_by_id[other])
		var values: PackedFloat64Array = lab.crowd_site.crowd.get_soldier_state(j)
		if int(other) != identity and values.size() > 15 and floori(values[14]) == cell.x and floori(values[15]) == cell.y: sharers.append(int(other))
	var own: PackedFloat64Array = lab.crowd_site.crowd.get_soldier_state(native)
	return {"native": native, "ground": Vector2(own[14], own[15]) if own.size() > 15 else Vector2.ZERO, "sharers": sharers,
		"escort": Array(lab.crowd_site.crowd.controlled_step_state(native)), "siege": Array(lab.crowd_site.crowd.siege_person_state(native)),
		"feature": int(f.data.feature_at[f.data.index(cell)]), "walkable": f.data.is_walkable(cell), "person": lab.crowd_site.siege_original_person(identity).get("cell"),
		"siege_people": lab.site_controller.vehicles._siege_people_except(cell, {identity: true}), "absent": Array(lab.crowd_site.crowd.site_person_absent_state(native))}

## The seated student leaves the contact for the next seat: a fixture placement on a free open cell near the team's hold
## centre (the same native person; not navigation proof).
func _move_aside(f: Dictionary, identity: int, camp: Vector2i) -> void:
	var lab: TerrainLab = f.lab
	var taken := {}
	for other: Variant in lab.crowd_site._index_by_id:
		var values: PackedFloat64Array = lab.crowd_site.crowd.get_soldier_state(int(lab.crowd_site._index_by_id[other]))
		if values.size() > 15: taken[Vector2i(floori(values[14]), floori(values[15]))] = true
	for radius: int in range(3, 8):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if absi(dx) + absi(dy) != radius: continue
				var spot: Vector2i = camp + Vector2i(dx, dy)
				if not f.data.contains(spot) or not f.data.is_walkable(spot) or int(f.data.feature_at[f.data.index(spot)]) != 0 or taken.has(spot): continue
				lab.crowd_site.crowd.cancel_siege_step(int(lab.crowd_site.crowd.soldier_index(identity)))
				_check(lab.crowd_site.set_soldier_fields(int(lab.crowd_site.crowd.soldier_index(identity)), {"px": spot.x + 0.5, "py": spot.y + 0.5}), "The seated student steps aside")
				return
	_check(false, "A free open cell near the camp takes the seated student")

## The students' team stands near the camp (as a player brings it there): its HOLD centre moves beside the camp and
## real points run until nobody walks. At least one point runs: a placement only looks still before the next step.
func _team_near_camp(f: Dictionary, camp: Vector2i) -> void:
	var lab: TerrainLab = f.lab
	var owner: Variant = lab.crowd_site.person_owner(int(f.team.combat_identity(0)))
	_check(owner != null, "The students' team is a native crowd team")
	var centre := Vector2i(-1, -1)
	for offset: Vector2i in [Vector2i(0, 3), Vector2i(3, 0), Vector2i(0, -3), Vector2i(-3, 0), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(3, -3), Vector2i(-3, -3)]:
		var spot: Vector2i = camp + offset
		if centre.x < 0 and f.data.contains(spot) and f.data.is_walkable(spot) and int(f.data.feature_at[f.data.index(spot)]) == 0: centre = spot
	_check(centre.x >= 0, "An open hold centre lies three cells from the camp")
	lab.crowd_site.set_formation_fields(int(owner.formation_index), {"cx": centre.x + 0.5, "cy": centre.y + 0.5,
		"origin_x": centre.x + 0.5, "origin_y": centre.y + 0.5, "goal_x": centre.x + 0.5, "goal_y": centre.y + 0.5})
	for settle: int in 1200:
		if settle >= 2 and owner.moving_member_count() == 0: break
		_earned_true_step(f)
	_check(owner.moving_member_count() == 0, "The students' team stands near the camp: %d walking" % owner.moving_member_count())

func _camp_contacts(f: Dictionary, camp: Vector2i, require_two: bool = true) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var cell: Vector2i = camp + side
		if f.data.contains(cell) and f.data.is_walkable(cell) and f.data.can_step(cell, camp): cells.append(cell)
	if require_two: _check(cells.size() >= 2, "The camp has two legal contacts for teacher and student")
	return cells

func _run() -> void:
	var f := _earned_fixture("N07")
	var lab: TerrainLab = f.lab
	var data: TerrainData = f.data
	var actions: SitePersonActions = f.actions
	var orders: SiteEquipmentOrders = f.orders
	_check(lab.crowd_site != null and lab.crowd_site.active, "The funded course runs on the native crowd")
	var teacher := int(f.control)
	var students: Array[int] = [f.team.combat_identity(0), f.team.combat_identity(1)]
	f.nation.technology.known = ["N01", "N02"] # Named prior institutional archive, never the earned target.
	var refs: Array = []
	for identity: int in [teacher, students[0], students[1]]:
		refs.append({"site_id": str(data.site.id), "person_id": identity, "path": "", "label": "原國家兩有限技藝名額", "age_years": -1})
	_check(lab.site_controller.family_continuity.register_members(refs, true, teacher).ok and lab.site_controller.family_continuity.appoint_head(teacher, teacher).ok,
		"The teacher heads the registered Family of teacher and students")
	data.site.family = actions._technology_candidate()
	data.site.family.technology = Technology.empty_scope_record(str(data.site.id))
	data.site.family.technology.known = ["F07"] # Named prior cold teaching archive.
	lab.character.technology = Technology.learned_candidate({}, "F07") # Named existing actual teacher, not the earned target.
	_check(Technology.learned(actions._body_get(actions._person(teacher, false), "technology"), "F07"), "The controlled teacher has learned F07 (read through the crowd owner)")
	_check(actions.prepare_scope_technology(teacher, teacher, "N07", "n1").ok, "True original first N07 prepare, never initial known")
	var opened: Dictionary = orders.request_funded_course(teacher, "n1", str(f.warehouse), teacher, students, "F07")
	_check(opened.ok, "The nation opens a two-seat funded F07 course: " + str(opened))
	var order_id: String = str(opened.order_id)
	var entrance: Vector2i = data.cell_from_index(int(data.site.features[str(f.warehouse)].entrance))
	_check(_earned_place_controlled(lab, entrance), "The donor reaches the actual Warehouse contact")
	var reserve: Dictionary = _fund(lab, order_id, {"grain": 4}, str(f.warehouse))
	var order: Dictionary = f.nation.technology_operations.public_orders[order_id]
	_check(order.payload.source.cap == {"grain": 4} and order.payload.source.spent == {"grain": 4} and int(reserve.cargo.get("grain", 0)) == 4,
		"The donor funds only these two finite seats into the actual Warehouse")
	# The stipend rule: the teacher receives it standing on the reserve Warehouse door, while teacher and student both stand
	# one legal step beside the camp. As the retired GD fixture did, the prior-world camp lies beside the Warehouse door
	# (a fixture of the starting world, not a runtime camp move or a cost bypass).
	var door: Vector2i = entrance
	var camp := Vector2i(-1, -1)
	for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var candidate: Vector2i = door + side
		if camp.x < 0 and data.contains(candidate) and data.is_walkable(candidate) and int(data.feature_at[data.index(candidate)]) == 0 and data.can_step(candidate, door) 			and _camp_contacts(f, candidate, false).filter(func(cell: Vector2i) -> bool: return cell != door).size() >= 1: camp = candidate
	_check(camp.x >= 0, "A starting camp cell lies beside the Warehouse door with a second free contact")
	data.site.depot_cell = data.index(camp)
	var contacts: Array[Vector2i] = [door]
	for cell: Vector2i in _camp_contacts(f, camp, false):
		if cell != door: contacts.append(cell)
	_check(_earned_place_controlled(lab, contacts[0]), "The teacher reaches the Warehouse door beside the camp")
	var teacher_cargo := int(actions._person(teacher).cargo.get("grain", 0))
	var inventory: Dictionary = data.site.inventory.duplicate(true)
	var next_item := int(data.site.next_item)
	for at: int in students.size():
		var identity: int = students[at]
		for other: int in students:
			if other != identity and actions._person(other, false).get("cell") == contacts[1]: _move_aside(f, other, camp)
		_station(f, identity, contacts[1])
		_check(lab.crowd_site.siege_approach_step(teacher, contacts[0]), "The teacher holds the camp contact")
		_team_near_camp(f, camp)
		_check(actions._person(identity).cell == contacts[1] and actions._person(teacher).cell == contacts[0], "Teacher and student still stand at the camp")
		_check(not Technology.learned(actions._body_get(actions._person(identity), "technology"), "F07"), "The student has not learned F07")
		var before := _earned_bytes(f)
		var refused: Dictionary = orders.begin_funded_course(identity, "n1", order_id, identity)
		_check(not refused.ok and refused.code == "NO_AUTHORITY" and _earned_bytes(f) == before, "Only the controlled person orders the course; nothing changes on refusal")
		var started: Dictionary = orders.begin_funded_course(teacher, "n1", order_id, identity)
		_check(started.ok, "The funded seat starts a real 300-second lesson: " + str(started))
		var job: Dictionary = actions._jobs[str(teacher)]
		_check(job.kind == "technology_lesson" and is_equal_approx(float(job.duration), 300.0) and job.get("nation_course_id") == order_id, "The lesson job carries the funded order")
		var points := 0
		var world := 0.0
		while actions.is_busy(teacher):
			world += float(_earned_true_step(f).game_seconds)
			points += 1
			if points >= 4000: # failure detail only
				print("N07_CROWD_DIAG points %d: %s" % [points, str({"elapsed": job.get("elapsed"), "paused": job.get("paused"), "world": world,
					"context": actions._technology_lesson_context(job), "requests": actions.work_requests(0.5), "teacher_fatigue": actions._body_get(actions._person(teacher, false), "fatigue"),
					"student_fatigue": actions._body_get(actions._person(identity, false), "fatigue"), "last_refused": lab.get_meta(&"last_refused_result", {})})])
			if points >= 4000: break
		_check(points < 4000, "The funded lesson ends in finite real points")
		var interrupted := {}
		if float(job.elapsed) < 300.0 - 0.0001: interrupted = {"context": actions._technology_lesson_context(job), "last_refused": lab.get_meta(&"last_refused_result", {})}
		_check(is_equal_approx(float(job.elapsed), 300.0) and world >= 300.0 - 0.0001 and Technology.learned(actions._body_get(actions._person(identity), "technology"), "F07"),
			"All 300 seconds by real whole-Lab points, and only then the student learns F07: " + str({"elapsed": job.elapsed, "world": world, "interrupted": interrupted}))
		_check(Technology.scope_known(f.nation.technology, "N07"), "The first completed funded seat earns N07 (the second keeps it)")
		_check(int(reserve.cargo.get("grain", 0)) == 4 - 2 * (at + 1) and int(actions._person(teacher).cargo.get("grain", 0)) == teacher_cargo + 2 * (at + 1),
			"Exactly two grain per completed seat move from the Warehouse source to the teacher")
		before = _earned_bytes(f)
		_check(not orders.begin_funded_course(teacher, "n1", order_id, identity).ok and _earned_bytes(f) == before, "The same accepted seat cannot replay payment, learning or research")
	_check(order.status == "complete" and order.receipts.size() == 2, "Two receipts complete the order: " + str({"status": order.status, "receipts": order.receipts.size()}))
	_check(int(data.site.next_item) == next_item, "The course makes no item")
	# Real points run the settlement's meals, so grain may only go down; nothing else in the depot changes.
	var changed := {}
	for resource: String in inventory:
		var now := int(data.site.inventory.get(resource, 0))
		if (resource == "grain" and now > int(inventory[resource])) or (resource != "grain" and now != int(inventory[resource])): changed[resource] = [inventory[resource], now]
	_check(changed.is_empty(), "The course spends no depot stock (meals may eat grain): " + str(changed))
	var project: Dictionary = f.nation.technology.projects[0]
	_check(project.closed and project.receipts.size() == 1 and project.budget.payments.size() == 1 and project.budget.cap == {"grain": 4} and project.budget.spent == {"grain": 2},
		"One first funded course is the research phase; the second seat is an ordinary seat of the same finite order")
	_earned_cold(f, "N07")
	_earned_finish()
	await process_frame
	print("N07_FUNDED_COURSE_CROWD_PASS: checks=", checks, "; prior F07 teacher, two funded seats on the native crowd by real whole-Lab points, 2 grain each, first seat earns N07, cold save")
	quit(0)
