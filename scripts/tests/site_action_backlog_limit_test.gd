extends "res://scripts/tests/site_fire_shared_step_test.gd"
## 欠帳上限 (2026-12-09): TerrainLab's action backlog (_action_time_remainder) is bounded where a live frame's budget ends.
## On the real Lab tree of the fire shared-step fixture:
## - a frame with a budget that owes 100 action seconds takes its steps and leaves at most ACTION_BACKLOG_LIMIT owed;
## - the Lab's own action clock record stays valid (the open tail is within the backlog);
## - a backlog under the limit is left as it is: only the fed time and the steps taken change it;
## - a caller that gives no budget is owed every second it fed: the backlog drains to under one step;
## - through _process, as the engine calls it, the same holds, and later frames do not take the forgiven time.
## Prints SITE_ACTION_BACKLOG_LIMIT_PASS / _FAIL.

func _backlog_check(value: bool, label: String, detail: Variant = null) -> bool:
	fire_checks += 1
	if not value:
		fire_failed = true
		push_error("SITE_ACTION_BACKLOG_LIMIT_FAIL: " + label + ("" if detail == null else " " + str(detail)))
	return value

func _backlog_finish(ok: bool, reason: String) -> void:
	print("SITE_ACTION_BACKLOG_LIMIT_", "PASS" if ok else "FAIL", ": ", reason)
	_finish_fire(ok, reason)

func _run() -> void:
	# `--patch=<res script>|<file>` (the red run): this process runs that script with the source of <file>.
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _backlog_check(patched != null and not candidate.is_empty(), "the patch is read", argument): _backlog_finish(false, "patch"); return
		patched.source_code = candidate
		if not _backlog_check(patched.reload(true) == OK, "the patched script compiles", pair[0]): _backlog_finish(false, "patch"); return
		print("SITE_ACTION_BACKLOG_LIMIT patched %s with %s" % [pair[0], pair[1]])
	var limit: float = TerrainLab.ACTION_BACKLOG_LIMIT
	var step: float = TerrainLab.EXCHANGE_ACTION_STEP
	if not _backlog_check(limit >= step * 4.0 and limit <= 2.0, "the limit repays a hitch and is no debt a player would watch being repaid", limit): _backlog_finish(false, "limit"); return
	var lab := _new_fire_lab()
	lab.terrain.site.combat_left = 0.0
	if not _backlog_check(lab.site_controller.original_step_fault_guard().ok, "the fixture's Lab steps"): _backlog_finish(false, "fixture"); return

	# A frame with a budget: the debt beyond the limit is forgiven when the budget ends.
	lab._action_time_remainder = 100.0
	lab._action_step_remaining = 0.0
	var cursor := lab.fire_action_cursor
	lab._advance_action_time(1.0 / 60.0, 1) # one microsecond: the budget ends after the first step
	var taken: float = lab.fire_action_cursor - cursor
	if not _backlog_check(lab.site_controller.original_step_fault_guard().ok and taken > 0.0 and taken <= step + 0.000000001,
		"a frame whose budget is spent took its step", taken): _backlog_finish(false, "budget step"); return
	if not _backlog_check(lab._action_time_remainder <= limit + 0.000000001 and lab._action_time_remainder >= lab._action_step_remaining - 0.000000001,
		"with the budget spent the Lab owes no more than the limit", [lab._action_time_remainder, lab._action_step_remaining]): _backlog_finish(false, "limit applied"); return
	if not _backlog_check(TerrainLab._region_action_clock_valid({"_action_time_remainder": lab._action_time_remainder, "_action_step_remaining": lab._action_step_remaining}),
		"the bounded backlog is a valid action clock for a save"): _backlog_finish(false, "clock valid"); return

	# A backlog under the limit: nothing is forgiven.
	lab._action_time_remainder = limit * 0.5
	lab._action_step_remaining = 0.0
	cursor = lab.fire_action_cursor
	lab._advance_action_time(1.0 / 60.0, 1)
	taken = lab.fire_action_cursor - cursor
	if not _backlog_check(taken > 0.0 and absf(lab._action_time_remainder - (limit * 0.5 + 1.0 / 60.0 - taken)) < 0.0000001,
		"a backlog under the limit only loses the steps taken", [lab._action_time_remainder, taken]): _backlog_finish(false, "under the limit"); return

	# No budget: every fed second is taken (tests, replays and other direct callers).
	lab._action_time_remainder = 0.0
	lab._action_step_remaining = 0.0
	cursor = lab.fire_action_cursor
	lab._advance_action_time(limit * 3.0)
	if not _backlog_check(lab.site_controller.original_step_fault_guard().ok and absf(lab.fire_action_cursor - cursor - limit * 3.0) < step + 0.0000001 and lab._action_time_remainder < step + 0.0000001,
		"a caller without a budget is owed every second it fed", [lab.fire_action_cursor - cursor, lab._action_time_remainder]): _backlog_finish(false, "no budget"); return

	# The engine's own call: _process with a large debt on the books (as a save made before the limit carries).
	lab._action_time_remainder = 819.0
	lab._action_step_remaining = 0.0
	lab.set_process(true)
	cursor = lab.fire_action_cursor
	var began := Time.get_ticks_msec()
	for _frame: int in range(4): await process_frame
	if not _backlog_check(lab._action_time_remainder <= limit + 0.000000001, "after the engine's own frames the old debt is gone", lab._action_time_remainder): _backlog_finish(false, "process"); return
	var first: float = lab.fire_action_cursor - cursor
	# From here the Lab keeps up with real time: what it advances is what the frames feed, plus at most the limit.
	cursor = lab.fire_action_cursor
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 1500: await process_frame
	var real: float = float(Time.get_ticks_msec() - began) / 1000.0
	var advanced: float = lab.fire_action_cursor - cursor
	lab.set_process(false)
	if not _backlog_check(advanced <= real * maxf(1.0, Engine.time_scale) + limit + step * 2.0 and advanced > 0.0,
		"later frames advance what real time feeds, not the forgiven debt", {"advanced": advanced, "real": real, "first": first}): _backlog_finish(false, "later frames"); return
	_backlog_finish(not fire_failed, "%d checks; limit %.2f action s; %.3f action s in %.3f real s after an 819 s debt" % [fire_checks, limit, advanced, real])
