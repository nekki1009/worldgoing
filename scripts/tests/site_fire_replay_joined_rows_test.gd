extends SceneTree
## A long absence's cold replay joins the quiet journal rows before its exact tail (TerrainLab._join_quiet_segments). A
## joined row has no live width: it stands on its average width and replays as cold steps
## (TerrainLab._fire_replay_build_boundaries marks it averaged). The rows below are the six that stood a band's lair
## still on 2026-12-09 (SOAK1209B captain game, sequences 104703-104708 at x16): cut at a minute 32 s into a 32-second
## step, they alternate 28 and 32 game s, and their average width 1/32 action s sums to the end exactly. The old search
## took them for six live 30-second steps; the first crossed the lair's minute and the formal step refused it for good
## (REGION_OWNER_UNCLIPPED_ENDPOINT).
## Checks: the six quiet rows join into one averaged segment, the next row (tactical time) stays apart and is not
## averaged; the segment is marked joined; its boundaries begin and end where the rows did and its steps are its average width; a single
## journal row of four live steps still finds its live width (not averaged); without the long-absence mode the rows are
## not joined and nothing is averaged; with tactical joining (a long absence of a Site with no fire of its own, 2026-12-10)
## the row with tactical time joins too, its tactical time kept, and the whole segment is averaged.
## `--patch=<res script>|<file>` for the red run (.godot-temp/probe/old/terrain_lab_joined_rows_live_width.gd.txt fails
## "the joined segment is averaged"). Output: SITE_FIRE_REPLAY_JOINED_ROWS_PASS on success; quit(1) on any failure.

var checks := 0
var _finished := false

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: _fail("120-second deadline"))
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("SITE_FIRE_REPLAY_JOINED_ROWS_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_FIRE_REPLAY_JOINED_ROWS OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _row(sequence: int, action_begin: float, action_end: float, game_begin: float, game_end: float, tactical: float = 0.0, steps: int = 1) -> Dictionary:
	return {"first_sequence": sequence, "last_sequence": sequence, "action_begin": action_begin, "action_end": action_end,
		"game_begin": game_begin, "game_end": game_end, "scale": 16.0, "tactical_seconds": tactical, "steps": steps}

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("SITE_FIRE_REPLAY_JOINED_ROWS patched %s with %s" % [pair[0], pair[1]])
	var rows: Array[Dictionary] = [
		_row(104703, 3257.65833333334, 3257.687500000007, 3126752.0, 3126780.0),
		_row(104704, 3257.687500000007, 3257.72083333334, 3126780.0, 3126812.0),
		_row(104705, 3257.72083333334, 3257.750000000007, 3126812.0, 3126840.0),
		_row(104706, 3257.750000000007, 3257.78333333334, 3126840.0, 3126872.0),
		_row(104707, 3257.78333333334, 3257.812500000007, 3126872.0, 3126900.0),
		_row(104708, 3257.812500000007, 3257.84583333334, 3126900.0, 3126932.0),
		_row(104709, 3257.84583333334, 3257.875000000007, 3126932.0, 3126960.0, 0.029166666666696983),
	]
	# The 12/09 coincidence itself: six steps of the average width land on the end exactly.
	var begin := float(rows[0].action_begin)
	var end := float(rows[5].action_end)
	var at := begin
	for _step: int in 6: at += (end - begin) / 6.0
	if not _check(at == end and (end - begin) / 6.0 == 1.0 / 32.0, "six steps of the average width 1/32 reach the six rows' end exactly", [at, end]): return

	var joined := TerrainLab._join_quiet_segments(rows, 3127000.0)
	var lab := TerrainLab.new()
	var built: Dictionary = lab._fire_replay_build_boundaries(joined, begin, true)
	var averaged: Dictionary = built.get("averaged", {})
	var bounds: Array = built.get("boundaries", [])
	if not _check(joined.size() == 2 and built.get("ok", false) and averaged.has(0) and not averaged.has(1), "the joined segment is averaged; the row with tactical time after it is not", [built, joined]): return
	if not _check(int(joined[0].steps) == 6 and bool(joined[0].get("joined", false)) and int(joined[0].last_sequence) == 104708 \
			and float(joined[0].action_end) == end and int(joined[1].first_sequence) == 104709 and not bool(joined[1].get("joined", false)),
			"the six quiet rows joined into one segment marked joined; the row with tactical time stays apart", joined): return
	var first: Array = bounds[0]
	if not _check(first.size() == 7 and float(first[0]) == begin and float(first[6]) == end and absf(float(first[1]) - begin - 1.0 / 32.0) < 0.000000001 \
			and bounds[1] == [end, float(rows[6].action_end)], "its boundaries begin and end where the rows did, its steps the average width", bounds): return

	# One journal row of four live steps of the exchange width: its live width is found, nothing averaged.
	var live_begin := 1000.0
	var live_end := live_begin
	for _step: int in 4: live_end += TerrainLab.EXCHANGE_ACTION_STEP
	var single: Array[Dictionary] = [_row(1, live_begin, live_end, 0.0, 128.0, 0.0, 4)]
	var live: Dictionary = lab._fire_replay_build_boundaries(single, live_begin, true)
	if not _check(live.get("ok", false) and live.get("averaged", {}).is_empty() and Array(live.boundaries[0]).size() == 5 \
			and absf(float(live.boundaries[0][1]) - live_begin - TerrainLab.EXCHANGE_ACTION_STEP) < 0.000000001, "a single row of four live steps keeps its live width", live): return

	# Without the long-absence mode the rows stay apart and every step is a live step.
	var apart: Dictionary = lab._fire_replay_build_boundaries(rows, begin, false)
	if not _check(apart.get("ok", false) and apart.get("averaged", {}).is_empty() and Array(apart.boundaries).size() == 7, "without a long absence nothing is joined or averaged", apart): return

	# A Site with no fire of its own (2026-12-10): rows with tactical time elsewhere in the world join as well.
	var with_tactical := TerrainLab._join_quiet_segments(rows, 3127000.0, true)
	var built_tactical: Dictionary = lab._fire_replay_build_boundaries(with_tactical, begin, true)
	if not _check(with_tactical.size() == 1 and int(with_tactical[0].steps) == 7 and bool(with_tactical[0].get("joined", false)) and int(with_tactical[0].last_sequence) == 104709 \
			and absf(float(with_tactical[0].tactical_seconds) - float(rows[6].tactical_seconds)) < 0.000000001 and float(rows[6].tactical_seconds) > 0.0 \
			and built_tactical.get("ok", false) and built_tactical.get("averaged", {}).has(0) and float(Array(built_tactical.boundaries[0]).back()) == float(rows[6].action_end),
			"with tactical joining the row with tactical time joins too, its tactical time kept, the segment averaged", [with_tactical, built_tactical]): return
	if not _check(float(rows[6].tactical_seconds) > 0.0 and int(rows[0].steps) == 1 and not rows[0].has("joined"), "the journal rows themselves are untouched", rows): return
	lab.free()
	_finished = true
	print("SITE_FIRE_REPLAY_JOINED_ROWS_PASS: ", checks, " checks; joined quiet rows stand on their average width")
	quit(0)
