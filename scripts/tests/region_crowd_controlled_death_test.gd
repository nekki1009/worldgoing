extends SceneTree
## Crowd port of region_controlled_death_restriction (Nekki 2026-12-06 「批准」, old-test sweep §4).
## A new world binds its first Site as a live native crowd (the player is a neutral one-person captain team, 11/03).
## A mapped Region player_death of the controlled person whose destination is that Site must get the down-settlement
## permit: the real player consumer applies HP0 and the original down timer, true shared steps pay the down interval
## while the accepted event stays pending and immutable, then the remains and the Family pause follow.
## Before 12/06 the permit required mode backend "gd". A live crowd Site reports "native", so no permit was given and
## the World stood still (PLAYER_BARRIER at every step, the down timer never paid).
## Pure Travel extraction on a copy of the Site supplies only a valid arrival mapping; this is not a travel-arrival test.
## Run only with: --crowd --crowd-test <fresh_run_id>
## Output: REGION_CROWD_CONTROLLED_DEATH_PASS on success; quit(1) on any failure.
const Grid = preload("res://scripts/region_lab/region_grid.gd")
const Entry = preload("res://scripts/region_lab/region_entry.gd")
const Travel = preload("res://scripts/region_lab/region_travel.gd")
const EPS := 0.000001

var out := ""
var manifest_path := ""
var world_id := ""
var lab: TerrainLab
var controller: SiteController
var slot: RegionSaveSlot
var cold: TerrainLab
var owner_id := ""
var cold_id := ""
var event_id := ""
var identity := -1
var original_data: TerrainData
var original_items: Array = []
var original_cargo: Dictionary = {}
var original_holder_version := 0
var original_next_loot := 0
var accepted_effect: Dictionary = {}
var accepted_at := 0.0
var total_action := 0.0
var total_game := 0.0
var checks := 0
var failed := false
var finished := false
var last_world_exists := false
var last_world_bytes := PackedByteArray()
var report: Dictionary = {}

func _initialize() -> void:
	out = "res://.godot-temp/region_crowd_controlled_death/run_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	last_world_exists = FileAccess.file_exists(Entry.LAST_WORLD)
	if last_world_exists: last_world_bytes = FileAccess.get_file_as_bytes(Entry.LAST_WORLD)
	create_timer(300.0).timeout.connect(func() -> void: _finish(false, "300-second deadline"))
	_run.call_deferred()

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition: return true
	failed = true
	printerr("REGION_CROWD_CONTROLLED_DEATH_FAIL: ", message, " ", str(detail).left(4000))
	return false

func _down_seconds() -> float:
	return float(TerrainArmy.CombatTimings.POSE_SECONDS[&"down"])

func _freeze(scene: TerrainLab) -> void:
	scene.set_process(false)
	scene.set_process_input(false)
	scene.set_process_unhandled_input(false)
	scene.site_controller.set_process(false)
	scene.site_controller._auto_save_blocked = true
	for actor: TerrainTestCharacter in scene.combat_actors: actor.set_process(false)
	for team: TerrainArmy in scene.combat_armies: team.set_process(false)

