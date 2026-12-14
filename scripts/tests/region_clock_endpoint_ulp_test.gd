extends SceneTree
## A Region step's completed endpoint is checked against its published journal end to the size of the world clock.
## RegionSaveSlot.commit_region_gameplay_progress compared the world clock with the step's journal end to a fixed 1e-8.
## The two reach one endpoint by different sums (the world adds the step's game seconds from its action width; the
## journal end is its begin plus the game seconds asked for), and past 2^26 s (day 776.7) one unit in the last place of
## the world clock is 1.49e-8. Found 2026-12-12: the chief 8 world loaded on day 833 refused its first step at a minute
## end CLOCK_CONTRACT (原 consumer 完成端點與已發布 journal 不同), world 71971260.0 and journal end one ULP below it.
## Checks, on a bare slot (no world, no Site):
## - arithmetic: the found world clock and journal end are one ULP (1.49e-8) apart, past 2^26;
## - the commit accepts that endpoint;
## - it still refuses an end 1e-6 away, and at a small world clock still refuses 2e-8 (1e-8 there, as before).
## Output: REGION_CLOCK_ENDPOINT_ULP_PASS on success; quit(1) on any failure.
## `--patch=<res script>|<file>` for the red run: the parent region_save_slot.gd refuses the found endpoint CLOCK_CONTRACT.

const ULP_2_26 := 0.000000014901161193847656 # 2^-26: one unit in the last place from 2^26 to 2^27.
const FOUND_WORLD := 71971260.0
const FOUND_BEGIN := 71971248.0
const ACTION_BEGIN := 74983.425
const ACTION_END := 74983.4375

var checks := 0
var _finished := false

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_CLOCK_ENDPOINT_ULP_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_CLOCK_ENDPOINT_ULP OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _commit(world: float, begin: float, end: float) -> Dictionary:
	var slot := RegionSaveSlot.new()
	slot._marker = {"generation": 7}
	slot.control = {"logical_game_seconds": world, "active_site_id": "",
		"fire_clock": {"epoch": "fire_endpoint", "sequence": 2399452, "action_seconds": ACTION_END, "index": {}}}
	slot.region_registry().revision = 5
	var prepared := {"ok": true, "generation": 7, "revision": 4, "battles": {}, "cold_labs": {}, "permits": {}, "parties": {},
		"interval": {"epoch": "fire_endpoint", "sequence": 2399452, "game_begin": begin, "game_end": end,
			"action_begin": ACTION_BEGIN, "action_end": ACTION_END}}
	return slot.commit_region_gameplay_progress(prepared)

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_CLOCK_ENDPOINT_ULP patched %s with %s" % [pair[0], pair[1]])

	# The found endpoint: the journal end one ULP below the world clock.
	var journal_end := FOUND_WORLD - ULP_2_26
	if not _check(journal_end > 67108864.0 and journal_end < FOUND_WORLD and FOUND_WORLD - journal_end > 0.00000001,
		"the journal end %.9f is %.4f e-8 below the world clock %.1f" % [journal_end, (FOUND_WORLD - journal_end) * 100000000.0, FOUND_WORLD]): return
	if not _check(journal_end + ULP_2_26 == FOUND_WORLD and journal_end + ULP_2_26 * 0.25 == journal_end, "that is one unit in the last place"): return

	var accepted := _commit(FOUND_WORLD, FOUND_BEGIN, journal_end)
	if not _check(bool(accepted.get("ok", false)) and bool(accepted.get("complete", false)), "the commit accepts the found endpoint", accepted): return
	var far := _commit(FOUND_WORLD, FOUND_BEGIN, FOUND_WORLD - 0.000001)
	if not _check(str(far.get("code", "")) == "CLOCK_CONTRACT", "an end 1e-6 away is refused", far): return
	var small := _commit(1000.0, 998.0, 1000.0 - 0.00000002)
	if not _check(str(small.get("code", "")) == "CLOCK_CONTRACT", "at a small world clock an end 2e-8 away is refused", small): return
	var small_ok := _commit(1000.0, 998.0, 1000.0 - 0.000000005)
	if not _check(bool(small_ok.get("ok", false)), "and an end 5e-9 away is accepted, as before", small_ok): return
	_finished = true
	print("REGION_CLOCK_ENDPOINT_ULP_PASS: ", checks, " checks; a step's endpoint is checked to the size of the world clock")
	quit(0)
