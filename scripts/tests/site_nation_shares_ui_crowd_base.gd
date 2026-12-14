extends "res://scripts/tests/site_nation_shares_ui_earned_base.gd"
## N03 aid / N09 tax earned through the actual Nation window on the native crowd (2026-12-03, Nekki 「依建議」 A). The
## starting background is the GD shares fixture's (a three-person team whose captain died in a past environmental event,
## so the original succession seated the controlled Actor); the scene then enters the native crowd as any legacy Site does
## on bind, and every later step, transfer, job and the cold save/load run on the crowd. Replaces the GD-army versions,
## whose whole-Lab steps ran the retired grid simulation.

func _after_nation_infrastructure(f: Dictionary) -> void:
	super._after_nation_infrastructure(f)
	var lab: TerrainLab = f.lab
	if lab.crowd_site == null:
		lab.crowd_site = TerrainLab.CrowdSiteScript.new()
		lab.crowd_site.name = "CrowdSite"
		lab.add_child(lab.crowd_site)
		lab.crowd_site.setup(lab)
	if not lab.crowd_site.active:
		var converted: Dictionary = lab.crowd_site.convert_existing()
		if converted.ok: converted = lab._region_write_converted_crowd_section()
		_check(converted.ok, "The original teams enter the native crowd: " + str(converted))

## The crowd owner of the recipients' team (the controlled captain's team).
func _crowd_team(f: Dictionary) -> Variant:
	return f.lab.crowd_site.person_owner(int(f.executor))

## Fixture station: the recipient stands on its Warehouse contact and holds it (the native station step), with at least
## one real point after the placement (a placement only looks still before the next step).
func _crowd_station(f: Dictionary, identity: int, cell: Vector2i) -> void:
	var lab: TerrainLab = f.lab
	var native := int(lab.crowd_site.crowd.soldier_index(identity))
	_check(native >= 0 and lab.crowd_site.set_soldier_fields(native, {"px": cell.x + 0.5, "py": cell.y + 0.5}), "Crowd fixture station of the same native recipient")
	_check(lab.crowd_site.siege_approach_step(identity, cell), "The recipient holds its Warehouse contact")
	var owner: Variant = _crowd_team(f)
	for settle: int in 600:
		if settle >= 1 and owner.moving_member_count() == 0: break
		_check(f.lab._advance_original_shared_step(TerrainLab.ACTION_STEP).ok, "Original shared point while the recipient settles")
	_check(f.actions._person(identity, false).get("cell") == cell, "The recipient still stands on its Warehouse contact")

func _shares_settle_starting_death(f: Dictionary) -> void:
	var captain_id: int = f.team.combat_identity(0)
	var points: int = 0
	while f.controller._pending_deaths.has(captain_id) or float(f.data.site.get("combat_left", 0.0)) > 0.0 or points < 4:
		_check(Time.get_ticks_msec() < deadline and points < 1000, "Original historical death/grace endpoints settle within a bounded legal caller")
		var step: Dictionary = f.lab._advance_original_shared_step(TerrainLab.ACTION_STEP)
		_check(step.get("ok", false) and step.get("completed", false) and float(step.get("game_seconds", 0.0)) > 0.0,
			"Original shared caller advances the starting life endpoint without fake clock: " + str(step))
		points += 1
		if points % 32 == 0: await process_frame
	var row: Dictionary = f.lab.crowd_site._records.get(captain_id, {})
	_check(not row.is_empty() and float(row.get("hp", 1.0)) <= 0.0 and row.get("loot_settled") == true, "Original death owner settles the starting captain's belongings: " + str({"row_hp": row.get("hp"), "loot_settled": row.get("loot_settled")}))
	var owner: Variant = _crowd_team(f)
	var state: Dictionary = f.lab.crowd_site.formation_state(int(owner.formation_index))
	_check(int(state.get("current_person", -1)) == int(f.control) and int(state.get("formal_person", -1)) == int(f.control),
		"The succession survives the crowd entry: the controlled Actor commands the recipients' team: " + str(state))

func _shares_capture_people(f: Dictionary, identities: Array[int]) -> Dictionary:
	var captured: Dictionary = {}
	for identity: int in identities:
		var person: Dictionary = f.actions._person(identity)
		_check(not person.is_empty() and person.owner is CrowdPersonOwner and float(person.hp) > 0.0 and person.owner.is_member(int(person.unit)),
			"Cold capture witnesses the actual living crowd recipient")
		captured[identity] = {"body": person.body, "cargo": person.cargo, "holder": person.holder,
			"cargo_values": person.cargo.duplicate(true), "holder_values": person.holder.duplicate(true), "grain": int(person.cargo.get("grain", 0)),
			"cell": person.cell, "team_id": int(person.owner.team_id), "logistics": bool(person.body.get("logistics", false))}
	return captured