func _asset(name: String, bytes: PackedByteArray) -> Dictionary:
	var path := out.path_join(name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	return {"path": name, "sha256": FileAccess.get_sha256(path)}

## Same pinned synthetic 9x6 manifest as region_crowd_bind_test.gd.
func _write_manifest() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var summary := PackedByteArray()
	summary.resize(9 * 6)
	summary.fill(2)
	var summary_record := _asset("summary.u8", summary)
	summary_record.merge({"size": [9, 6], "site_origin": [-2, -2], "encoding": "u8", "row_order": "north_to_south", "nodata": 0})
	var width := 90
	var height := 60
	var elevation := PackedByteArray()
	var levels := PackedByteArray()
	var water := PackedByteArray()
	elevation.resize(width * height * 2)
	levels.resize(width * height)
	water.resize(width * height)
	for y in range(height):
		var north := -400 + (height - 1 - y) * 20 + 10
		for x in range(width):
			var east := -400 + x * 20 + 10
			var index := y * width + x
			var sea := east >= 400 and east < 440 and north < 400
			elevation.encode_s16(index * 2, -32767 if sea else 40)
			levels[index] = 0 if sea else 2
			water[index] = 2 if sea else 0
	var height_record := _asset("travel.height.zlib", elevation.compress(FileAccess.COMPRESSION_DEFLATE))
	var level_record := _asset("travel.levels.zlib", levels.compress(FileAccess.COMPRESSION_DEFLATE))
	var water_record := _asset("travel.water.zlib", water.compress(FileAccess.COMPRESSION_DEFLATE))
	height_record.merge({"id": "travel_plain", "origin": [-400, -400], "size": [width, height], "spacing_m": 20,
		"encoding": "int16_le_zlib", "row_order": "north_to_south", "nodata": -32767,
		"derived": {"encoding": "u8_zlib", "levels_path": level_record.path, "levels_sha256": level_record.sha256,
			"water_path": water_record.path, "water_sha256": water_record.sha256}})
	var manifest := {"format": 1, "synthetic_fixture": true, "atlas_id": Grid.ATLAS_ID, "grid_contract_version": 1,
		"base_revision": "region-travel-r1-fixture-v1", "crs": "EPSG:3826",
		"grid": {"origin": [0, 0], "cell_m": 2, "site_cells": 100, "region_sites": 100},
		"summary": summary_record, "elevation_tiles": [height_record], "sources": [{"title": "Synthetic Region travel fixture only"}]}
	manifest_path = out.path_join("manifest.json")
	var file := FileAccess.open(manifest_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "", true, true))
	file.close()
	var source := RegionData.new()
	return _check(source.load_manifest(manifest_path).ok, "Pinned checksummed manifest loads")

func _run() -> void:
	RegionTravelSite.scene_handoff = false
	RegionRoute.clear_memory_cache()
	var args := OS.get_cmdline_user_args()
	if not _check(args.has("--crowd") and args.has("--crowd-test"), "Native startup and a fresh --crowd-test run id required"): _finish(); return
	if not _write_manifest(): _finish(); return
	var packed := load("res://scenes/terrain_lab/TerrainLab.tscn") as PackedScene
	if not _check(packed != null, "Formal TerrainLab scene exists"): _finish(); return
	lab = packed.instantiate() as TerrainLab
	if not _check(lab != null, "Formal TerrainLab instance exists"): _finish(); return
	lab.pause_when_unfocused = false
	lab.movement_input_enabled = false
	root.add_child(lab)
	current_scene = lab
	lab.set_process(false)
	if lab.character != null: lab.character.set_process(false)
	controller = lab.site_controller
	if not _check(controller != null and lab.crowd_site != null and not controller.crowd_test_run_id.is_empty(),
		"Formal scene has its CrowdSite and an isolated crowd-test Controller"): _finish(); return
	_freeze(lab)
	world_id = "r0_crowd_down_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var opened: Dictionary = controller.open_fixed_world(manifest_path, world_id, "main", Vector2i.ZERO, true)
	if not _check(opened.ok, "Controller publishes and live-binds a pinned first world", opened): _finish(); return
	_freeze(lab)
	slot = controller.region_slot
	if not _check(slot != null, "Region slot exists after the fixed world binds"): _finish(); return
	var wired: Dictionary = lab._wire_region_gameplay_adapters(slot)
	if not _check(wired.ok, "Original same-Slot gameplay adapters wire", wired): _finish(); return
	owner_id = str(lab.terrain.site.id)
	original_data = lab.terrain
	identity = lab.controlled_person_id()
	var mode: Dictionary = slot.region_registry().modes.get(owner_id, {})
	var live: Dictionary = lab.region_bind_receipt(original_data)
	if not _check(identity > 0 and lab.crowd_site.active and lab.crowd_site.contains_person(identity) and lab.region_backend_expected() == "native"
		and str(mode.get("mode")) == "live" and str(mode.get("backend")) == "native"
		and live.get("complete") == true and live.get("owners_restored") == true and str(live.get("backend")) == "native",
		"The new world's first Site is a live native crowd holding the controlled person", {"identity": identity, "mode": mode, "bind": live}): _finish(); return
	if not _check(_hp() > 0.0 and not controller._pending_deaths.has(identity), "The controlled crowd person starts alive", _hp()): _finish(); return
	# The other cached body: the sole cold factory creates and schedules a neighbouring Site.
	cold_id = Grid.site_id(str(slot.pin.atlas_id), Vector2i(1, 0))
	var owner: Dictionary = lab._region_gameplay_owner_lab(cold_id, "cold_exact")
	if not _check(owner.get("ok") == true and owner.get("lab") is TerrainLab, "Actual cold_exact owner factory admits the other Site", owner): _finish(); return
	cold = owner.lab
	_freeze(cold)
	if not _aligned(lab) or not _aligned(cold): _finish(); return
	if not _setup_actual_death(): _finish(); return
	if not _negative_proofs(): _finish(); return
	if not _actual_positive_loop(): _finish(); return
	_finish()

