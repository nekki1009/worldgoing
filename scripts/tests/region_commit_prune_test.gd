extends SceneTree
## A Region slot keeps its newest 10 commit files (Nekki 2026-12-02 「A」). Every commit used to be kept: about 3.6 MB
## each, a few a game day, 659 MB after thirty days. A small generated scenario world opens on its empty start Site.
## Checks:
## - a commit carrying a transfer token (as a ship journey's or a ground crossing's) and then a run of registry commits
##   (each a save) leave exactly: generation 1, the newest KEPT_COMMITS, and every generation that published the body a
##   Site has now; nothing else;
## - the token of the deleted commit is still known to the replay guards (_was_committed), an unknown one is not, and
##   it is written once (later commits carry the marker's token on: they are deleted one by one after it);
## - every kept publishing commit is readable (a Site's cold catch-up reads it: region_commit_control);
## - the world is loaded again from the menu's request: the newest commit opens, the guards still know the token, and a
##   Site nobody opened is caught up and bound.
## Output: REGION_COMMIT_PRUNE_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const Generator = preload("res://scripts/scenarios/demo_a_generator.gd")
const Settlement = preload("res://scripts/terrain_lab/site_settlement.gd")

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(1500.0).timeout.connect(func() -> void: _fail("1500-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	push_error("REGION_COMMIT_PRUNE_FAIL: %s %s" % [message, str(detail).left(800)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_COMMIT_PRUNE OK ", checks, ": ", message)
		return true
	return _fail(message, detail)

## The generations of the slot's commit files, sorted.
func _generations(slot: RegionSaveSlot) -> Array[int]:
	var found: Array[int] = []
	for name: String in DirAccess.get_files_at(slot.folder.path_join("commits")):
		if name.ends_with(".json") and name.trim_suffix(".json").is_valid_int(): found.append(int(name.trim_suffix(".json")))
	found.sort()
	return found

## The generations that published the bodies the Sites have now.
func _published(slot: RegionSaveSlot) -> Dictionary:
	var result := {}
	for key: Variant in slot._marker.get("sites", {}):
		var prefix := str(slot._marker.sites[key].get("path", "")).get_file().get_slice("_", 0)
		if prefix.is_valid_int(): result[int(prefix)] = true
	return result

func _open() -> TerrainLab:
	var deadline := Time.get_ticks_msec() + 900000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if _finished: return null
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			return scene
		if not str(RegionEntry.menu_message).is_empty(): return null
	return null

func _run() -> void:
	var folder := "user://commit_prune_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if not _ok(DirAccess.make_dir_recursive_absolute(folder.path_join("demo_a")) == OK, "scratch folder"): return
	var natural := RegionData.new()
	if not _ok(bool(natural.load_manifest(RegionData.DEFAULT_MANIFEST).ok), "the Taiwan source loads"): return
	var built: Dictionary = Generator.generate(natural, folder.path_join("demo_a"), "demo_a.json", 6, 3, 1, 20261122)
	if not _ok(built.get("ok", false), "the generator builds a small world", built): return
	if not _ok(RegionEntry.request_new_world(built.start, {}, "存檔點", "", str(built.path)), "a new world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	var lab: TerrainLab = await _open()
	if not _ok(lab != null, "the world is born and opens", RegionEntry.menu_message): return
	for _frame: int in range(5): await process_frame
	lab.set_process(false)
	var controller: SiteController = lab.site_controller
	var slot: RegionSaveSlot = controller.region_slot
	if not _ok(slot.KEPT_COMMITS == 10, "a slot keeps 10 commits"): return

	# A commit carrying a transfer token, then registry commits until it is among the old ones.
	var token := "prune_test_%d" % OS.get_process_id()
	var tokened: Dictionary = slot._publish(slot._marker.sites.duplicate(true), slot.control.duplicate(true), token)
	if not _ok(tokened.get("ok", false), "a commit carries the token %s" % token, tokened): return
	var token_generation := int(tokened.generation)
	for step: int in range(14):
		var candidate: Dictionary = slot.control.faction_registry.duplicate(true)
		candidate.revision = int(candidate.revision) + 1
		var saved: Dictionary = controller._commit_diplomacy({"ok": true, "registry": candidate}, "")
		if not _ok(saved.get("ok", false), "registry commit %d is saved" % (step + 1), saved): return
	var newest := int(slot._marker.generation)
	if not _ok(newest >= token_generation + 14, "the newest commit is %d" % newest): return
	var expected: Array[int] = []
	var published := _published(slot)
	for generation: int in range(1, newest + 1):
		if generation == 1 or generation > newest - slot.KEPT_COMMITS or published.has(generation): expected.append(generation)
	var kept := _generations(slot)
	if not _ok(kept == expected, "kept: generation 1, the newest 10 and the publishing ones %s" % str(published.keys()), [kept, expected]): return
	if not _ok(not kept.has(token_generation), "the token's commit (%d) is gone" % token_generation): return
	if not _ok(slot._was_committed(token) and not slot._was_committed("no_such_token") and not slot._was_cancelled(token), "the replay guards still know the token, and only it"): return
	var token_files: Array = DirAccess.get_files_at(slot.folder.path_join("pruned_tokens"))
	if not _ok(token_files.size() == 1, "the token is written once, though later commits carried it too", token_files): return
	for generation: int in published:
		var read: Dictionary = slot.region_commit_control(generation)
		if not _ok(read.get("ok", false), "publishing commit %d is readable" % generation, read): return

	# Loaded again from the menu: the newest commit opens, the token is still known, a Site nobody opened is bound.
	RegionEntry.menu_message = ""
	if not _ok(RegionEntry.request_resume(), "the saved world is asked for again"): return
	TerrainArmy.release_contact_source()
	change_scene_to_file(SITE)
	await process_frame
	var before := lab
	lab = null
	var deadline := Time.get_ticks_msec() + 900000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene != before and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
		if not str(RegionEntry.menu_message).is_empty(): break
	if not _ok(lab != null, "the world is loaded", RegionEntry.menu_message): return
	for _frame: int in range(5): await process_frame
	lab.set_process(false)
	slot = lab.site_controller.region_slot
	if not _ok(int(slot._marker.generation) >= newest and slot._was_committed(token), "the newest commit opened (%d) and the token is still known" % int(slot._marker.generation)): return
	var here := str(lab.terrain.site.id)
	var village := ""
	for site: Variant in slot._marker.sites:
		var parts: PackedStringArray = str(site).split(":")
		if parts.size() != 2: continue
		var id := "%s:%s:%s" % [str(slot.pin.atlas_id), parts[0], parts[1]]
		if id == here or not village.is_empty(): continue
		var loaded: Dictionary = slot._load_checked(slot.folder.path_join(str(slot._marker.sites[site].path)), Vector2i(int(parts[0]), int(parts[1])))
		if loaded.ok and Settlement.record(loaded.data).has("owner_faction"): village = id
	if not _ok(not village.is_empty(), "a settlement Site %s" % village): return
	var bound: Dictionary = {}
	for attempt: int in range(6000):
		bound = lab._region_gameplay_owner_lab(village, "cold_exact")
		if bound.get("ok", false) or str(bound.get("code", "")) != "PENDING": break
		await process_frame
	if not _ok(bound.get("ok", false), "the settlement is caught up and bound in the loaded world", bound): return
	_finished = true
	TerrainArmy.release_contact_source()
	await process_frame
	print("REGION_COMMIT_PRUNE_PASS: ", checks, " checks")
	quit(0)
