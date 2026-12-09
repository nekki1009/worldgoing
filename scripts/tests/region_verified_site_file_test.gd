extends SceneTree
## Verified Site files (Nekki 2026-12-09 「照建議」, plan B of reports/raid-day-cost-plan-20261209.md): RegionSaveSlot keeps a
## Site file it read and verified in full, by path, exact bytes (SHA-256) and Site; a later read of the same bytes gets a
## deep copy instead of a second decompress, parse and check. A small generated scenario world opens on its start Site;
## a settlement Site nobody opened has a committed file. Checks:
## - the first read verifies the file in full; the second read of the same bytes is served from the kept copy;
## - the copy equals a fresh full read field by field (every TerrainData script variable, its metas, every other field
##   of the result but the native crowd candidate), and carries the world pin and the person allocator as a fresh read;
## - copies are independent: a change to one (its Site, a packed layer, a meta) reaches neither the next copy nor the
##   kept one;
## - changed bytes at the same path are read in full and refused (a bad checksum is CORRUPT_SAVE, not a kept copy);
##   the old bytes put back are served again;
## - the same path read for another Site is not served from the kept copy;
## - at most VERIFIED_SITE_FILE_LIMIT files are kept.
## Output: REGION_VERIFIED_SITE_FILE_PASS on success; quit(1) on any failure or the deadline.
const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const Generator = preload("res://scripts/scenarios/demo_a_generator.gd")
const Settlement = preload("res://scripts/terrain_lab/site_settlement.gd")

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(1200.0).timeout.connect(func() -> void: _fail("1200-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	push_error("REGION_VERIFIED_SITE_FILE_FAIL: %s %s" % [message, str(detail).left(800)])
	quit(1)
	return false

func _ok(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_VERIFIED_SITE_FILE OK ", checks, ": ", message)
		return true
	return _fail(message, detail)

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

## The first field where two load results differ ("" when none): every TerrainData script variable, the metas, and every
## other field but the native crowd candidate.
func _difference(left: Dictionary, right: Dictionary) -> String:
	var keys: Array = left.keys().filter(func(key: Variant) -> bool: return key != "data" and key != "crowd_native")
	var other: Array = right.keys().filter(func(key: Variant) -> bool: return key != "data" and key != "crowd_native")
	keys.sort()
	other.sort()
	if keys != other: return "result fields %s / %s" % [str(keys), str(other)]
	for key: Variant in keys:
		if typeof(left[key]) != typeof(right[key]) or left[key] != right[key]: return "result field %s" % str(key)
	var a: TerrainData = left.data
	var b: TerrainData = right.data
	for property: Dictionary in a.get_property_list():
		if (int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0: continue
		var x: Variant = a.get(property.name)
		var y: Variant = b.get(property.name)
		if typeof(x) == TYPE_CALLABLE: continue # bound to their own body (the allocator's ticket is a meta, compared below)
		if typeof(x) != typeof(y) or x != y: return "data.%s" % str(property.name)
	var metas: Array = a.get_meta_list()
	var other_metas: Array = b.get_meta_list()
	metas.sort()
	other_metas.sort()
	if metas != other_metas: return "metas %s / %s" % [str(metas), str(other_metas)]
	for meta: StringName in metas:
		var x: Variant = a.get_meta(meta)
		var y: Variant = b.get_meta(meta)
		if x is Callable and y is Callable:
			if x.get_object() != y.get_object() or x.get_method() != y.get_method() or x.get_bound_arguments() != y.get_bound_arguments(): return "meta %s" % meta
		elif typeof(x) != typeof(y) or x != y: return "meta %s" % meta
	return ""

func _run() -> void:
	var folder := "user://verified_site_file_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if not _ok(DirAccess.make_dir_recursive_absolute(folder.path_join("demo_a")) == OK, "scratch folder"): return
	var natural := RegionData.new()
	if not _ok(bool(natural.load_manifest(RegionData.DEFAULT_MANIFEST).ok), "the Taiwan source loads"): return
	var built: Dictionary = Generator.generate(natural, folder.path_join("demo_a"), "demo_a.json", 3, 1, 0, 20261209)
	if not _ok(built.get("ok", false), "the generator builds a small world", built): return
	if not _ok(RegionEntry.request_new_world(built.start, {}, "驗過的地點檔", "", str(built.path)), "a new world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	var lab: TerrainLab = await _open()
	if not _ok(lab != null, "the world is born and opens", RegionEntry.menu_message): return
	for _frame: int in range(5): await process_frame
	lab.set_process(false)
	var slot: Variant = lab.site_controller.region_slot # untyped: the red run (a slot without the kept files) fails below, not at parse
	var constants: Dictionary = slot.get_script().get_script_constant_map()
	if not _ok("verified_site_file_hits" in slot and constants.has("VERIFIED_SITE_FILE_LIMIT"), "the slot keeps verified Site files"): return

	# Every committed Site but the active one, a settlement first.
	var sites: Array[Vector2i] = []
	var settled: Vector2i = Vector2i(-1, -1)
	for key: Variant in slot._marker.sites:
		var parts: PackedStringArray = str(key).split(":")
		var at := Vector2i(int(parts[0]), int(parts[1]))
		if "%s:%s" % [str(slot.pin.atlas_id), str(key)] == str(slot.control.active_site_id): continue
		sites.append(at)
	sites.sort()
	slot._verified_site_files.clear()
	slot._verified_site_file_order.clear()
	for at: Vector2i in sites:
		var probe: Dictionary = slot._load_checked(slot.site_path(at), at)
		if probe.ok and Settlement.record(probe.data).has("owner_faction"):
			settled = at
			break
	if not _ok(settled != Vector2i(-1, -1), "an unopened settlement Site has a committed file", sites): return
	var path: String = slot.site_path(settled)
	slot._verified_site_files.clear()
	slot._verified_site_file_order.clear()
	var hits := int(slot.verified_site_file_hits)

	var began := Time.get_ticks_usec()
	var first: Dictionary = slot._load_checked(path, settled)
	var first_usec := Time.get_ticks_usec() - began
	if not _ok(first.ok and int(slot.verified_site_file_hits) == hits and slot._verified_site_files.has(path), "the first read verifies the file in full and keeps it", first.get("message", "")): return
	began = Time.get_ticks_usec()
	var second: Dictionary = slot._load_checked(path, settled)
	var second_usec := Time.get_ticks_usec() - began
	if not _ok(second.ok and int(slot.verified_site_file_hits) == hits + 1, "the second read of the same bytes is served from the kept copy", second.get("message", "")): return
	print("REGION_VERIFIED_SITE_FILE full read %.1f ms, kept copy %.1f ms" % [first_usec / 1000.0, second_usec / 1000.0])
	if not _ok(not is_same(first.data, second.data) and not is_same(second.data, slot._verified_site_files[path].loaded.data), "each read has its own body"): return
	var differs := _difference(first, second)
	if not _ok(differs.is_empty(), "the kept copy equals the full read field by field", differs): return
	if not _ok(second.data.has_meta(&"world_person_allocator") and second.data.site.has("world_pin") and not second.has("crowd_native"), "the copy carries the world pin and the person allocator, not a native candidate"): return

	# Copies are independent.
	second.data.site["verified_site_file_mark"] = true
	second.data.site.get("features", {})["verified_site_file_mark"] = {}
	second.data.height_levels[0] = (int(second.data.height_levels[0]) + 1) % 4
	second.data.set_meta(&"legacy_grid_save", not bool(second.data.get_meta(&"legacy_grid_save", false)))
	var third: Dictionary = slot._load_checked(path, settled)
	if not _ok(third.ok and int(slot.verified_site_file_hits) == hits + 2, "a third read is served again"): return
	differs = _difference(first, third)
	if not _ok(differs.is_empty() and not third.data.site.has("verified_site_file_mark") and not third.data.site.get("features", {}).has("verified_site_file_mark"), "a change to one copy reaches neither the next copy nor the kept one", differs): return

	# Changed bytes are read in full: a bad checksum is refused; the old bytes put back are served again.
	var original := FileAccess.get_file_as_bytes(path)
	var text := original.get_string_from_utf8()
	var checksum_at := text.find("\"checksum\"")
	if not _ok(checksum_at >= 0, "the file has an envelope checksum"): return
	var digit_at := text.find("\"", text.find(":", checksum_at)) + 1
	var changed := text.substr(0, digit_at) + ("1" if text[digit_at] != "1" else "2") + text.substr(digit_at + 1)
	var writer := FileAccess.open(path, FileAccess.WRITE)
	writer.store_string(changed)
	writer.close()
	var refused: Dictionary = slot._load_checked(path, settled)
	if not _ok(not refused.ok and str(refused.get("code", "")) == "CORRUPT_SAVE" and int(slot.verified_site_file_hits) == hits + 2, "changed bytes at the same path are read in full and refused", refused): return
	writer = FileAccess.open(path, FileAccess.WRITE)
	writer.store_buffer(original)
	writer.close()
	var restored: Dictionary = slot._load_checked(path, settled)
	if not _ok(restored.ok and int(slot.verified_site_file_hits) == hits + 3 and _difference(first, restored).is_empty(), "the old bytes put back are served again", restored.get("message", "")): return

	# The same path read for another Site is not the kept copy.
	var elsewhere := settled + Vector2i(1, 0) if not sites.has(settled + Vector2i(1, 0)) else settled + Vector2i(0, 1)
	var other: Dictionary = slot._load_checked(path, elsewhere)
	if not _ok(not other.ok and int(slot.verified_site_file_hits) == hits + 3, "the same file read for another Site is checked in full and refused", other): return

	# At most VERIFIED_SITE_FILE_LIMIT files are kept, the last read last in line (the least recently read leave first).
	var last := ""
	for at: Vector2i in sites:
		if slot._load_checked(slot.site_path(at), at).ok: last = slot.site_path(at)
	if not _ok(slot._verified_site_files.size() <= int(constants.VERIFIED_SITE_FILE_LIMIT) and slot._verified_site_file_order.size() == slot._verified_site_files.size() \
			and not last.is_empty() and str(slot._verified_site_file_order.back()) == last, "at most the limit is kept, the last read last in line",
			[slot._verified_site_files.size(), sites.size()]): return

	print("REGION_VERIFIED_SITE_FILE_PASS checks=%d" % checks)
	_finished = true
	quit(0)
