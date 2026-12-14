extends SceneTree
## A Region step narrower than its clocks can show, on day 320 of a captain's soak world (2026-12-14), three ways:
## - TerrainLab's owner guard (_region_original_interval_guard) reads a step's action width back from its two clock ends and
##   compared it with the tactical width, written as asked, to a fixed ACTION_TIME_EPSILON (1e-12). Past 16384 s the two
##   differ by up to half a ULP of the clock: a fight's minute-end step of 0.025 s at action 29042 s read back
##   0.025 + 1.455e-12 and was refused REGION_UNCLIPPED_TACTICAL at every retry.
## - The world saved while it stood still held a cold Site's minute clock 7.4e-7 game s ahead of its fire settlement; its
##   replay refused every bind REGION_OWNER_UNCLIPPED_ENDPOINT until it began on the settlement's clock
##   (_anchor_replay_clock).
## - A villager's pending death was left 1.395e-12 s by the steps counting it down; the owner limit clipped every step to it,
##   at x16 a step of 1.3e-9 game s that the world clock (ULP 3.7e-9 there) does not show, and the world stood still with
##   no refusal (REGION_EVENT_PENDING at every frame). Timer clips are now at least ACTION_WIDTH_EPSILON.
## Checks, on a bare owner Lab (source, epoch, sequence and clock guards real; fire, siege and melee activity stubbed off,
## as region_owner_source_residue_test does):
## - arithmetic: the found step reads back 0.025 + 1.455e-12, over 1e-12;
## - the guard accepts it with the whole step tactical in a fight, and a step that reads back over 1e-12 short of its
##   tactical width (found by search on the same clock);
## - it still refuses a tactical share 1e-6 short of the fight's demand (REGION_UNCLIPPED_TACTICAL) and a tactical width
##   1e-6 over the step (REGION_OWNER_CLOCK);
## - the replay anchor: the found clock 7.4e-7 s ahead reads the settlement and its supply ledger follows; a residue under
##   1e-8 s, a gap over SITE_CLOCK_SNAP and a gap into another minute are left as they are;
## - the owner limit with the found death residue is at least ACTION_WIDTH_EPSILON and moves the found world clock at x16;
##   a death 0.01 s away still clips the step to 0.01 s.
## Output: REGION_STEP_RESOLUTION_PASS on success; quit(1) on any failure.
## `--patch=<res script>|<file>` for the red run: the parent terrain_lab.gd refuses the found step REGION_UNCLIPPED_TACTICAL.

class GuardLab extends TerrainLab:
	func _fire_step_guard() -> Dictionary: return {"ok": true}
	func _fire_activity() -> bool: return false
	func _siege_tactical_active() -> bool: return false
	func _region_melee_tactical_demand() -> bool: return false

const STEP := 0.025
const SHORT_STEP := 0.03
const FOUND_ACTION := 29042.401264202792
const FOUND_GAME := 27655198.5
const FOUND_COMBAT_LEFT := 6.766666666713718
const EPOCH := "fire_2c42ffdc4f99dd579b030f9ebb00d8e1"
const SEQUENCE := 930534
# The replayed cold Site's saved clock and its fire settlement (Site 1172:13252 of the same world).
const ANCHOR_MINUTE := 460860
const ANCHOR_PHASE := 0.533333345691842
const ANCHOR_SETTLED := 27651632.0

var checks := 0
var _finished := false

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_STEP_RESOLUTION_FAIL: ", message, " ", str(detail))
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_STEP_RESOLUTION OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

func _owner(action_begin: float, combat_left: float) -> TerrainLab:
	var lab: TerrainLab = GuardLab.new()
	lab.terrain = TerrainData.new()
	lab.site_controller = SiteController.new()
	lab.add_child(lab.site_controller)
	lab.simulation_speed = 1.0
	lab.fire_action_cursor = action_begin
	lab.terrain.site = {"combat_left": combat_left, "simulation_settlement": {"version": 1, "last_settled_game_seconds": FOUND_GAME},
		"fire_settlement": {"version": 1, "epoch": EPOCH, "sequence": SEQUENCE - 1, "action_seconds": action_begin, "game_seconds": FOUND_GAME}}
	return lab

func _interval(action_begin: float, tactical: float, step: float) -> Dictionary:
	return {"epoch": EPOCH, "sequence": SEQUENCE, "action_begin": action_begin, "action_end": action_begin + step,
		"game_begin": FOUND_GAME, "game_end": FOUND_GAME + SiteRuntime.game_seconds(step), "tactical_seconds": tactical, "scale": 1.0}

func _guard(action_begin: float, tactical: float, combat_left: float = FOUND_COMBAT_LEFT, step: float = STEP) -> Dictionary:
	var lab := _owner(action_begin, combat_left)
	var result: Dictionary = lab._region_original_interval_guard(_interval(action_begin, tactical, step))
	lab.free()
	return result