func _hp() -> float:
	var person: Dictionary = lab._original_person_target(identity)
	return float(person.hp) if not person.is_empty() else -1.0

func _event() -> Dictionary:
	for candidate: Dictionary in slot.region_registry().events:
		if str(candidate.id) == event_id: return candidate
	return {}

func _proof() -> Dictionary:
	var result: Variant = slot.call("_region_player_down_settlement")
	return result if result is Dictionary else {}

func _person() -> Dictionary:
	return controller.person_actions._person(identity)

func _setup_actual_death() -> bool:
	var person := _person()
	if not _check(not person.is_empty(), "Person actions read the controlled crowd person"): return false
	original_items = person.holder.item_ids.duplicate()
	original_cargo = person.cargo.duplicate(true)
	original_holder_version = int(person.holder.version)
	original_next_loot = int(lab.terrain.site.get("next_loot", 0))
	var captured: Dictionary = controller._capture_for_save()
	if not _check(captured.ok, "Original Controller captures its actual crowd Site", captured): return false
	# A new world has no travel index until its first transfer. Register only the typed metadata through Travel's own
	# allocator; the live crowd people, holders and item IDs stay the already-born objects.
	var identified: Dictionary = Travel.prepare_identity(lab.terrain.site)
	if not _check(identified.ok and Travel.validate_identity(identified.state.get("travel_identity")), "Original Travel registers typed source identity metadata", identified): return false
	lab.terrain.site.travel_identity = identified.state.travel_identity
	# The crowd departure's own extraction probe, on a copy of the Site: nothing is released.
	var plan: Dictionary = lab.crowd_site.departure_plan(identity)
	if not _check(plan.ok, "Crowd departure plan reads the controlled person's team", plan): return false
	var token := "crowd_controlled_death_%d" % Time.get_ticks_usec()
	var spec: Dictionary = RegionTravelSite._crowd_spec(slot, identity, int(plan.team_id))
	spec["namespace"] = str(lab.terrain.site.travel_identity.namespace)
	var extracted: Dictionary = Travel.extract(lab.terrain.site.duplicate(true), spec, token)
	if not _check(extracted.ok, "Pure Travel extracts the crowd team from a copy of the Site", extracted): return false
	var arrival: Dictionary = Travel.prepare_arrival(extracted.origin, extracted.party, int(slot._marker.generation))
	if not _check(arrival.ok and Travel.validate_arrival_mapping(arrival.get("mapping"))
		and arrival.mapping.maps.person.values().has(str(identity)), "Injective arrival mapping keeps the controlled local ID", arrival): return false
	accepted_at = float(slot.control.logical_game_seconds)
	event_id = "travel:" + token + ":life:1"
	var hp := _hp()
	var payload := {"kind": "supply_damage", "sequence": 1, "person_id": identity, "old_hp": hp,
		"loss": hp, "ending_hp": 0.0, "controlled": true, "death": true, "at": accepted_at,
		"status": "pending", "destination_site": owner_id, "arrival_mapping": arrival.mapping}
	var queued: Dictionary = slot.queue_region_event(event_id, "player_death", accepted_at, "travel:" + token, payload, true)
	if not _check(queued.ok and not _event().payload.has("effect_receipt"), "Original Slot accepts a raw immutable mapped event without forged effects", queued): return false
	var consumed: Dictionary = slot.consume_region_player_event(_event())
	report.consumer = consumed.duplicate(true)
	if not _check(consumed.ok and consumed.get("receipt", {}).get("complete") == false
		and consumed.get("receipt", {}).get("restricted_settlement") == true, "Actual player consumer applies the death while continuity stays pending", consumed): return false
	var game_before := float(slot.control.logical_game_seconds)
	var action_before := float(slot.control.fire_clock.action_seconds)
	var sequence_before := int(slot.control.fire_clock.sequence)
	var generation_before := int(slot._marker.generation)
	var timer_before := float(controller._pending_deaths.get(identity, -1.0))
	# The real endpoint checkpoint performs a second joint save at the same P0.
	var second: Dictionary = lab._region_gameplay_endpoint_checkpoint(_event().payload)
	if not _check(second.ok and int(slot._marker.generation) == generation_before + 1
		and float(slot.control.logical_game_seconds) == game_before
		and float(slot.control.fire_clock.action_seconds) == action_before
		and int(slot.control.fire_clock.sequence) == sequence_before
		and float(controller._pending_deaths.get(identity, -1.0)) == timer_before and lab.terrain == original_data,
		"Second real joint checkpoint publishes once without advancing clocks or the down timer", second): return false
	accepted_effect = _event().payload.get("effect_receipt", {}).duplicate(true)
	report.death = {"hp": _hp(), "down": controller._pending_deaths.get(identity), "effect_receipt": accepted_effect.duplicate(true),
		"accepted_game_seconds": accepted_at, "world_action_seconds": float(slot.control.fire_clock.action_seconds)}
	if not _check(_hp() == 0.0 and controller._pending_deaths.has(identity)
		and absf(float(controller._pending_deaths[identity]) - _down_seconds()) <= EPS and accepted_effect.size() == 5
		and accepted_effect.get("event_id") == event_id and accepted_effect.get("person_id") == identity
		and accepted_effect.get("effects_complete") == true
		and float(accepted_effect.get("game_seconds", -1.0)) == accepted_at
		and float(accepted_effect.get("action_seconds", -1.0)) == action_before,
		"Native environment damage gives HP0, the original down duration and the five-field effect receipt", report.death): return false
	var proof := _proof()
	report.first_proof = proof.keys()
	if not _check(not proof.is_empty() and proof.get("lab") == lab and int(proof.get("person_id", -1)) == identity
		and proof.get("event_ids", []).has(event_id) and not paused and not bool(lab.terrain.site.paused) and controller._family_dialog == null,
		"The live native crowd Site's controlled death qualifies for the down permit before the Family UI", {"mode": slot.region_registry().modes.get(owner_id), "proof": proof}): return false
	return _owned_before_remains()

