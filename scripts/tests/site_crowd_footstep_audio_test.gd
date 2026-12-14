extends SceneTree
## The controlled person's footsteps under the crowd (the default since 11/02). The native crowd walks the player from a
## held wish and projects each completed step to the Site audio view (CrowdSite._audio_native_prepare/_snapshot); no
## other test played a crowd footstep (site_audio_actual_site_flow uses a direct-boot Actor; the Party flow test that
## counted the GD owner's audio_step_sink was retired 12/04).
## A world opens with a founded faction (the player captains his cadres in one crowd team). Checks:
## - standing still, the player makes no footstep;
## - walking a few cells with a held arrow key plays the player's own footsteps, each one once (distinct event keys),
##   a bounded number per cell, at the player's ground, with a positive step duration;
## - after the key is released and the body has stopped, no new footstep of the player plays;
## - muted, walking plays no footstep; unmuting restores them;
## - no step fault is latched.
## Output: SITE_CROWD_FOOTSTEP_AUDIO_PASS on success; quit(1) on any failure or the deadline.

const SITE := "res://scenes/terrain_lab/TerrainLab.tscn"
const RegionEntry = preload("res://scripts/region_lab/region_entry.gd")
const START := Vector2i(1170, 13252)
const WALK_CELLS := 3
const STEPS_PER_CELL_LIMIT := 6.0

var checks := 0
var _finished := false
var lab: TerrainLab
var view: SiteAudioView
var player := 0
var settings_existed := false
var settings_bytes := PackedByteArray()
var _keys := {} # every event key of the player's footsteps seen in a short slot

func _initialize() -> void:
	create_timer(600.0).timeout.connect(func() -> void: _fail("600-second deadline"))
	_run.call_deferred()

func _restore_settings() -> void:
	if settings_existed:
		var previous := FileAccess.open(SiteAudioView.SETTINGS_PATH, FileAccess.WRITE)
		if previous != null: previous.store_buffer(settings_bytes)
	elif FileAccess.file_exists(SiteAudioView.SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SiteAudioView.SETTINGS_PATH))

func _fail(message: String, detail: Variant = null) -> bool:
	if _finished: return false
	_finished = true
	_restore_settings()
	printerr("SITE_CROWD_FOOTSTEP_AUDIO_FAIL: ", message, " ", str(detail))
	quit(1)
	return false

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("SITE_CROWD_FOOTSTEP_AUDIO OK ", checks, ": ", message, " ", str(detail) if detail != null else "")
		return true
	return _fail(message, detail)

func _cell() -> Vector2i:
	return Vector2i(lab._original_person_target(player).get("cell", Vector2i(-1, -1)))

func _ground() -> Vector2:
	return Vector2(lab._original_person_target(player).get("position", Vector2.INF))

## New footstep rows of the player now in a short slot: [{key, position, duration}].
func _new_steps() -> Array:
	var fresh: Array = []
	for row: Dictionary in view._short_rows:
		if row.is_empty() or not bool(row.get("step", false)) or int(row.get("person_id", 0)) != player: continue
		var key := str(row.key)
		if _keys.has(key): continue
		_keys[key] = true
		fresh.append({"key": key, "position": row.position, "duration": float(row.duration)})
	return fresh

## Runs `frames` frames and returns the player's new footsteps over them.
func _frames(frames: int) -> Array:
	var fresh: Array = []
	for _frame: int in range(frames):
		await process_frame
		if _finished: return []
		fresh.append_array(_new_steps())
	return fresh

func _hold(direction: Vector2i) -> void:
	lab._held_directions.clear()
	if direction != Vector2i.ZERO: lab._held_directions[1] = direction
	lab._run_held = false
	if direction == Vector2i.ZERO: lab.crowd_site.set_input(Vector2.ZERO, false)

## Walks until the player is WALK_CELLS cells (Manhattan) from where he started, trying each direction for up to 240
## frames. Returns {cells, steps, frames, direction} or {} when no direction moves him.
func _walk() -> Dictionary:
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var source := _cell()
		_hold(direction)
		var steps: Array = []
		var frames := 0
		while frames < 240:
			steps.append_array(await _frames(1))
			if _finished: return {}
			frames += 1
			var here := _cell()
			if absi(here.x - source.x) + absi(here.y - source.y) >= WALK_CELLS:
				_hold(Vector2i.ZERO)
				return {"cells": absi(here.x - source.x) + absi(here.y - source.y), "steps": steps, "frames": frames, "direction": direction}
		_hold(Vector2i.ZERO)
		await _frames(30) # the body stops before the next direction is tried
	return {}

