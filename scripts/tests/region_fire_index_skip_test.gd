extends SceneTree
## The incremental fire clock check skips the index entries it passed before and that are unchanged (2026-12-11 perf),
## and answers as the full check does. Pure: no world. Checks:
## - a clock with 300 Sites grown by 3000 steps, a few Sites moving or appearing on each step: at every step the
##   incremental and the full check agree;
## - a value that changes type (active true to 1, sequence to a String) is refused at once, and accepted again put back;
## - an entry that moves past the clock's end is refused at once;
## - a Site key that becomes a StringName is refused at once;
## - a shortened last row (the clock steps back one step) refuses an entry that the step past it had made valid;
## - an unchanged index costs less than half of one whose every entry changed (checked in full, as before).
## Output: REGION_FIRE_INDEX_SKIP_PASS on success; quit(1) on any failure.
const Slot = preload("res://scripts/region_lab/region_save_slot.gd")

var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition: return true
	printerr("REGION_FIRE_INDEX_SKIP_FAIL: ", message, " ", str(detail))
	quit(1)
	return false

func _agree(clock: Dictionary, game: float, expect_ok: bool, message: String) -> bool:
	var grown: Dictionary = Slot.validate_fire_clock_grown(clock, game)
	var full: Dictionary = Slot.validate_fire_clock(clock, game)
	return _check(grown.ok == expect_ok and full.ok == expect_ok and str(grown.get("code", "")) == str(full.get("code", "")), message, [grown, full])

func _site(clock: Dictionary, game: float) -> Dictionary:
	return {"coordinate": [1, 2], "active": true, "sequence": int(clock.sequence), "action_seconds": float(clock.action_seconds), "game_seconds": game}

func _run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261211
	var clock: Dictionary = {"version": 1, "epoch": "fire_index_test", "action_seconds": 0.0, "sequence": 0, "base_game_seconds": 0.0, "journal": [], "index": {}}
	for n: int in range(300): clock.index["site_%d" % n] = {"coordinate": [n, 4], "active": false, "sequence": 0, "action_seconds": 0.0, "game_seconds": 0.0}
	var game := 0.0
	for at: int in range(3000):
		var preview: Dictionary = Slot.preview_fire_interval(clock, game, 1.0 / 30.0, 1.0, 0.0)
		if not _check(preview.ok, "step %d is accepted" % at, preview): return
		Slot.append_completed_fire_interval(clock, preview)
		game = float(preview.game_end)
		for _moved: int in range(3): clock.index["site_%d" % rng.randi_range(0, 299)] = _site(clock, game)
		if at % 500 == 0: clock.index["new_%d" % at] = _site(clock, game)
		if at % 10 == 0 and not _agree(clock, game, true, "both checks accept the clock at step %d" % at): return

	# Changed values, each put back afterwards.
	var entry: Dictionary = clock.index["site_7"]
	var kept: Dictionary = entry.duplicate(true)
	entry.active = 1
	if not _agree(clock, game, false, "active true or false changed to 1 is refused"): return
	entry.active = kept.active
	if not _agree(clock, game, true, "and accepted put back"): return
	entry.sequence = str(kept.sequence)
	if not _agree(clock, game, false, "a sequence changed to a String is refused"): return
	entry.sequence = kept.sequence
	entry.action_seconds = float(clock.action_seconds) + 1.0
	if not _agree(clock, game, false, "an entry past the clock's end is refused"): return
	entry.action_seconds = kept.action_seconds
	if not _agree(clock, game, true, "and accepted put back"): return

	# A StringName key in place of the String one.
	var moved: Dictionary = clock.index["site_9"]
	clock.index.erase("site_9")
	clock.index[&"site_9"] = moved
	if not _agree(clock, game, false, "a StringName Site key is refused"): return
	clock.index.erase(&"site_9")
	clock.index["site_9"] = moved
	if not _agree(clock, game, true, "and accepted put back"): return

	# The last row is extended by one step and a Site is marked at that step; then the step is taken back in place.
	var last: Dictionary = clock.journal.back()
	var row_before: Dictionary = last.duplicate(true)
	var rows_before: int = clock.journal.size()
	var clock_before := [int(clock.sequence), float(clock.action_seconds)]
	var game_before := game
	var preview: Dictionary = Slot.preview_fire_interval(clock, game, 1.0 / 30.0, 1.0, 0.0)
	Slot.append_completed_fire_interval(clock, preview)
	game = float(preview.game_end)
	if not _check(clock.journal.size() == rows_before and is_same(clock.journal.back(), last), "the step extends the last row"): return
	clock.index["late"] = _site(clock, game)
	if not _agree(clock, game, true, "the Site marked at the new step is accepted"): return
	for field: String in row_before: last[field] = row_before[field]
	clock.sequence = clock_before[0]
	clock.action_seconds = clock_before[1]
	game = game_before
	if not _agree(clock, game, false, "with the step taken back, that Site is past the end and refused"): return
	clock.index.erase("late")
	if not _agree(clock, game, true, "and the clock without it is accepted"): return

	# What the index costs: nothing changed (every entry skipped) against every entry changed (each checked in full, as
	# every call did before; the coordinate is not one of the checked values, so the answer stays the same).
	var identities: Array = clock.index.keys()
	Slot.validate_fire_clock_grown(clock, game)
	var began := Time.get_ticks_usec()
	for _n: int in range(200): Slot.validate_fire_clock_grown(clock, game)
	var unchanged_usec := Time.get_ticks_usec() - began
	var changed_usec := 0
	for n: int in range(200):
		for identity: String in identities: clock.index[identity].coordinate = [n, 5]
		began = Time.get_ticks_usec()
		var answer: Dictionary = Slot.validate_fire_clock_grown(clock, game)
		changed_usec += Time.get_ticks_usec() - began
		if not _check(answer.ok, "the clock with every coordinate changed is accepted", answer): return
	print("REGION_FIRE_INDEX_SKIP index=%d unchanged=%dus all_changed=%dus for 200 checks" % [clock.index.size(), unchanged_usec, changed_usec])
	if not _check(unchanged_usec * 2 < changed_usec, "skipping unchanged entries costs less than checking them", [unchanged_usec, changed_usec]): return
	if not _check(Slot.validate_fire_clock_grown(clock, game).ok and Slot.validate_fire_clock(clock, game).ok, "the clock is still accepted"): return
	print("REGION_FIRE_INDEX_SKIP_PASS: ", checks, " checks; the index skip agrees with the full check")
	quit(0)