func _facts() -> String:
	return JSON.stringify({"control": slot.control, "marker": slot._marker, "site": lab.terrain.site, "hp": _hp(),
		"deaths": controller._pending_deaths, "action": lab.fire_action_cursor, "point": lab._region_point_pending,
		"bind": lab._region_bind_receipt_value, "paused": paused, "data_id": lab.terrain.get_instance_id()}, "", true, true)

func _fault_dict(label: String, dictionary: Dictionary, key: Variant, value: Variant, erase: bool = false) -> bool:
	var before := _facts()
	var existed := dictionary.has(key)
	var original: Variant = dictionary.get(key)
	if erase: dictionary.erase(key)
	else: dictionary[key] = value
	var denied := _proof().is_empty()
	if existed: dictionary[key] = original
	else: dictionary.erase(key)
	return _check(denied and _facts() == before and not _proof().is_empty(), label + " refuses by source facts without consuming or mutating anything")

func _fault_object(label: String, object: Object, property: StringName, value: Variant) -> bool:
	var before := _facts()
	var original: Variant = object.get(property)
	object.set(property, value)
	var denied := _proof().is_empty()
	object.set(property, original)
	return _check(denied and _facts() == before and not _proof().is_empty(), label + " refuses and the original owner recovers unchanged")

func _negative_proofs() -> bool:
	var mode: Dictionary = slot.region_registry().modes[owner_id]
	var activation: Dictionary = mode.activation
	var effect: Dictionary = _event().payload.effect_receipt
	var payload: Dictionary = _event().payload
	var mapping: Dictionary = payload.arrival_mapping
	var fire: Dictionary = lab.terrain.site.fire_settlement
	var settlement: Dictionary = lab.terrain.site[RegionSaveSlot.SETTLEMENT_FIELD]
	# The mode must be the backend the bound Lab reports: a GD mode on an active crowd is a stale owner, as before 12/06 a
	# native mode on a GD Lab was.
	_fault_dict("GD mode on the live native crowd", mode, "backend", "gd")
	_fault_dict("Unknown backend", mode, "backend", "foreign")
	_fault_object("Restore-only original Lab", lab, &"restore_only", true)
	_fault_object("World pause", self, &"paused", true)
	_fault_dict("Site pause", lab.terrain.site, "paused", true)
	_fault_dict("Missing original down timer", controller._pending_deaths, identity, null, true)
	for bad: float in [-1.0, INF, _down_seconds() + 0.001, 0.0]: _fault_dict("Invalid/expired down timer " + str(bad), controller._pending_deaths, identity, bad)
	_fault_object("Missing original bound body pointer", lab, &"_region_bound_data", null)
	_fault_dict("Incomplete private bind", lab._region_bind_receipt_value, "complete", false)
	_fault_dict("Unrestored original owners", lab._region_bind_receipt_value, "owners_restored", false)
	_fault_dict("Changed actual marker generation", slot._marker, "generation", int(slot._marker.generation) + 1)
	_fault_dict("Stale mode generation", mode, "generation", int(mode.generation) + 1)
	_fault_dict("Stale activation generation", activation, "generation", int(activation.generation) + 1)
	_fault_dict("Mode source game watermark", mode, "game_seconds", float(mode.game_seconds) + 0.1)
	_fault_dict("Mode source ACTION watermark", mode, "action_seconds", float(mode.action_seconds) + 0.1)
	_fault_dict("Foreign original consumer", mode, "consumer", "foreign")
	_fault_dict("Original settlement game watermark", settlement, "last_settled_game_seconds", float(slot.control.logical_game_seconds) + 0.1)
	_fault_dict("Original fire game watermark", fire, "game_seconds", float(fire.game_seconds) + 0.1)
	_fault_dict("Original fire ACTION watermark", fire, "action_seconds", float(fire.action_seconds) + 0.1)
	_fault_dict("Original fire sequence watermark", fire, "sequence", int(fire.sequence) + 1)
	_fault_object("Physical fire cursor", lab, &"fire_action_cursor", lab.fire_action_cursor + 0.1)
	_fault_dict("Foreign active Site", slot.control, "active_site_id", "foreign:0:0")
	_fault_dict("Missing original effect receipt", payload, "effect_receipt", null, true)
	_fault_dict("Unpaid original effects", effect, "effects_complete", false)
	_fault_dict("Foreign effect event ID", effect, "event_id", event_id + ":foreign")
	_fault_dict("Foreign effect person ID", effect, "person_id", identity + 1)
	_fault_dict("Future effect ACTION", effect, "action_seconds", float(slot.control.fire_clock.action_seconds) + 1.0)
	_fault_dict("Uncontrolled event", payload, "controlled", false)
	_fault_dict("Nondeath event", payload, "death", false)
	_fault_dict("Wrong mapped person", payload, "person_id", identity + 1)
	_fault_dict("Foreign destination", payload, "destination_site", cold_id)
	_fault_dict("Foreign mapping token", mapping, "token", str(mapping.token) + ":foreign")
	_fault_dict("Foreign mapping namespace", mapping, "destination_namespace", str(mapping.destination_namespace) + ":foreign")
	_fault_dict("Future mapping generation", mapping, "generation", int(slot._marker.generation) + 1)
	return not failed