func _run() -> void:
	settings_existed = FileAccess.file_exists(SiteAudioView.SETTINGS_PATH)
	if settings_existed: settings_bytes = FileAccess.get_file_as_bytes(SiteAudioView.SETTINGS_PATH)
	if not _check(RegionEntry.request_new_world(START, {}, "群眾腳步聲世界", "", RegionData.DEFAULT_MANIFEST, {"mode": "found", "name": "甲國"}), "a world is requested", RegionEntry.menu_message): return
	change_scene_to_file(SITE)
	for _frame: int in range(900):
		await process_frame
		if _finished: return
		var scene := current_scene as TerrainLab
		if scene != null and scene.site_controller != null and scene.site_controller.region_slot != null and scene.site_controller._boot_request.is_empty() and scene.crowd_site != null and scene.crowd_site.active:
			lab = scene
			break
	if not _check(lab != null, "the new world opens on a crowd Site", RegionEntry.menu_message): return
	for _frame: int in range(5): await process_frame
	player = int(lab.controlled_person_id())
	if not _check(player > 0 and lab.crowd_site._index_by_id.has(player) and lab.crowd_site.player_index == int(lab.crowd_site._index_by_id[player]),
		"the player is the crowd's host body", player): return
	view = lab.audio_view
	if not _check(view != null and bool(view.stats_snapshot().active), "the Site audio view is active"): return
	view.set_volume(0.8, false)
	view.set_muted(false, false)

	var still: Array = await _frames(60)
	if _finished: return
	if not _check(still.is_empty(), "standing still, the player makes no footstep", still.size()): return

	var native: Object = lab.crowd_site.crowd
	if not _check(native.has_method("configure_audio_projection") and native.has_method("audio_metadata") and native.has_method("audio_geometry")
		and native.has_method("audio_step_invalidations"), "the native crowd offers the audio projection"): return
	var counts_before := view.stats_snapshot()
	var walked: Dictionary = await _walk()
	if _finished: return
	var counts_after := view.stats_snapshot()
	print("SITE_CROWD_FOOTSTEP_AUDIO view offered %d played %d dropped %d listener %s diag %s rows %s" % [int(counts_after.offered) - int(counts_before.offered),
		int(counts_after.played) - int(counts_before.played), int(counts_after.dropped) - int(counts_before.dropped), str(counts_after.listener_valid),
		str(counts_after.diagnostics).left(300), str(view._short_rows.filter(func(r: Dictionary) -> bool: return not r.is_empty()).map(func(r: Dictionary) -> String: return "%s/%d/%s" % [str(r.kind), int(r.person_id), str(r.key)])).left(400)])
	if not _check(not walked.is_empty(), "a held arrow key walks the player several cells", walked.get("direction")): return
	var steps: Array = walked.steps
	print("SITE_CROWD_FOOTSTEP_AUDIO walked %d cells in %d frames with %d footsteps (direction %s)" % [int(walked.cells), int(walked.frames), steps.size(), str(walked.direction)])
	if not _check(steps.size() >= 1 and float(steps.size()) <= float(walked.cells) * STEPS_PER_CELL_LIMIT,
		"walking plays the player's own footsteps, a bounded number per cell", [steps.size(), walked.cells]): return
	for step: Dictionary in steps:
		if not _check(float(step.duration) > 0.0 and Vector2(step.position).distance_to(_ground()) <= 64.0 * float(WALK_CELLS + 2),
			"each footstep has a positive duration and sounds near the player", step): return

	var settle: Array = await _frames(45)
	if _finished: return
	var stopped_at := _cell()
	var quiet: Array = await _frames(60)
	if _finished: return
	if not _check(_cell() == stopped_at and quiet.is_empty(), "after release the body stops and makes no new footstep", [settle.size(), quiet.size()]): return

	view.set_muted(true, false)
	var muted_walk: Dictionary = await _walk()
	if _finished: return
	if not _check(not muted_walk.is_empty() and (muted_walk.steps as Array).is_empty(), "muted, walking plays no footstep", muted_walk.get("steps", []).size() if not muted_walk.is_empty() else -1): return
	await _frames(45)
	view.set_muted(false, false)
	var again: Dictionary = await _walk()
	if _finished: return
	if not _check(not again.is_empty() and (again.steps as Array).size() >= 1, "unmuted, footsteps play again", again.get("steps", []).size() if not again.is_empty() else -1): return

	if not _check(lab.site_controller._original_step_fault.is_empty(), "no step fault", lab.site_controller._original_step_fault): return
	_finished = true
	_restore_settings()
	print("SITE_CROWD_FOOTSTEP_AUDIO_PASS: ", checks, " checks; the crowd host body's footsteps play once each while walking and never while standing or muted")
	quit(0)