func _shares_earned() -> void:
	var tech_id = _target_id()
	_check(tech_id in ["N03", "N09"] and bool(SharesCatalog.get_node(tech_id).get("enabled", false)), "Positive fixture requires Root's separately frozen isolated Catalog admission")
	var f = _nation_fixture(["N01", "N02"])
	f.lab.restore_only = false # Real active mode; original initializer is restoration-only.
	f.lab.simulation_speed = 4.0 # Existing public simulation control; no saved clock mutation.
	_check(f.lab.crowd_site != null and f.lab.crowd_site.active, "The fixture runs on the native crowd")
	await _shares_settle_starting_death(f)
	var owner: Variant = _crowd_team(f)
	var recipients: Array[int] = [int(f.executor), int(f.team.combat_identity(2))]
	_check(f.controller.order_team_logistics(owner, recipients, int(f.control), true).ok,
		"Actual controlled captain explicitly orders both living recipients to logistics")
	# The recipients stand on the Warehouse door's two contacts (the GD fixture deployed them there).
	var contacts: Array[Vector2i] = []
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
		var cell: Vector2i = f.entrance + direction
		if f.data.is_walkable(cell) and f.data.can_step(cell, f.entrance): contacts.append(cell)
		if contacts.size() == 2: break
	_check(contacts.size() == 2, "Two distinct actual neighboring stations can contact the original Warehouse")
	_earned_place_controlled_at(f, f.entrance)
	var captain_cell: Vector2i = f.lab.crowd_site.siege_original_person(int(f.control)).get("cell", Vector2i(-1, -1))
	# The donor contacts the Warehouse from its door or one legal step beside it (the stock contact rule); the crowd may
	# nudge the standing captain off the door cell while the team settles round it.
	_check(captain_cell == f.entrance or (absi(captain_cell.x - f.entrance.x) + absi(captain_cell.y - f.entrance.y) == 1 and f.data.can_step(captain_cell, f.entrance)),
		"The controlled captain stands at the Warehouse door: " + str([captain_cell, f.entrance]))
	for at: int in recipients.size(): _crowd_station(f, recipients[at], contacts[at])
	for identity: int in recipients:
		var actual: Dictionary = f.actions._person(identity)
		_check(actual.owner == owner and actual.body.get("logistics") == true and f.data.can_step(actual.cell, f.entrance)
			and absi(actual.cell.x - f.entrance.x) + absi(actual.cell.y - f.entrance.y) == 1,
			"Original recipient actually stands at its distinct legal Warehouse contact; route acceptance is excluded")
	var nation: Dictionary = f.data.site.equipment_nations.n1
	_check(not Technology.scope_known(nation.technology, tech_id), "Target knowledge is absent before every real operation")
	_check(f.actions.prepare_scope_technology(f.control, f.control, tech_id, "n1").ok
		and f.actions.request_scope_technology_consent(f.control, "nation", "n1", f.control).ok,
		"Original current national duty prepares the actual first project and original controlled executor")
	var person = f.actions._person(f.control)
	var stock = Stocks.storage(f.data, f.warehouse)
	var amount = 4 if tech_id == "N03" else 1
	person.cargo.clear() # Explicit finite initial donor stock; all following movement uses the real transfer.
	person.cargo.grain = amount
	stock.cargo.clear()
	var recipient_ids: Array[int] = recipients.duplicate()
	if tech_id != "N03": recipient_ids = [int(f.executor)] # Typed assignment, not an untyped ternary literal.
	for identity: int in recipient_ids:
		_check(f.actions._person(identity).cargo.is_empty(), "Actual receiving recipient starts with an empty holder")
	var dialog = _shares_dialog(f)
	_shares_choice(dialog, "reserve", f.warehouse)
	if tech_id == "N03":
		var list = dialog.find_child("NationOperation_people", true, false) as ItemList
		_check(list != null, "Actual aid window exposes the true multi-recipient list")
		for index: int in range(list.item_count):
			if recipient_ids.has(int(list.get_item_metadata(index))): list.select(index, false)
		_check(list.get_selected_items().size() == 2, "Exactly two actual living recipients are selected")
	else:
		_shares_choice(dialog, "recipient", recipient_ids[0])
	_shares_press(dialog, "aid" if tech_id == "N03" else "tax")
	var order_ids: Array[String] = []
	var ops: Dictionary = nation.technology_operations
	for key: String in ops.public_orders:
		if ops.public_orders[key].tech_id == tech_id: order_ids.append(key)
	_check(order_ids.size() == 1, "True original window creates exactly one finite target order")
	var order_id = order_ids[0]
	var order: Dictionary = ops.public_orders[order_id]
	_shares_refresh(dialog, order_id)
	_shares_quantity(dialog, amount)
	var before = _shares_bytes(f)
	_shares_press(dialog, "administration")
	_check(_shares_bytes(f) == before and not f.actions.is_busy(f.control), "UI refuses research before actual required transfers with zero body/source/job changes")
	_shares_press(dialog, "fund")
	_check(_shares_bytes(f) == before, "UI cannot transfer an unconsented finite source")
	_shares_press(dialog, "grant_source")
	_shares_press(dialog, "fund")
	_check(is_same(nation.technology_operations, ops) and is_same(ops.public_orders[order_id], order), "Original order and operations refs survive authorization and true funding")
	_check(int(person.cargo.get("grain", 0)) == 0 and int(stock.cargo.get("grain", 0)) == amount, "Actual original donor-to-Warehouse transaction conserves this finite grain")
	_check(not Technology.scope_known(nation.technology, tech_id) and not f.actions.is_busy(f.control), "Funding cannot award target knowledge or fake administrative work")
	for identity: int in recipient_ids:
		var receiving: Dictionary = f.actions._person(identity)
		var transfer_before: PackedByteArray = _shares_bytes(f)
		var physical: Dictionary = f.controller.vehicles.prepare_transfer("feature:" + str(f.warehouse), "person:" + str(identity),
			{"grain": 2 if tech_id == "N03" else 1}, [], int(stock.holder.version), int(receiving.holder.version), int(f.control))
		_check(physical.ok and _shares_bytes(f) == transfer_before, "Pure original transfer checks actual captain/logistics/contact/refs before the real UI commit: " + str(physical))
		_shares_choice(dialog, "recipient", identity)
		_shares_press(dialog, "share")
		_check(int(f.actions._person(identity).cargo.get("grain", 0)) == (2 if tech_id == "N03" else 1), "Original Warehouse delivers the exact physical share to the selected living holder")
		before = _shares_bytes(f)
		_shares_press(dialog, "share")
		_check(_shares_bytes(f) == before, "Same original share cannot replay or duplicate physical grain")
	_check(int(stock.cargo.get("grain", 0)) == 0 and order.status == "complete" and Orders._public_order_complete(order), "Only the actual required transfers complete this original order")
	_shares_press(dialog, "administration")
	_check(f.actions.is_busy(f.control), "Actual original administrative button starts the real 300-second PA job")
	var project = Technology.active_project(nation.technology)
	_check(project.budget.payments.size() == 1 and project.budget.spent == {"grain": amount}, "One original Scope payment witnesses already transferred grain without a second debit")
	await _shares_job_steps(f, 2.0)
	_check(f.actions.is_busy(f.control) and not Technology.scope_known(nation.technology, tech_id), "A true positive shared prefix advances actual work without early target knowledge")
	_check(f.actions.cancel(f.control).ok, "Original cancellation stops the real job while keeping the paid transfer history")
	_shares_press(dialog, "administration")
	_check(f.actions.is_busy(f.control) and Technology.active_project(nation.technology).budget.payments.size() == 1,
		"Actual original UI resumes the paid operation with an empty donor and no second payment")
	await _shares_job_steps(f)
	_check(Technology.scope_known(nation.technology, tech_id), "Only genuine full original effective work earns the initially unknown target: " + str({"last_refused": f.lab.get_meta(&"last_refused_result", {})}))
	var completed: Dictionary = nation.technology.projects.back()
	_check(completed.receipts.size() == 1 and is_equal_approx(float(completed.receipts[0].work_seconds), 300.0)
		and completed.budget.payments.size() == 1 and completed.budget.spent == {"grain": amount}, "Historical Scope has exactly one complete 300-second receipt and its original finite payment")
	before = _shares_bytes(f)
	_shares_press(dialog, "administration")
	_check(_shares_bytes(f) == before and not f.actions.is_busy(f.control), "Completed first research cannot repeat its old transfers or reward")
	dialog.queue_free()
	await process_frame
	var path = "user://nation_shares_crowd_" + tech_id + "_" + str(Time.get_ticks_usec()) + ".json"
	f.controller.save_path = path
	var saved: Dictionary = f.controller.save_to(path)
	_check(saved.ok, "Actual Controller captures current hot originals and strict Store accepts the completed state: " + str(saved))
	var old_people: Dictionary = _shares_capture_people(f, recipient_ids)
	var actor_id: int = int(f.lab.controlled_person_id())
	var actor_cargo: Dictionary = f.actions._person(actor_id).cargo.duplicate(true)
	var deceased_id: int = int(f.team.combat_identity(0))
	var deceased_remains: String = str(f.lab.crowd_site._records.get(deceased_id, {}).get("remains_id", ""))
	var cold: Dictionary = f.controller.load_from(path)
	_check(cold.ok and not is_same(f.lab.terrain, f.data), "Actual Controller full load and original TerrainLab bind rebuild a distinct cold graph: " + str(cold))
	_check(f.lab.crowd_site != null and f.lab.crowd_site.active, "The cold load binds the native crowd again")
	var restored_actions: SitePersonActions = f.controller.person_actions
	for identity: int in recipient_ids:
		var current: Dictionary = restored_actions._person(identity)
		var prior: Dictionary = old_people[identity]
		_check(not current.is_empty() and current.owner is CrowdPersonOwner and int(current.person_id) == identity and int(current.owner.team_id) == int(prior.team_id)
			and is_same(current.body, current.owner.combat_units[int(current.unit)]) and current.owner.is_member(int(current.unit)) and float(current.hp) > 0.0,
			"Actual cold query resolves the same saved identity in the current crowd graph")
		_check(not is_same(current.body, prior.body) and not is_same(current.cargo, prior.cargo) and not is_same(current.holder, prior.holder),
			"Cold bind rebuilds the row/body, cargo and holder refs rather than retaining the old hot graph")
		_check(current.cargo == prior.cargo_values and current.holder == prior.holder_values and int(current.cargo.get("grain", 0)) == int(prior.grain)
			and current.cell == prior.cell and bool(current.body.get("logistics", false)) == bool(prior.logistics),
			"Cold recipients preserve actual saved grain, items, logistics and physical stations: " + str({"cell": [current.cell, prior.cell], "grain": [current.cargo.get("grain", 0), prior.grain], "logistics": [current.body.get("logistics", false), prior.logistics]}))
		var state: Dictionary = f.lab.crowd_site.formation_state(int(current.owner.formation_index))
		_check(int(state.get("formal_person", -1)) == actor_id and int(state.get("current_person", -1)) == actor_id, "Restored captaincy refers to the same controlled person: " + str(state))
	_check(int(f.lab.controlled_person_id()) == actor_id and restored_actions._person(actor_id).cargo == actor_cargo, "Cold restore keeps the controlled person and its inventory")
	var deceased: Dictionary = f.lab.crowd_site._records.get(deceased_id, {})
	_check(not deceased.is_empty() and float(deceased.get("hp", 1.0)) <= 0.0 and deceased.get("loot_settled") == true and str(deceased.get("remains_id", "")) == deceased_remains,
		"Actual cold life owner preserves the settled initial captain's corpse/remains history")
	var restored: Dictionary = f.lab.terrain.site.equipment_nations.n1
	_check(Technology.scope_known(restored.technology, tech_id) and restored.technology.projects.back().receipts.size() == 1
		and restored.technology.projects.back().budget.spent == {"grain": amount}, "Original cold restore preserves unique knowledge, work receipt and finite payment")
	var restored_order: Dictionary = restored.technology_operations.public_orders[order_id]
	_check(restored_order.status == "complete" and Orders._public_order_complete(restored_order), "Original strict cold order retains its true physical-transfer lineage")
	var cold_before = var_to_bytes(f.lab.terrain.site)
	_check(not f.controller.person_actions.begin_nation_administration(f.lab.controlled_person_id(), "n1", order_id, "aid_order" if tech_id == "N03" else "tax").ok
		and var_to_bytes(f.lab.terrain.site) == cold_before, "Cold rebuilt original owner refuses historical work replay without state mutation")
	_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Remove only this fixture's exact unique user-save path")
	f.lab.queue_free()
	await process_frame

## The controlled captain on a cell, as the nation base's fixture station does (crowd placement plus real points).
func _earned_place_controlled_at(f: Dictionary, cell: Vector2i) -> bool:
	var lab: TerrainLab = f.lab
	var control := int(lab.controlled_person_id())
	if not lab.character.place(cell, true): return false
	var native := int(lab.crowd_site.crowd.soldier_index(control))
	if native < 0 or not lab.crowd_site.set_soldier_fields(native, {"px": cell.x + 0.5, "py": cell.y + 0.5}): return false
	for settle: int in 4:
		if not lab._advance_original_shared_step(TerrainLab.ACTION_STEP).ok: return false
	return lab.crowd_site.siege_original_person(control).get("cell") == cell

func _run() -> void:
	deadline = Time.get_ticks_msec() + 300000
	await _shares_earned()
	TerrainArmy.release_contact_source()
	await process_frame
	print(_target_id(), "_CROWD_UI_TRANSFERS_SHARED_WORK_COLD_EARNED_PASS: checks=", checks,
		"; target absent initially; actual Nation window, Warehouse holders, crowd whole-Lab points, cold bind on the crowd")
	quit(0)