func _aligned(scene: TerrainLab) -> bool:
	var ordinary: Dictionary = slot.validate_settlement(scene.terrain.site, float(slot.control.logical_game_seconds))
	var checked: Dictionary = slot.validate_fire_settlement(scene.terrain.site, slot.control.fire_clock)
	var fire: Dictionary = scene.terrain.site.get("fire_settlement", {})
	var mode: Dictionary = slot.region_registry().modes.get(str(scene.terrain.site.id), {})
	return _check(ordinary.ok and not bool(ordinary.get("legacy", true)) and float(ordinary.get("pending", INF)) <= EPS
		and checked.ok and int(fire.get("sequence", -1)) == int(slot.control.fire_clock.sequence)
		and absf(float(fire.get("action_seconds", -1.0)) - float(slot.control.fire_clock.action_seconds)) <= EPS
		and absf(float(fire.get("game_seconds", -1.0)) - float(slot.control.logical_game_seconds)) <= EPS
		and absf(float(mode.get("game_seconds", -1.0)) - float(slot.control.logical_game_seconds)) <= EPS
		and absf(float(mode.get("action_seconds", -1.0)) - float(slot.control.fire_clock.action_seconds)) <= EPS,
		"Site " + str(scene.terrain.site.id) + " completes at the one common game/ACTION/sequence", {"ordinary": ordinary, "fire": fire, "mode": mode})

