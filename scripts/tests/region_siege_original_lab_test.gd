extends SceneTree
## Siege contacts find the active Site's Lab through the bound main Lab (2026-12-13). Only a player's arrival caches the
## active Site in RegionSaveSlot._region_original_labs; a born or reopened world owns it through region_owner_lab. The NPC
## siege contact producer looked only in the cache, so in the captain 2 soak world (day 45) bandit band 102, going home
## from the player's village while the raid's siege there was still open, met that Site at its first route point and the
## step was refused COMMITTED_UNBOUND at every frame: the world stood still. Checks (pure, on a bare slot and Labs):
## - the active Site with no cache entry is the bound main Lab;
## - a cached original is preferred to the main Lab;
## - a cold Site with no cache entry has none (the producers still refuse it COMMITTED_UNBOUND);
## - the main Lab of another Site, or no wired main Lab, gives none for the active Site.
## Output: REGION_SIEGE_ORIGINAL_LAB_PASS on success; quit(1) on any failure.
## `--patch=<res script>|<file>` (repeatable) for the red run with the parent scripts.

const ACTIVE := "siege_lab_test:1:1"
const COLD := "siege_lab_test:2:1"

var checks := 0
var _finished := false
var _labs: Array = []

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_SIEGE_ORIGINAL_LAB_FAIL: ", message, " ", str(detail))
	print("REGION_SIEGE_ORIGINAL_LAB_FAIL: ", message)
	_free_labs()
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_SIEGE_ORIGINAL_LAB OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _free_labs() -> void:
	for lab: Variant in _labs:
		if is_instance_valid(lab): lab.free()
	_labs.clear()

func _lab(site_id: String) -> TerrainLab:
	var lab := TerrainLab.new()
	lab.terrain = TerrainData.new()
	lab.terrain.site = {"id": site_id}
	_labs.append(lab)
	return lab

## The lookup under test, called by name so this file parses against the parent scripts (the red run).
func _lookup(slot: Variant, owner: String) -> Variant:
	if not slot.has_method("_region_siege_original_lab"): return "NO_HELPER"
	return slot.call("_region_siege_original_lab", owner)

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_SIEGE_ORIGINAL_LAB patched %s with %s" % [pair[0], pair[1]])

	var slot: Variant = RegionSaveSlot.new()
	slot.control["active_site_id"] = ACTIVE
	var main := _lab(ACTIVE)
	slot.region_owner_lab = Callable(main, "_region_gameplay_owner_lab")
	if not _check(slot.region_owner_lab.is_valid(), "the main Lab's owner adapter is wired"): return

	var found: Variant = _lookup(slot, ACTIVE)
	if not _check(found is TerrainLab and found == main, "the active Site with no cache entry is the bound main Lab", found): return

	var cached := _lab(ACTIVE)
	slot._region_original_labs[ACTIVE] = cached
	found = _lookup(slot, ACTIVE)
	if not _check(found == cached, "a cached original of the active Site is preferred", found): return
	slot._region_original_labs.erase(ACTIVE)

	found = _lookup(slot, COLD)
	if not _check(found == null, "a cold Site with no cache entry has no Lab", found): return
	var cold := _lab(COLD)
	slot._region_original_labs[COLD] = cold
	found = _lookup(slot, COLD)
	if not _check(found == cold, "a cached cold Site is its cached original", found): return

	var elsewhere := _lab(COLD)
	slot.region_owner_lab = Callable(elsewhere, "_region_gameplay_owner_lab")
	found = _lookup(slot, ACTIVE)
	if not _check(found == null, "the main Lab of another Site is not the active Site's", found): return
	slot.region_owner_lab = Callable()
	found = _lookup(slot, ACTIVE)
	if not _check(found == null, "with no wired main Lab the active Site has none", found): return

	print("REGION_SIEGE_ORIGINAL_LAB_PASS checks=", checks)
	_finished = true
	_free_labs()
	quit(0)
