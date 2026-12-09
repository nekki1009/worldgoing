extends SceneTree
## A replay residue of a few ULPs of the game clock counts as complete (2026-12-10): a raid fought at x1 on day 46 left a
## cold original Site's settlement watermark one ULP (4.66e-10 s at 3,980,940 s) below the world clock, the x1 residue
## tolerance (one ACTION_TIME_EPSILON of action time, 6e-11 s) was below that ULP, and the interval guard refused
## REGION_OWNER_SOURCE (then REGION_OWNER_FIRE_SOURCE) every frame. Checks TerrainLab._replay_pending_residue on a bare Lab:
## - one and two ULPs at the stalled clock count as complete at x1, and were not complete without the clock;
## - twenty ULPs, a millionth of a second, and a residue at a small clock above the action tolerance still count;
## - the x16 tolerance is unchanged where it was already larger.
## Output: REGION_REPLAY_RESIDUE_CLOCK_ULP_PASS; quit(1) on a failure.

var checks := 0

func _initialize() -> void:
	_run()

func _check(condition: bool, message: String) -> bool:
	checks += 1
	if condition: return true
	push_error("REGION_REPLAY_RESIDUE_CLOCK_ULP_FAIL: " + message)
	quit(1)
	return false

## The next binary64 above a positive value.
func _next_up(value: float) -> float:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	bytes.encode_s64(0, bytes.decode_s64(0) + 1)
	return bytes.decode_double(0)

func _run() -> void:
	var lab := TerrainLab.new()
	var data := TerrainData.new()
	data.site = {"combat_left": 0.0}
	lab.terrain = data
	lab.simulation_speed = 1.0
	var settled := 3980940.25
	var clock := _next_up(settled)
	var one_ulp := clock - settled
	var two_ulps := _next_up(clock) - settled
	print("REGION_REPLAY_RESIDUE_CLOCK_ULP clock %.9f, one ULP %.15f s, x1 action tolerance %.15f s" % [clock, one_ulp, SiteRuntime.game_seconds(TerrainLab.ACTION_TIME_EPSILON)])
	if not _check(one_ulp > 0.0 and one_ulp < 0.000000001, "one ULP at the stalled clock is 4.66e-10 s"): return
	if not _check(lab._replay_pending_residue(one_ulp) == one_ulp, "without the clock one ULP was a residue to step (the stall)"): return
	if not _check(lab._replay_pending_residue(one_ulp, clock) == 0.0, "one ULP of the clock counts as complete at x1"): return
	if not _check(lab._replay_pending_residue(two_ulps, clock) == 0.0, "two ULPs of the clock count as complete at x1"): return
	var twenty := 20.0 * one_ulp
	if not _check(lab._replay_pending_residue(twenty, clock) == twenty, "twenty ULPs are still time to step"): return
	if not _check(lab._replay_pending_residue(0.000001, clock) == 0.000001, "a millionth of a second is still time to step"): return
	if not _check(lab._replay_pending_residue(0.0000000001, 100.0) == 0.0000000001, "1e-10 s at a 100 s clock is above both tolerances"): return
	lab.simulation_speed = 16.0
	var x16 := SiteRuntime.game_seconds(TerrainLab.ACTION_TIME_EPSILON) * 16.0
	if not _check(lab._replay_pending_residue(x16, 100.0) == 0.0 and lab._replay_pending_residue(x16 * 1.5, 100.0) == x16 * 1.5, "the x16 action tolerance is unchanged"): return
	lab.free()
	print("REGION_REPLAY_RESIDUE_CLOCK_ULP_PASS checks=%d" % checks)
	quit(0)