func _owned_before_remains() -> bool:
	var person := _person()
	return _check(not person.is_empty() and person.holder.item_ids == original_items and person.cargo == original_cargo
		and int(person.holder.version) == original_holder_version and int(lab.terrain.site.get("next_loot", 0)) == original_next_loot
		and not bool(controller.person_actions._body_get(person, "loot_settled")),
		"The down interval keeps the original items, cargo and holder version without early remains")

func _remains_of(state: Dictionary) -> Array:
	var found: Array = []
	for key: String in state.get("ground_loot", {}):
		var container: Dictionary = state.ground_loot[key]
		if str(container.get("kind")) == "remains" and int(container.get("original_owner", -1)) == identity: found.append(key)
	return found

func _actual_positive_loop() -> bool:
	var sequence_start := int(slot.control.fire_clock.sequence)
	var game_start := float(slot.control.logical_game_seconds)
	var action_start := float(slot.control.fire_clock.action_seconds)
	var steps := 0
	while controller._pending_deaths.has(identity) and steps < 5000 and not finished:
		var remaining := float(controller._pending_deaths[identity])
		var limit := TerrainLab.EXCHANGE_ACTION_STEP if lab.exchange_enabled else TerrainLab.ACTION_STEP
		var requested := minf(limit, remaining)
		if not _check(requested > 0.0, "The pending down timer supplies a positive admitted ACTION"): return false
		var result: Dictionary = lab._advance_original_shared_step(requested)
		# The 12/06 freeze: without a permit every step answers REGION_EVENT_PENDING with zero time.
		if not _check(result.get("ok") == true and result.get("completed") == true
			and float(result.get("action_seconds", 0.0)) > 0.0 and float(result.get("game_seconds", 0.0)) > 0.0,
			"The true main step advances a controlled-death prefix on the live crowd Site (a refusal is never a PASS)", {"step": steps, "result": result}): return false
		steps += 1
		total_action += float(result.action_seconds)
		total_game += float(result.game_seconds)
		if not _check(float(result.action_seconds) <= requested + EPS and total_action <= _down_seconds() + EPS
			and absf(float(slot.control.fire_clock.action_seconds) - action_start - total_action) <= EPS
			and absf(float(slot.control.logical_game_seconds) - game_start - total_game) <= EPS
			and int(slot.control.fire_clock.sequence) == sequence_start + steps, "One main step publishes the one World clock once", result): return false
		if not _check(lab.terrain == original_data and _hp() == 0.0, "The shared step keeps the same HP0 crowd body without rebind or rebirth"): return false
		if not _aligned(lab) or not _aligned(cold): return false
		if not _check(_event().status == "pending" and float(_event().at) == accepted_at
			and _event().payload.effect_receipt == accepted_effect, "The accepted event's ID, time, status and effect receipt stay immutable while the body settles"): return false
		if controller._pending_deaths.has(identity):
			if not _check(absf(float(controller._pending_deaths[identity]) - maxf(0.0, _down_seconds() - total_action)) <= EPS
				and not paused and not bool(lab.terrain.site.paused), "The down timer pays ACTION once and the pause waits for the remains"): return false
			if not _owned_before_remains(): return false
	report.merge({"steps": steps, "action_seconds": total_action, "game_seconds": total_game}, true)
	if not _check(not controller._pending_deaths.has(identity) and absf(total_action - _down_seconds()) <= EPS,
		"The authored down ACTION completes within bounded true main steps", report): return false
	var person := _person()
	var identifier := str(controller.person_actions._body_get(person, "remains_id")) if not person.is_empty() else ""
	var owned := _remains_of(lab.terrain.site)
	var remains: Dictionary = lab.terrain.site.get("ground_loot", {}).get(identifier, {})
	report.remains = {"id": identifier, "owned": owned, "container": remains.duplicate(true)}
	if not _check(not person.is_empty() and bool(controller.person_actions._body_get(person, "loot_settled")) and not identifier.is_empty()
		and owned == [identifier] and remains.get("item_ids", []) == original_items and remains.get("cargo", {}) == original_cargo
		and int(lab.terrain.site.next_loot) == original_next_loot + 1 and person.holder.item_ids.is_empty() and person.cargo.is_empty(),
		"One remains transaction moves the actual items and cargo off the dead crowd person", report.remains): return false
	for item: String in original_items:
		if not _check(str(lab.terrain.site.item_records[item].holder) == str(remains.holder), "Item record points at its one remains holder " + item): return false
	if not _check(is_instance_valid(controller._family_dialog) and paused and bool(lab.terrain.site.paused),
		"The Family UI opens and pauses only after the remains settle", {"dialog": controller._family_dialog, "paused": paused, "site_paused": lab.terrain.site.paused}): return false
	var loaded: Dictionary = slot.open_site(Vector2i.ZERO)
	if not _check(loaded.ok and _remains_of(loaded.data.site) == [identifier]
		and loaded.data.site.ground_loot[identifier].get("item_ids", []) == original_items,
		"The selected durable Site holds the same unique remains before the Family pause", loaded.get("code", "")): return false
	var before := _facts()
	var blocked: Dictionary = lab._advance_original_shared_step(TerrainLab.ACTION_STEP)
	if not _check(blocked.get("ok") == false and str(blocked.get("code")) in ["PAUSED_SITE", "PAUSED_WORLD"] and _facts() == before,
		"The Family pause stops later World, ACTION, body and holder changes", blocked): return false
	controller.settle_person_deaths(0.0)
	return _check(_facts() == before, "A zero-time death-settle retry cannot duplicate the remains or the holder transaction")

func _finish(ok: bool = true, message: String = "") -> void:
	if finished: return
	finished = true
	failed = failed or not ok
	if not message.is_empty(): printerr(message)
	paused = false
	var current: Variant = JSON.parse_string(FileAccess.get_file_as_string(Entry.LAST_WORLD)) if FileAccess.file_exists(Entry.LAST_WORLD) else null
	if current is Dictionary and current.get("world_id") == world_id:
		if last_world_exists:
			var file := FileAccess.open(Entry.LAST_WORLD, FileAccess.WRITE)
			file.store_buffer(last_world_bytes)
			file.close()
		else: DirAccess.remove_absolute(ProjectSettings.globalize_path(Entry.LAST_WORLD))
	var evidence := {"checks": checks, "failed": failed, "report": report, "artifact_root": out}
	var output := FileAccess.open(out.path_join("receipt.json"), FileAccess.WRITE)
	if output != null:
		output.store_string(JSON.stringify(evidence, "\t", true, true))
		output.close()
	TerrainArmy.release_contact_source()
	await process_frame
	print("REGION_CROWD_CONTROLLED_DEATH_", "FAILED" if failed else "PASS", " checks=", checks, " ", JSON.stringify(report).left(2000))
	quit(1 if failed else 0)
