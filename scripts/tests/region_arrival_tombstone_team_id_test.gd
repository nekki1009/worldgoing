extends SceneTree
## An arriving team does not take the number of a departed team's tombstone (2026-12-13). A crowd Site keeps the entry of
## a team that left (departed, its people listed for their return) with its number and native formation, but the travel
## reference of that number is released, so RegionTravel.prepare_arrival saw the number as free. In the captain 2 soak
## world (day 45) bandit band 101's raid team 4 had left the village on day 37; band 102's raid team, also number 4 in its
## own lair, arrived, kept 4, and the crowd arrival refused it: ID_CONFLICT 目的地已有同一原隊伍編號, a step fault that
## stopped the world. Checks (pure static, prepare_arrival on hand-built states):
## - another band's team numbered like the tombstone is given the next free number (army_next_team), in its team_ids,
##   its army and the arrival map (at 723918fd it kept 4);
## - a team that brings back someone the tombstone holds keeps the tombstone's number (the revival _crowd_arrival_teams
##   does), also when another of its people is renumbered;
## - a team numbered like a live crowd team is renumbered, the next free number skipping the tombstone's;
## - a destination without a crowd section maps as before.
## Output: REGION_ARRIVAL_TOMBSTONE_TEAM_ID_PASS on success; quit(1) on any failure.
## `--patch=<res script>|<file>` (repeatable) for the red run with the parent scripts.

var checks := 0
var _finished := false

func _initialize() -> void:
	_run.call_deferred()

func _fail(message: String, detail: Variant = null) -> void:
	if _finished: return
	_finished = true
	printerr("REGION_ARRIVAL_TOMBSTONE_TEAM_ID_FAIL: ", message, " ", str(detail))
	print("REGION_ARRIVAL_TOMBSTONE_TEAM_ID_FAIL: ", message)
	quit(1)

func _check(condition: bool, message: String, detail: Variant = null) -> bool:
	checks += 1
	if condition:
		print("REGION_ARRIVAL_TOMBSTONE_TEAM_ID OK ", checks, ": ", message)
		return true
	_fail(message, detail)
	return false

## The village: live crowd teams 1 to 3 (and their armies), band 101's departed team 4 holding people 181 to 190.
func _village(with_crowd: bool = true) -> Dictionary:
	var state := {"id": "tombstone_test_village", "army_next_team": 5, "next_person_id": 400, "armies": [], "actors": {}}
	var teams: Array = []
	for team_id: int in [1, 2, 3]:
		state.armies.append({"team_id": team_id, "units": [{"person_id": team_id * 10}]})
		teams.append({"team_id": team_id, "slot": team_id - 1, "person_ids": [team_id * 10], "faction": 7})
	var away: Array = []
	for identity: int in range(181, 191): away.append(identity)
	teams.append({"team_id": 4, "slot": 3, "person_ids": away, "faction": 101, "departed": true, "solo": false})
	if with_crowd: state["crowd"] = {"teams": teams}
	return state

## A raid party of one team numbered `team_id` in its lair, with the given people.
func _party(lair: String, team_id: int, people: Array) -> Dictionary:
	var units: Array = []
	for identity: int in people: units.append({"person_id": identity})
	var lair_state := {"id": lair, "armies": [{"team_id": team_id, "units": units}], "actors": {}}
	var prepared := RegionTravel.prepare_identity(lair_state)
	if not prepared.ok: return {}
	var content := {"armies": prepared.state.armies, "travel_identity": prepared.state.travel_identity}
	return {"party_id": "tombstone_test_" + lair, "content": content, "person_ids": people.duplicate(), "team_ids": [team_id],
		"vehicle_ids": [], "leader_person_id": int(people[0])}

func _arrive(destination: Dictionary, party: Dictionary) -> Dictionary:
	if party.is_empty(): return {"ok": false, "code": "NO_PARTY"}
	return RegionTravel.prepare_arrival(destination, party)

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--patch="): continue
		var pair := argument.trim_prefix("--patch=").split("|")
		var patched := load(pair[0]) as GDScript if pair.size() == 2 else null
		var candidate := FileAccess.get_file_as_string(pair[1]) if pair.size() == 2 else ""
		if not _check(patched != null and not candidate.is_empty(), "the patch is read", argument): return
		patched.source_code = candidate
		if not _check(patched.reload(true) == OK, "the patched script compiles", pair[0]): return
		print("REGION_ARRIVAL_TOMBSTONE_TEAM_ID patched %s with %s" % [pair[0], pair[1]])

	# Band 102: its lair team is number 4 too, and none of its people are band 101's.
	var other := _arrive(_village(), _party("lair_102", 4, [201, 202, 203]))
	if not _check(other.get("ok", false), "band 102's party is prepared", other): return
	if not _check(other.party.team_ids == [5], "another band's team numbered like the tombstone gets the next free number 5", other.party.team_ids): return
	if not _check(int(other.party.content.armies[0].team_id) == 5 and str(other.mapping.maps.team.get("4", "")) == "5", "its army and the arrival map say 5", [other.party.content.armies[0].team_id, other.mapping.maps.team]): return
	if not _check(int(other.state.army_next_team) == 6, "the destination's team counter passes 5", other.state.army_next_team): return

	# Band 101 again, bringing back two of the raiders who left: it takes its tombstone's number, as the crowd arrival revives it.
	var back := _arrive(_village(), _party("lair_101", 4, [183, 184, 301]))
	if not _check(back.get("ok", false) and back.party.team_ids == [4], "a team bringing back people the tombstone holds keeps number 4", back.get("party", {}).get("team_ids", back)): return

	# Person 501 already lives in the village and is renumbered; the returner 185 still brings the team back to number 4.
	var village := _village()
	village.armies[0].units.append({"person_id": 501})
	var mapped_party := _party("lair_101b", 4, [501, 185])
	var mapped := _arrive(village, mapped_party)
	if not _check(mapped.get("ok", false) and str(mapped.mapping.maps.person.get("501", "")) != "501" and mapped.party.team_ids == [4], "a returning team keeps number 4 when another of its people is renumbered", mapped.get("mapping", mapped)): return

	# A team numbered like a live crowd team: renumbered past the tombstone's number.
	var live := _arrive(_village(), _party("lair_103", 2, [211, 212]))
	if not _check(live.get("ok", false) and live.party.team_ids == [5], "a team numbered like a live team gets 5, not the tombstone's 4", live.get("party", {}).get("team_ids", live)): return
	var counter_low := _village()
	counter_low.army_next_team = 3
	var low := _arrive(counter_low, _party("lair_104", 2, [221]))
	if not _check(low.get("ok", false) and low.party.team_ids == [5], "from a low counter the next free number skips 3 and the tombstone's 4", low.get("party", {}).get("team_ids", low)): return

	# Without a crowd section nothing is kept beyond the armies: number 4 is free as before.
	var plain := _arrive(_village(false), _party("lair_105", 4, [231]))
	if not _check(plain.get("ok", false) and plain.party.team_ids == [4], "a destination without a crowd maps number 4 as before", plain.get("party", {}).get("team_ids", plain)): return

	print("REGION_ARRIVAL_TOMBSTONE_TEAM_ID_PASS checks=", checks)
	_finished = true
	quit(0)
