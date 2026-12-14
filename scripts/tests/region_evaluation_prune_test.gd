extends SceneTree
## 帳本整理 (2026-12-09): GameplayClock.prune_completed_evaluations drops the completed evaluation events a formal replay can
## no longer start from, and nothing else. Pure data; no Site, no save.
## Prints REGION_EVALUATION_PRUNE_PASS / _FAIL; quit(1) on failure.
const Clock = preload("res://scripts/region_lab/region_gameplay_clock.gd")
const HOUR := 3600.0

var checks := 0
var failed := false

func check(value: bool, message: String, detail: Variant = null) -> void:
	checks += 1
	if value:
		print("REGION_EVALUATION_PRUNE OK ", checks, ": ", message)
		return
	failed = true
	push_error("REGION_EVALUATION_PRUNE_FAIL: %s %s" % [message, str(detail) if detail != null else ""])

## Evaluations of `owner` at the whole hours first..last, completed up to `done`.
func _evaluations(registry: Dictionary, owner: String, first: int, last: int, done: int, world: float) -> void:
	for hour: int in range(first, last + 1):
		var identity := "evaluation:%s:%.6f" % [owner, hour * HOUR]
		var queued := Clock.queue_event(registry, identity, "evaluation", hour * HOUR, owner)
		if not queued.ok: check(false, "the fixture queues " + identity, queued)
		if hour <= done and not Clock.complete_event(registry, identity, world).ok: check(false, "the fixture completes " + identity)

func _hours(registry: Dictionary, owner: String, status: String = "") -> Array:
	var hours: Array = []
	for event: Dictionary in registry.events:
		if str(event.kind) == "evaluation" and str(event.owner) == owner and (status.is_empty() or str(event.status) == status): hours.append(int(roundf(float(event.at) / HOUR)))
	return hours

func _initialize() -> void:
	var world := 100.0 * HOUR
	var before := world - 48.0 * HOUR # hour 52
	var registry := Clock.empty_registry()
	# A: bound all along, reviewed at every hour; its hour 100 still waits.
	_evaluations(registry, "site:A", 1, 100, 99, world)
	registry.evaluation["duties:site:A"] = {"round": 99, "seat_waits": {}, "last_game_time": 99.0 * HOUR}
	# B: released long ago at hour 10.
	_evaluations(registry, "site:B", 1, 10, 10, world)
	registry.evaluation["duties:site:B"] = {"round": 10, "seat_waits": {}, "last_game_time": 10.0 * HOUR}
	# C: no duty stamp at all.
	_evaluations(registry, "site:C", 1, 10, 10, world)
	# D: its stamp stands between two evaluations (hours 6 to 10 were never reviewed at peace).
	_evaluations(registry, "site:D", 1, 10, 10, world)
	registry.evaluation["duties:site:D"] = {"round": 5, "seat_waits": {}, "last_game_time": 5.5 * HOUR}
	# E: a duty row that never reviewed.
	_evaluations(registry, "site:E", 1, 10, 10, world)
	registry.evaluation["duties:site:E"] = {"round": 0, "seat_waits": {}, "last_game_time": -1.0}
	# Other kinds, completed long ago, stay whatever their age.
	check(Clock.queue_event(registry, "npc:1:arrival", "arrival", 2.0 * HOUR, "site:A").ok and Clock.complete_event(registry, "npc:1:arrival", world).ok, "an old completed arrival is in the books")
	check(Clock.queue_event(registry, "work:1", "work", 3.0 * HOUR, "site:B").ok, "an old pending work event is in the books")
	check(Clock.validate_registry(registry, world).ok, "the fixture is a valid registry", Clock.validate_registry(registry, world))
	var rows_before: int = registry.events.size()
	var order_before: Array = registry.events.map(func(event: Dictionary) -> String: return str(event.id))
	var removed := Clock.prune_completed_evaluations(registry, before)
	# A: hours 1..51 go (before hour 52 and before its start, hour 99).
	check(_hours(registry, "site:A", "complete") == range(52, 100) and _hours(registry, "site:A", "pending") == [100], "a bound Site keeps the last two days and what waits", _hours(registry, "site:A"))
	# B: only its start (hour 10) stays.
	check(_hours(registry, "site:B") == [10], "a Site released long ago keeps the one evaluation its duty stamp stands on", _hours(registry, "site:B"))
	check(_hours(registry, "site:C") == range(1, 11), "an owner without a duty stamp keeps all", _hours(registry, "site:C"))
	# D: the newest evaluation at or before the stamp is hour 5; hours 6..10 are still to be reviewed by a replay.
	check(_hours(registry, "site:D") == range(5, 11), "a stamp between two evaluations keeps the one before it and all after", _hours(registry, "site:D"))
	check(_hours(registry, "site:E") == range(1, 11), "a duty row that never reviewed keeps all", _hours(registry, "site:E"))
	check(removed == 51 + 9 + 4 and registry.events.size() == rows_before - removed, "the count of rows gone is returned", [removed, rows_before, registry.events.size()])
	var kept_ids: Array = registry.events.map(func(event: Dictionary) -> String: return str(event.id))
	check(kept_ids.has("npc:1:arrival") and kept_ids.has("work:1"), "other kinds stay, completed or not")
	check(kept_ids == order_before.filter(func(id: String) -> bool: return kept_ids.has(id)), "the rows left keep their order")
	check(Clock.validate_registry(registry, world).ok, "the books are still a valid registry", Clock.validate_registry(registry, world))
	# The formal replay starts at an owner's earliest evaluation: it must not stand after the duty stamp where one stood
	# at or before it.
	for owner: String in ["site:A", "site:B", "site:D"]:
		var earliest: int = _hours(registry, owner).min()
		check(earliest * HOUR <= float(registry.evaluation["duties:" + owner].last_game_time), "%s: a replay still starts at or before the duty stamp" % owner, earliest)
	check(Clock.prune_completed_evaluations(registry, before) == 0, "a second pass takes nothing")
	check(Clock.pending_at(registry, world).size() == 2, "what waits is still handed out", Clock.pending_at(registry, world).size())
	# A later evaluation queued under the same id as a dropped one would be a new event; ids carry their time, and a new
	# event before the world's time is refused by the slot (queue_region_event), so only the same hour could collide.
	check(Clock.queue_event(registry, "evaluation:site:A:%.6f" % (101.0 * HOUR), "evaluation", 101.0 * HOUR, "site:A").ok, "the next hour is queued as before")
	if failed:
		print("REGION_EVALUATION_PRUNE_FAIL after %d checks" % checks)
		quit(1)
		return
	print("REGION_EVALUATION_PRUNE_PASS: %d checks" % checks)
	quit(0)
