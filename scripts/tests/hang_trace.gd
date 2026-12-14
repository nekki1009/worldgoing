extends RefCounted
## Diagnostic only (scenario_food_log_probe.gd `--hang-trace`): where is the main thread when no frame ends? The game
## scripts are patched in this process only (nothing is written to disk): every top-level function with a one-line
## signature notes its number when it is entered, and a second thread samples that number about three thousand times a
## second. When no frame has ended for ten seconds it prints the functions seen most and the last changes between them.
## Written 2026-12-01 for a standstill of the world with no frame ending (a band's raid party reaching an unopened
## settlement): a stack of a running GDScript cannot be read from outside the process.
static var at := 0
static var frame := 0
static var names := PackedStringArray([""])
## "script:function" names whose every call prints its callers (the probe's `--stack-of=`).
static var stack_of := {}
static var _stop := false
static var _thread: Thread
## The probe's `--hang-trace-slow=<ms>` (0 = off): every frame longer than this prints its own most-seen functions
## (HANGSLOW), as the ten-second report does for a standstill (2026-12-03: the day-turn frames of a long run).
static var slow_ms := 0
## The probe's `--hang-trace-total`: at the end, the most-seen functions over the whole run (HANGTOTAL), for where
## ordinary frames spend their time (2026-12-03: a captain's town runs a game day in about three minutes at x16).
static var total := false
static var _totals := {}
static var _total_samples := 0

static func _collect(folder: String, found: Array[String]) -> void:
	var dir := DirAccess.open(folder)
	if dir == null: return
	for file: String in dir.get_files():
		if file.ends_with(".gd"): found.append(folder.path_join(file))
	for child: String in dir.get_directories():
		if child != "tests": _collect(folder.path_join(child), found)

static func _patched(path: String, source: String) -> String:
	var cr := char(13)
	var lines := source.split(char(10))
	var out := PackedStringArray()
	var declared := false
	var short := path.get_file().get_basename()
	var signature := RegEx.create_from_string("^(static +)?func +([A-Za-z_][A-Za-z_0-9]*) *[(].*: *$")
	for index: int in range(lines.size()):
		var line := lines[index]
		var bare := line.trim_suffix(cr)
		var tail := cr if line.ends_with(cr) else ""
		out.append(line)
		if not declared:
			if bare.begins_with("extends ") or bare.begins_with("class_name "):
				var next := lines[index + 1].trim_suffix(cr) if index + 1 < lines.size() else ""
				if not (next.begins_with("extends ") or next.begins_with("class_name ")):
					out.append("const __HT = preload(\"res://scripts/tests/hang_trace.gd\")" + tail)
					declared = true
			continue
		var found := signature.search(bare)
		if found == null: continue
		# The body's own indentation (a file may indent with spaces); a signature without a deeper body is left alone.
		var body := lines[index + 1].trim_suffix(cr) if index + 1 < lines.size() else ""
		var indent := body.substr(0, body.length() - body.lstrip(" " + char(9)).length())
		if indent.is_empty() or body.strip_edges().is_empty(): continue
		names.append(short + ":" + found.get_string(2))
		out.append(indent + "__HT.at = %d" % (names.size() - 1) + tail)
		if stack_of.has(short + ":" + found.get_string(2)):
			out.append(indent + "print('FUNCTRACE " + short + ":" + found.get_string(2) + " at ', Time.get_ticks_msec(), ' ms: ', str(get_stack()).left(1800))" + tail)
	return char(10).join(out) if declared else source

## Patches every script under `folders` (the tests are left alone). {patched, refused: [path]}.
static func instrument(folders: Array) -> Dictionary:
	var paths: Array[String] = []
	for folder: String in folders: _collect(folder, paths)
	paths.sort()
	var patched := 0
	var refused: Array[String] = []
	for path: String in paths:
		var script := load(path) as GDScript
		if script == null or script.source_code.is_empty(): continue
		var original := script.source_code
		var before := names.size()
		var changed := _patched(path, original)
		if changed == original: continue
		script.source_code = changed
		if script.reload(true) == OK:
			patched += 1
			continue
		script.source_code = original
		script.reload(true)
		names.resize(before)
		refused.append(path)
	return {"patched": patched, "functions": names.size() - 1, "refused": refused}

static func start() -> void:
	_thread = Thread.new()
	_thread.start(_watch)

static func stop() -> void:
	_stop = true
	if _thread != null and _thread.is_started(): _thread.wait_to_finish()
	if total and _total_samples > 0:
		var rows: Array = _totals.keys()
		rows.sort_custom(func(a: int, b: int) -> bool: return int(_totals[a]) > int(_totals[b]))
		var top: Array[String] = []
		for id: int in rows.slice(0, 60): top.append("%s %d" % [names[id] if id < names.size() else str(id), int(_totals[id])])
		print("HANGTOTAL %d samples: %s" % [_total_samples, "; ".join(top)])

static func _watch() -> void:
	var counts := {}
	var changes: Array[int] = []
	var last_at := -1
	var last_frame := -1
	var since := Time.get_ticks_msec()
	var samples := 0
	var told := 0
	var frame_counts := {}
	var frame_seen := frame
	var frame_since := Time.get_ticks_msec()
	var slow_told := 0
	while not _stop:
		OS.delay_usec(300)
		var now_at := at
		counts[now_at] = int(counts.get(now_at, 0)) + 1
		samples += 1
		if total:
			_totals[now_at] = int(_totals.get(now_at, 0)) + 1
			_total_samples += 1
		if slow_ms > 0:
			frame_counts[now_at] = int(frame_counts.get(now_at, 0)) + 1
			if frame != frame_seen:
				var took := Time.get_ticks_msec() - frame_since
				if took >= slow_ms and slow_told < 200:
					slow_told += 1
					var slow_rows: Array = frame_counts.keys()
					slow_rows.sort_custom(func(a: int, b: int) -> bool: return int(frame_counts[a]) > int(frame_counts[b]))
					var slow_top: Array[String] = []
					var total := 0
					for id: int in slow_rows: total += int(frame_counts[id])
					for id: int in slow_rows.slice(0, 25): slow_top.append("%s %d" % [names[id] if id < names.size() else str(id), int(frame_counts[id])])
					print("HANGSLOW frame %d took %d ms, %d samples: %s" % [frame_seen, took, total, "; ".join(slow_top)])
				frame_seen = frame
				frame_since = Time.get_ticks_msec()
				frame_counts.clear()
		if now_at != last_at:
			last_at = now_at
			changes.append(now_at)
			if changes.size() > 4000: changes = changes.slice(2000)
		if Time.get_ticks_msec() - since < 10000: continue
		var now_frame := frame
		# No frame, or (once the world is open) fewer than twenty frames, in ten seconds.
		if (now_frame == last_frame or now_frame > 30 and now_frame - last_frame < 20) and told < 14:
			told += 1
			var rows: Array = counts.keys()
			rows.sort_custom(func(a: int, b: int) -> bool: return int(counts[a]) > int(counts[b]))
			var top: Array[String] = []
			for id: int in rows.slice(0, 30): top.append("%s %d" % [names[id] if id < names.size() else str(id), int(counts[id])])
			var order: Array[String] = []
			for id: int in changes.slice(maxi(0, changes.size() - 80)): order.append(names[id] if id < names.size() else str(id))
			print("HANGTRACE %d frames in 10 s (frame %d); %d samples, most seen: %s" % [now_frame - last_frame, now_frame, samples, "; ".join(top)])
			print("HANGTRACE last changes: %s" % " > ".join(order))
		last_frame = now_frame
		counts.clear()
		samples = 0
		since = Time.get_ticks_msec()
