extends SceneTree
## A battle on record that an arriving band cannot join keeps its exact owner (2026-12-13). In the captain 2 soak world
## band 102 raided the player's village on day 45 and went home; the record of that siege stayed open. On day 59 band
## 104 raided the same village: RegionSaveSlot._region_arrival_battle_candidate found the old record, could not side
## the newcomer (band 102 was gone, or band 104 was on neither side) and handed it to the cold owner (mode cold_exact)
## although the village was the player's live Site. From then on every region step queued a player encounter for that
## record and rebuilt the village, and a band's party leaving in such a step was refused for good. Checks (pure, on a
## bare slot):
## - the old record's besiegers are gone: the record stays live where the player is, cold elsewhere;
## - the besiegers are there but the newcomer is a third side: the same;
## - a newcomer of the besieging side still joins it (live where the player is).
## Output: REGION_ARRIVAL_UNSIDED_BATTLE_MODE_PASS on success; quit(1) on any failure.
## `--patch=<res script>|<file>` (repeatable) for the red run with the parent scripts.

const SITE := "unsided_battle_test:1:1"
const SIEGE := "siege:unsided_battle_test:1:1:1:131721"

var checks := 0
var _finished := false

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_ARRIVAL_UNSIDED_BATTLE_MODE_FAIL: ", message, " ", str(detail))
	print("REGION_ARRIVAL_UNSIDED_BATTLE_MODE_FAIL: ", message)
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_ARRIVAL_UNSIDED_BATTLE_MODE OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

## A slot whose registry holds the old siege of band 102 (people 298-300) on the village (people 1-3, faction 1).
func _slot() -> RegionSaveSlot:
	var slot := RegionSaveSlot.new()
	var registry: Dictionary = slot.region_registry()
	registry.battles[SIEGE] = {"version": 1, "id": SIEGE, "site_id": SITE, "kind": "siege", "phase": "siege", "mode": "live",
		"attackers": [298, 299, 300], "defenders": [1, 2, 3], "pending": [], "round_inputs": {}, "revision": 1}
	return slot

## The village after the arrival: its own team, the newcomers (local 50, 51) of `faction`, and band 102 if `stayed`.
func _after(faction: int, stayed: bool) -> Dictionary:
	var armies: Array = [{"faction_id": 1, "units": [{"person_id": 1}, {"person_id": 2}, {"person_id": 3}]},
		{"faction_id": faction, "units": [{"person_id": 50}, {"person_id": 51}]}]
	if stayed: armies.append({"faction_id": 102, "units": [{"person_id": 298}, {"person_id": 299}, {"person_id": 300}]})
	return {"id": SITE, "armies": armies, "actors": {}}

func _candidate(faction: int, stayed: bool, player_present: bool) -> Dictionary:
	var slot := _slot()
	var party := {"person_ids": [7, 8]}
	var mapping := {"maps": {"person": {"7": 50, "8": 51}}}
	var result: Variant = slot.call("_region_arrival_battle_candidate", {}, _after(faction, stayed), party, mapping, "band_raid_test", {}, player_present)
	return result if result is Dictionary else {"ok": false, "code": "NOT_A_RESULT"}

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var source := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if patched == null or source.is_empty(): return _fail("the patch was not read", argument)
		patched.source_code = source
		if patched.reload(true) != OK: return _fail("the patch does not compile", argument)
		print("REGION_ARRIVAL_UNSIDED_BATTLE_MODE patched %s with %s" % [pair[0], pair[1]])
	for case: Array in [[104, false, "band 102 gone"], [104, true, "a third side arrives"]]:
		var live := _candidate(int(case[0]), bool(case[1]), true)
		if not _check(live.get("ok", false) == true and str(live.get("battle", {}).get("id", "")) == SIEGE, "the old record is the candidate (%s)" % case[2], live): return
		if not _check(str(live.battle.get("mode", "")) == "live", "where the player is it stays live (%s)" % case[2], live.battle.get("mode")): return
		var cold := _candidate(int(case[0]), bool(case[1]), false)
		if not _check(cold.get("ok", false) == true and str(cold.get("battle", {}).get("mode", "")) == "cold_exact", "elsewhere it goes to the cold owner (%s)" % case[2], cold.get("battle", {}).get("mode")): return
	var joined := _candidate(102, true, true)
	if not _check(joined.get("ok", false) == true and str(joined.get("reinforcement", "")) == SIEGE and str(joined.get("battle", {}).get("mode", "")) == "live",
			"a newcomer of the besieging side joins it, live where the player is", joined): return
	if not _check((joined.battle.attackers as Array).has(50) and (joined.battle.attackers as Array).has(51), "the newcomers stand with the besiegers", joined.battle.attackers): return
	_finished = true
	print("REGION_ARRIVAL_UNSIDED_BATTLE_MODE_PASS: ", checks, " checks")
	quit(0)
