extends SceneTree
## Pre-check before a visual test batch (12/06): frame rate of an empty vsync window. With the monitor off, Windows
## presents this machine's windows at ~6 fps instead of 60, and every frame-bound visual test runs ~3x slower or hits
## its deadline (site_garrison_captivity_crowd 60 s -> 185 s). Run visual, e.g. through run_manifest.ps1:
##   {"script":"res://scripts/tools/display_fps_probe.gd","args":[],"mode":"visual","timeout":120}
## Prints DISPLAY_FPS_PROBE_OK when the empty window reaches 30 fps; otherwise DISPLAY_FPS_PROBE_THROTTLED and exits 1,
## so the batch should wait for the display. --novsync measures without vsync (a game-cost baseline).

const MIN_FPS := 30.0

func _initialize() -> void:
	var start := Time.get_ticks_msec()
	var no_vsync := OS.get_cmdline_user_args().has("--novsync")
	if no_vsync: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var screens: Array = []
	for s: int in range(DisplayServer.get_screen_count()):
		screens.append({"screen": s, "rate": DisplayServer.screen_get_refresh_rate(s), "size": str(DisplayServer.screen_get_size(s))})
	for _i: int in range(10): await process_frame
	var t0 := Time.get_ticks_msec()
	for _i: int in range(120): await process_frame
	var elapsed := maxf(1.0, float(Time.get_ticks_msec() - t0))
	var fps := 120000.0 / elapsed
	var evidence := {"fps": snappedf(fps, 0.01), "ms_for_120_frames": int(elapsed), "vsync": DisplayServer.window_get_vsync_mode(),
		"screens": screens, "window_screen": DisplayServer.window_get_current_screen(), "startup_ms": t0 - start}
	if fps >= MIN_FPS or no_vsync:
		print("DISPLAY_FPS_PROBE_OK ", JSON.stringify(evidence))
		quit(0)
	else:
		push_error("DISPLAY_FPS_PROBE_THROTTLED " + JSON.stringify(evidence))
		quit(1)