func _anchored(minute: int, phase: float, settled: float) -> Dictionary:
	var lab: TerrainLab = GuardLab.new()
	lab.terrain = TerrainData.new()
	var site_game := (float(minute) + phase) * 60.0
	lab.terrain.site = {"minute": minute, "phase": phase, "person_supply": {"7": {"at": site_game, "cohorts": []}}}
	if lab.has_method("_anchor_replay_clock"): lab.call("_anchor_replay_clock", settled)
	var after := {"minute": int(lab.terrain.site.minute), "phase": float(lab.terrain.site.phase), "ledger": float(lab.terrain.site.person_supply["7"].at),
		"anchor": lab.has_method("_anchor_replay_clock")}
	lab.free()
	return after

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_STEP_RESOLUTION patched %s with %s" % [pair[0], pair[1]])

	# The found step, as RegionSaveSlot.preview_fire_interval writes it.
	var read_back := (FOUND_ACTION + STEP) - FOUND_ACTION
	if not _check(read_back - STEP > 0.000000000001 and read_back - STEP < 0.000000000002, "the found step reads back %s s over its width" % str(read_back - STEP), read_back): return
	var found := _guard(FOUND_ACTION, STEP)
	if not _check(found.get("ok", false), "the found fight step, wholly tactical, is accepted", found): return
	var quiet := _guard(FOUND_ACTION, 0.0, 0.0)
	if not _check(quiet.get("ok", false), "the same step out of a fight, with no tactical share, is accepted", quiet): return

	# On the same clock a 0.03 s step reads back short of its width (and of its tactical width) by over 1e-12: within one
	# binade of the clock every begin rounds a given width the same way.
	var short_read := (FOUND_ACTION + SHORT_STEP) - FOUND_ACTION
	if not _check(SHORT_STEP - short_read > 0.000000000001 and SHORT_STEP - short_read < 0.000000000002, "a %s s step reads back %s s short" % [str(SHORT_STEP), str(SHORT_STEP - short_read)], short_read): return
	var short := _guard(FOUND_ACTION, SHORT_STEP, FOUND_COMBAT_LEFT, SHORT_STEP)
	if not _check(short.get("ok", false), "that step, wholly tactical, is accepted", short): return

	var under := _guard(FOUND_ACTION, STEP - 0.000001)
	if not _check(str(under.get("code", "")) == "REGION_UNCLIPPED_TACTICAL", "a tactical share 1e-6 short of the fight's demand is refused", under): return
	var over := _guard(FOUND_ACTION, STEP + 0.000001)
	if not _check(str(over.get("code", "")) == "REGION_OWNER_CLOCK", "a tactical width 1e-6 over the step is refused", over): return

	# The cold replay begins on its fire settlement's clock.
	var found_gap := (float(ANCHOR_MINUTE) + ANCHOR_PHASE) * 60.0 - ANCHOR_SETTLED
	if not _check(found_gap > 0.0000007 and found_gap < 0.0000008, "the found Site clock is %s s ahead of its settlement" % str(found_gap), found_gap): return
	var anchored := _anchored(ANCHOR_MINUTE, ANCHOR_PHASE, ANCHOR_SETTLED)
	if not _check(anchored.anchor, "the Lab anchors a replay's clock", anchored): return
	var anchored_game := (float(anchored.minute) + float(anchored.phase)) * 60.0
	if not _check(anchored.minute == ANCHOR_MINUTE and absf(anchored_game - ANCHOR_SETTLED) <= 0.00000001, "the found clock reads its settlement (%s s off)" % str(anchored_game - ANCHOR_SETTLED), anchored): return
	if not _check(float(anchored.ledger) == anchored_game, "its supply ledger follows the clock", anchored): return
	var settled_phase := ANCHOR_SETTLED / 60.0 - float(ANCHOR_MINUTE)
	var residue := _anchored(ANCHOR_MINUTE, settled_phase + 0.0000000000001, ANCHOR_SETTLED)
	if not _check(float(residue.phase) == settled_phase + 0.0000000000001, "a residue under 1e-8 s is left", residue): return
	var far := _anchored(ANCHOR_MINUTE, settled_phase + 0.0001, ANCHOR_SETTLED)
	if not _check(float(far.phase) == settled_phase + 0.0001, "a gap over SITE_CLOCK_SNAP (6e-3 s) is left", far): return
	var other_minute := _anchored(ANCHOR_MINUTE + 1, 0.0000000001, float(ANCHOR_MINUTE + 1) * 60.0 - 0.0000005)
	if not _check(int(other_minute.minute) == ANCHOR_MINUTE + 1 and float(other_minute.phase) == 0.0000000001, "a settlement in the minute before is left", other_minute): return

	# The pending death's residue (Site 1171:13253, person 552, world 27659672.000000004 at x16).
	var owner := _owner(FOUND_ACTION, 0.0)
	owner.simulation_speed = 16.0
	owner.terrain.site["phase"] = 0.53333333338378
	owner.site_controller._pending_deaths[552] = 0.0000000000013953283
	var residue_limit: float = owner._region_owner_action_limit(1.0 / 30.0, 0.0)
	var world := 27659672.000000004
	if not _check(residue_limit >= 0.000000001 and residue_limit < 0.0000001, "a death's 1.395e-12 s residue clips the step to %s s, not under the width epsilon" % str(residue_limit), residue_limit): return
	if not _check(world + SiteRuntime.game_seconds(residue_limit) * 16.0 > world, "that step moves the world clock at x16", residue_limit): return
	owner.site_controller._pending_deaths[552] = 0.01
	var genuine_limit: float = owner._region_owner_action_limit(1.0 / 30.0, 0.0)
	if not _check(genuine_limit == 0.01, "a death 0.01 s away still clips the step to it", genuine_limit): return
	owner.free()

	_finished = true
	print("REGION_STEP_RESOLUTION_PASS: ", checks, " checks; a step narrower than its clocks show is never asked for or refused")
	quit(0)
