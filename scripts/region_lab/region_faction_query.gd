class_name RegionFactionQuery
extends RefCounted
## Pure candidates only. RegionSaveSlot owns publication; nations stay in Site/party.
const VERSION := 1
const MAX_ID := 100000000
const MAX_REVISION := 9007199254740991
## Reserved neutral side (一人隊 / unaffiliated teams). 255 is inside every faction-id validator range
## (crowd admission is 0..255; registry, army and store are 0..MAX_ID), no fixture or scenario uses it,
## and allocate() skips it so a newly allocated faction can never collide.
const NEUTRAL_FACTION_ID := 255
const NEUTRAL_NAME := "中立"
const ENTRY_FIELDS := ["faction_id", "name", "color", "kind", "leader_ref", "nation_ref", "status", "merged_into", "founded_at", "ended_at"]
## `kind` is a founding label (FACTION_DIPLOMACY_SPECIFICATION §3.1) except `bandit`, which carries its own rule set
## (reports/bandit-faction-spec.md, BQ1 A): no nation, no diplomacy, no settlement capture, no peerage, hostile to all.
const KINDS := ["player", "npc", "rebel", "bandit"]
## The `bandit` sub-table (only on kind bandit). Missing keys read as BANDIT_DEFAULTS (bandit spec §3.3).
## B4b adds two optional keys: `hoard` {item: n} (goods kept at the lair) and `protection` {site_id: {asked, until}} (the
## day a settlement was last asked for protection money and the day its protection lasts to, -1 when it refused).
const BANDIT_FIELDS := ["origin", "lair", "raid_ai", "heat", "converted_from", "hoard", "protection", "passes", "attacked_day", "pursued", "raided", "fallen", "hunger", "fed_day", "raid"]
const BANDIT_ORIGINS := ["scenario", "rout", "desertion", "escaped_captive", "refugee", "fallen_rebel"]
const BANDIT_DEFAULTS := {"origin": "scenario", "lair": null, "raid_ai": true, "heat": 0, "converted_from": null}
const BANDIT_HEAT_MAX := 100
## Bandit spec §10 display: grey-brown, marked 匪.
const BANDIT_COLOR := "7a6650ff"
const BANDIT_MARK := "匪"

static func fail(code: String, message: String = "") -> Dictionary:
	return {"ok": false, "code": code, "message": message}

static func whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) >= low and float(value) <= high

static func keys(value: Dictionary, fields: Array) -> bool:
	if value.size() != fields.size(): return false
	for field: String in fields:
		if not value.has(field): return false
	return true

static func ref_valid(value: Variant, kind: String) -> bool:
	return value is Dictionary and keys(value, ["type", "namespace", "lineage"]) and value.type == kind and value.namespace is String and not str(value.namespace).is_empty() and whole(value.lineage, 1, MAX_REVISION)

static func ref_key(value: Dictionary) -> String:
	return JSON.stringify([value.type, value.namespace, int(value.lineage)])

static func _time(value: Variant, now: float) -> bool:
	return value == null or (value is int or value is float) and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= now

static func validate(value: Variant, now: float) -> Dictionary:
	# `peerage` (nobility ranks, RegionPeerage) is optional: a registry without it simply has no titled people.
	var registry_fields: Array = ["version", "revision", "next_faction_id", "migration_complete", "entries", "coverage"]
	if value is Dictionary and value.has("peerage"): registry_fields.append("peerage")
	if value is Dictionary and value.has("diplomacy"): registry_fields.append("diplomacy")
	if value is Dictionary and value.has("battles"): registry_fields.append("battles")
	if value is Dictionary and value.has("finance"): registry_fields.append("finance") # 軍餉與稅收 P3 (RegionFinance)
	if value is Dictionary and value.has("climate"): registry_fields.append("climate") # 時間與氣候 TC9: the world's climate switch
	if not value is Dictionary or not keys(value, registry_fields): return fail("CORRUPT_SAVE", "faction registry fields")
	if not whole(value.version, VERSION, VERSION): return fail("SAVE_VERSION", "unknown faction registry version")
	if not whole(value.revision, 0, MAX_REVISION) or not whole(value.next_faction_id, 0, MAX_ID + 1) or not value.migration_complete is bool or value.migration_complete != true or not value.entries is Dictionary or not value.coverage is Dictionary: return fail("CORRUPT_SAVE", "incomplete faction migration")
	var bound := {}
	for key: Variant in value.entries:
		var entry: Variant = value.entries[key]
		if not key is String or not key.is_valid_int() or str(int(key)) != key or not entry is Dictionary: return fail("CORRUPT_SAVE", "faction key")
		var fields: Array = ENTRY_FIELDS.duplicate()
		if entry.get("nation_ref") == null: fields.append("duty_ai")
		if entry.get("kind") == "bandit": fields.append("bandit")
		if not keys(entry, fields) or not whole(entry.faction_id, 0, MAX_ID) or int(entry.faction_id) != int(key) or int(entry.faction_id) >= int(value.next_faction_id): return fail("CORRUPT_SAVE", "faction high water")
		if not entry.name is String or entry.name != entry.name.strip_edges() or entry.name.length() > 32 or not entry.color is String or entry.color.length() != 8 or not entry.color.is_valid_hex_number(false) or entry.color.right(2).to_lower() != "ff" or entry.kind not in KINDS: return fail("CORRUPT_SAVE", "faction presentation")
		if entry.status not in ["active", "merged", "extinct"] or not _time(entry.founded_at, now) or not _time(entry.ended_at, now): return fail("CORRUPT_SAVE", "faction status/time")
		if entry.status == "active" and (entry.ended_at != null or entry.merged_into != null): return fail("CORRUPT_SAVE", "active faction endpoint")
		if entry.status != "active" and entry.ended_at == null: return fail("CORRUPT_SAVE", "missing historical endpoint")
		if entry.founded_at != null and entry.ended_at != null and float(entry.ended_at) < float(entry.founded_at): return fail("CORRUPT_SAVE", "reversed faction time")
		if entry.status == "merged":
			if not whole(entry.merged_into, 0, MAX_ID) or int(entry.merged_into) == int(entry.faction_id) or value.entries.get(str(int(entry.merged_into)), {}).get("status") not in ["active", "extinct"]: return fail("CORRUPT_SAVE", "merged endpoint")
		elif entry.merged_into != null: return fail("CORRUPT_SAVE", "unexpected merged endpoint")
		if entry.leader_ref != null and not ref_valid(entry.leader_ref, "person"): return fail("CORRUPT_SAVE", "leader typed ref")
		if entry.nation_ref != null:
			if entry.status != "active" or entry.leader_ref != null or not ref_valid(entry.nation_ref, "nation") or bound.has(ref_key(entry.nation_ref)): return fail("CORRUPT_SAVE", "duplicate nation binding")
			bound[ref_key(entry.nation_ref)] = true
		elif not entry.duty_ai is bool: return fail("CORRUPT_SAVE", "unbound duty switch")
		if entry.kind == "bandit":
			var outlaw: Dictionary = _bandit_valid(entry, now)
			if not outlaw.ok: return outlaw
	var coverage: Dictionary = value.coverage
	if not keys(coverage, ["complete", "sources", "counts"]) or coverage.complete != false or not coverage.complete is bool or not coverage.sources is Array or coverage.counts != null: return fail("CORRUPT_SAVE", "unknown coverage must not be zero")
	for source: Variant in coverage.sources:
		if not source is Dictionary or not keys(source, ["owner", "source_generation", "runtime_revision", "checksum", "as_of_game_seconds", "complete"]) or not source.owner is String or source.owner.is_empty() or source.source_generation != null and not whole(source.source_generation, 0, 2147483647) or source.runtime_revision != null and not whole(source.runtime_revision, 0, MAX_REVISION) or not source.checksum is String or source.checksum.length() != 64 or not source.checksum.is_valid_hex_number(false) or not _time(source.as_of_game_seconds, now) or source.as_of_game_seconds == null or source.complete != true: return fail("CORRUPT_SAVE", "faction source receipt")
	if value.has("peerage"):
		var titled: Dictionary = RegionPeerage.validate(value.peerage, value, now)
		if not titled.ok: return titled
	if value.has("finance"):
		var finance: Dictionary = (load("res://scripts/region_lab/region_finance.gd") as Script).call("validate", value.finance)
		if not finance.ok: return finance
	if value.has("climate") and not bool((load("res://scripts/region_lab/region_weather.gd") as Script).call("valid", value.climate)): return fail("CORRUPT_SAVE", "climate switch")
	if value.has("diplomacy"):
		var relations: Dictionary = RegionDiplomacy.validate(value.diplomacy, value, now)
		if not relations.ok: return relations
	if value.has("battles"):
		var fought: Dictionary = RegionBattleLog.validate(value.battles, now)
		if not fought.ok: return fought
	return {"ok": true}

## Bandit entry rules (bandit spec §3.1): no nation, duty AI off, an active band has a chief; sub-table keys may be missing
## (they read as BANDIT_DEFAULTS) but never unknown.
static func _bandit_valid(entry: Dictionary, now: float) -> Dictionary:
	if entry.nation_ref != null: return fail("CORRUPT_SAVE", "bandit nation")
	if entry.duty_ai != false: return fail("CORRUPT_SAVE", "bandit duty switch")
	if entry.status == "active" and not ref_valid(entry.leader_ref, "person"): return fail("CORRUPT_SAVE", "bandit chief")
	var table: Variant = entry.bandit
	if not table is Dictionary: return fail("CORRUPT_SAVE", "bandit table")
	for key: Variant in table:
		if not key is String or str(key) not in BANDIT_FIELDS: return fail("CORRUPT_SAVE", "bandit table field")
	if table.has("origin") and table.origin not in BANDIT_ORIGINS: return fail("CORRUPT_SAVE", "bandit origin")
	if table.has("raid_ai") and not table.raid_ai is bool: return fail("CORRUPT_SAVE", "bandit raid switch")
	if table.has("heat") and not whole(table.heat, 0, BANDIT_HEAT_MAX): return fail("CORRUPT_SAVE", "bandit heat")
	# Nekki 2026-11-22 B: the game day of the latest official attack on the band (optional).
	if table.has("attacked_day") and not whole(table.attacked_day, 0, 2147483646): return fail("CORRUPT_SAVE", "bandit attacked day")
	# 官方剿匪 (Nekki 2026-11-22 B): {official faction id: {day, home}}: its latest expedition against the band and the
	# Site it left from.
	if table.has("pursued"):
		if not table.pursued is Dictionary or table.pursued.size() > 64: return fail("CORRUPT_SAVE", "bandit pursued")
		for faction: Variant in table.pursued:
			var row: Variant = table.pursued[faction]
			if not faction is String or not str(faction).is_valid_int() or not row is Dictionary or not keys(row, ["day", "home"]) or not whole(row.day, 0, 2147483646) \
					or not row.home is String or str(row.home).is_empty(): return fail("CORRUPT_SAVE", "bandit pursued")
	# The band's people lost in formula raids who still stand in its lair's saved file (region_bandit_formula.gd).
	if table.has("fallen") and not whole(table.fallen, 1, 100000): return fail("CORRUPT_SAVE", "bandit fallen")
	# 山賊吃飯 (Nekki 2026-12-01, 3A): the band's hunger in hours and the game day its food is settled through (SiteBanditFood).
	if table.has("hunger") and not whole(table.hunger, 1, 100000): return fail("CORRUPT_SAVE", "bandit hunger")
	if table.has("fed_day") and not whole(table.fed_day, 0, 2147483646): return fail("CORRUPT_SAVE", "bandit fed day")
	# 進行中的劫掠 (2026-12-08): {site_id, day, done}: the band's latest live raid on a settlement, kept so that a load does
	# not forget a raid under way (RegionBandit.raid_started, note_raided, open_raids).
	if table.has("raid") and not (table.raid is Dictionary and keys(table.raid, ["site_id", "day", "done"]) and table.raid.site_id is String and not str(table.raid.site_id).is_empty()
			and whole(table.raid.day, 0, 2147483646) and table.raid.done is bool): return fail("CORRUPT_SAVE", "bandit raid")
	# 公式遠征 (Nekki 2026-11-25 B): {site id: {day of its latest raid there, taken {item: n} that is still in the Site's
	# saved file, source (that file)}} (region_bandit_formula.gd). A really fought raid keeps only the day.
	if table.has("raided"):
		if not table.raided is Dictionary or table.raided.size() > 64: return fail("CORRUPT_SAVE", "bandit raided")
		for site_id: Variant in table.raided:
			var row: Variant = table.raided[site_id]
			if not site_id is String or str(site_id).is_empty() or not row is Dictionary or not keys(row, ["day", "taken", "source"]) or not whole(row.day, 0, 2147483646) \
					or not row.source is String or not row.taken is Dictionary or row.taken.size() > 64: return fail("CORRUPT_SAVE", "bandit raided")
			for item: Variant in row.taken:
				if not item is String or str(item).is_empty() or not whole(row.taken[item], 1, 100000000): return fail("CORRUPT_SAVE", "bandit raided")
	var lair: Variant = table.get("lair")
	if lair != null and not (lair is Dictionary and keys(lair, ["site_id", "cell"]) and lair.site_id is String and not str(lair.site_id).is_empty() and lair.cell is Array and lair.cell.size() == 2 and whole(lair.cell[0], 0, 2147483647) and whole(lair.cell[1], 0, 2147483647)): return fail("CORRUPT_SAVE", "bandit lair")
	if table.has("hoard"):
		if not table.hoard is Dictionary or table.hoard.size() > 64: return fail("CORRUPT_SAVE", "bandit hoard")
		for item: Variant in table.hoard:
			if not item is String or str(item).is_empty() or not whole(table.hoard[item], 1, 100000000): return fail("CORRUPT_SAVE", "bandit hoard")
	if table.has("protection"):
		if not table.protection is Dictionary or table.protection.size() > 64: return fail("CORRUPT_SAVE", "bandit protection")
		for site_id: Variant in table.protection:
			var row: Variant = table.protection[site_id]
			if not site_id is String or str(site_id).is_empty() or not row is Dictionary or not keys(row, ["asked", "until"]) or not whole(row.asked, 0, 2147483646) or not whole(row.until, -1, 2147483646): return fail("CORRUPT_SAVE", "bandit protection")
	# B4c: `passes` {party token: day the paid passage lasts to}.
	if table.has("passes"):
		if not table.passes is Dictionary or table.passes.size() > 64: return fail("CORRUPT_SAVE", "bandit passes")
		for token: Variant in table.passes:
			if not token is String or str(token).is_empty() or not whole(table.passes[token], 0, 2147483646): return fail("CORRUPT_SAVE", "bandit passes")
	var converted: Variant = table.get("converted_from")
	if converted != null and not (converted is Dictionary and keys(converted, ["kind", "at"]) and converted.kind == "rebel" and converted.at != null and _time(converted.at, now)): return fail("CORRUPT_SAVE", "bandit conversion")
	return {"ok": true}

## The one entry point for the bandit rule set (bandit spec §2.1). A merged or extinct band stays a bandit id; the neutral
## side and unknown ids are not bandits.
static func is_bandit(registry: Dictionary, faction_id: int) -> bool:
	if faction_id == NEUTRAL_FACTION_ID or faction_id < 0: return false
	var entries: Variant = registry.get("entries")
	return entries is Dictionary and entries.get(str(faction_id), {}).get("kind") == "bandit"

## The bandit sub-table with defaults filled in, or {} for a non-bandit.
static func bandit_of(registry: Dictionary, faction_id: int) -> Dictionary:
	if not is_bandit(registry, faction_id): return {}
	return canonical_bandit(registry.entries[str(faction_id)].get("bandit", {}))

static func canonical_bandit(value: Dictionary) -> Dictionary:
	var table: Dictionary = BANDIT_DEFAULTS.duplicate(true)
	table.merge(value.duplicate(true), true)
	if table.heat is int or table.heat is float: table.heat = int(table.heat)
	if table.get("attacked_day") is float: table["attacked_day"] = int(table["attacked_day"])
	if table.get("pursued") is Dictionary:
		for faction: Variant in table.pursued:
			var row: Variant = table.pursued[faction]
			if row is Dictionary and (row.get("day") is float or row.get("day") is int): row["day"] = int(row["day"])
	if table.lair is Dictionary and table.lair.get("cell") is Array:
		var cell: Array = []
		for axis: Variant in table.lair.cell: cell.append(int(axis) if (axis is int or axis is float) else axis)
		table.lair.cell = cell
	if table.converted_from is Dictionary and (table.converted_from.get("at") is int or table.converted_from.get("at") is float): table.converted_from.at = float(table.converted_from.at)
	if table.get("hoard") is Dictionary:
		for item: Variant in table.hoard: table.hoard[item] = int(table.hoard[item])
	if table.get("passes") is Dictionary:
		for token: Variant in table.passes: table.passes[token] = int(table.passes[token])
	if table.get("fallen") is float: table["fallen"] = int(table["fallen"])
	if table.get("raid") is Dictionary and (table.raid.get("day") is float or table.raid.get("day") is int): table.raid["day"] = int(table.raid["day"])
	for field: String in ["hunger", "fed_day"]:
		if table.get(field) is float and float(table[field]) == floorf(float(table[field])): table[field] = int(table[field])
	if table.get("raided") is Dictionary:
		for row: Variant in table.raided.values():
			if not row is Dictionary: continue
			if row.get("day") is float or row.get("day") is int: row["day"] = int(row["day"])
			if row.get("taken") is Dictionary:
				for item: Variant in row.taken:
					if row.taken[item] is float: row.taken[item] = int(row.taken[item])
	if table.get("protection") is Dictionary:
		for row: Variant in table.protection.values():
			if row is Dictionary:
				row["asked"] = int(row.get("asked", 0))
				row["until"] = int(row.get("until", -1))
	return table

## Same side for hostility, recruiting, garrison, consent and diplomacy. Neutral is never allied with
## neutral: two different neutral teams stay apart. Callers keep same-team identity checks themselves.
static func same_side(a: int, b: int) -> bool:
	return a == b and a != NEUTRAL_FACTION_ID

static func neutral_entry() -> Dictionary:
	return {"faction_id": NEUTRAL_FACTION_ID, "name": NEUTRAL_NAME, "color": "8a897fff", "kind": "npc", "leader_ref": null, "nation_ref": null, "status": "active", "merged_into": null, "founded_at": null, "ended_at": null, "duty_ai": false}

static func resolve(registry: Dictionary, faction_id: int) -> Dictionary:
	if registry.get("version") != VERSION or registry.get("migration_complete") != true: return fail("UNKNOWN", "no complete registry")
	var entry: Dictionary = registry.get("entries", {}).get(str(faction_id), {})
	if entry.is_empty() and faction_id == NEUTRAL_FACTION_ID: entry = neutral_entry()
	if entry.get("status") == "merged":
		var target: Variant = entry.get("merged_into")
		if not whole(target, 0, MAX_ID) or int(target) == faction_id: return fail("CORRUPT_SAVE", "merged endpoint")
		entry = registry.entries.get(str(int(target)), {})
	if entry.get("status") not in ["active", "extinct"]: return fail("NO_FACTION")
	return {"ok": true, "requested_faction_id": faction_id, "faction_id": int(entry.faction_id), "entry": entry.duplicate(true), "revision": int(registry.revision)}

static func active(registry: Dictionary, faction_id: int) -> Dictionary:
	var resolved: Dictionary = resolve(registry, faction_id)
	if not resolved.ok: return resolved
	return resolved if resolved.entry.status == "active" else fail("NO_FACTION")

static func display(registry: Dictionary, faction_id: int) -> Dictionary:
	var entry: Dictionary = registry.get("entries", {}).get(str(faction_id), {})
	if entry.is_empty() and faction_id == NEUTRAL_FACTION_ID: entry = neutral_entry()
	var shown: String = str(entry.get("name", "")) if not str(entry.get("name", "")).is_empty() else "勢力 %d" % faction_id
	var outlaw: bool = entry.get("kind") == "bandit"
	if outlaw: shown = "%s（%s）" % [shown, BANDIT_MARK]
	return {"id": faction_id, "name": shown, "color": entry.get("color"), "status": entry.get("status", "unknown"), "counts": null, "coverage_complete": bool(registry.get("coverage", {}).get("complete", false)), "bandit": outlaw}

static func legacy_entry(faction_id: int) -> Dictionary:
	var palette: String = SiteEquipmentOrders.npc_palette_id(faction_id)
	var colors: Dictionary = SiteRuntime.EquipmentDye.PRESETS.get(palette, {}).get("colors", {})
	var color: String = str(colors.get("armor", "8a897fff"))
	return {"faction_id": faction_id, "name": "", "color": color, "kind": "npc", "leader_ref": null, "nation_ref": null, "status": "active", "merged_into": null, "founded_at": null, "ended_at": null, "duty_ai": false}

## Read only named faction fields; never treat every integer as an ID or rewrite history.
static func collect_ids(value: Variant, ids: Dictionary) -> Dictionary:
	if value is Dictionary:
		for key: Variant in value:
			# Non-text keys still contain real nested owners; only field matching is guarded.
			if key is String or key is StringName:
				var field_name: String = str(key)
				if field_name in ["faction_id", "faction", "owner_faction", "captor_faction", "contest_faction"]:
					if not whole(value[key], -1, MAX_ID): return fail("CORRUPT_SAVE", "faction input outside domain")
					if int(value[key]) >= 0: ids[str(int(value[key]))] = true
				elif field_name == "last_fall" and value[key] is Dictionary and not value[key].is_empty():
					for field: String in ["from", "to"]:
						if not whole(value[key].get(field), 0, MAX_ID): return fail("CORRUPT_SAVE", "historical faction")
						ids[str(int(value[key][field]))] = true
			var result: Dictionary = collect_ids(value[key], ids)
			if not result.get("ok", false):
				return result if result.has("ok") else fail("CORRUPT_SAVE", "faction recursion missing result status")
	elif value is Array:
		for row: Variant in value:
			var result: Dictionary = collect_ids(row, ids)
			if not result.get("ok", false):
				return result if result.has("ok") else fail("CORRUPT_SAVE", "faction recursion missing result status")
	return {"ok": true}

static func nation_schema(nation: Dictionary, nation_id: String) -> bool:
	if not nation.has("faction_version") and not nation.has("faction_id"): return true # Unmapped legacy/trial only.
	return not nation_id.begins_with("trial_team_") and whole(nation.get("faction_version"), 1, 1) and whole(nation.get("faction_id"), 0, MAX_ID)

static func reciprocal(registry: Dictionary, states: Array[Dictionary]) -> Dictionary:
	var actual := {}
	for state: Dictionary in states:
		for nation_id: String in state.get("equipment_nations", {}):
			var nation: Dictionary = state.equipment_nations[nation_id]
			if not nation_schema(nation, nation_id): return fail("CORRUPT_SAVE", "nation faction schema")
			if not nation.has("faction_id"): continue
			var ref: Variant = state.get("travel_identity", {}).get("refs", {}).get("nation", {}).get(nation_id)
			if not ref_valid(ref, "nation"): return fail("CORRUPT_SAVE", "bound nation lacks original typed ref")
			var key: String = ref_key(ref)
			var entry: Dictionary = registry.get("entries", {}).get(str(int(nation.faction_id)), {})
			if actual.has(key) or entry.get("status") != "active" or entry.get("nation_ref") != ref: return fail("CORRUPT_SAVE", "nation reciprocal/duplicate authority")
			actual[key] = int(nation.faction_id)
	for entry: Dictionary in registry.get("entries", {}).values():
		if entry.nation_ref != null and actual.get(ref_key(entry.nation_ref), -1) != int(entry.faction_id): return fail("CORRUPT_SAVE", "registry nation owner missing")
	return {"ok": true}

## JSON-loaded numbers are floats, while the in-memory originals are ints. Both
## spellings name the same integer, so the registry stores one canonical int form.
static func whole_or_null(value: Variant) -> Variant:
	if value == null: return null
	return int(value) if (value is int or value is float) else value

static func canonical_receipt(source: Dictionary) -> Dictionary:
	var receipt: Dictionary = source.duplicate(true)
	if receipt.has("source_generation"): receipt.source_generation = whole_or_null(receipt.source_generation)
	if receipt.has("runtime_revision"): receipt.runtime_revision = whole_or_null(receipt.runtime_revision)
	if receipt.get("as_of_game_seconds") is int or receipt.get("as_of_game_seconds") is float: receipt.as_of_game_seconds = float(receipt.as_of_game_seconds)
	return receipt

static func canonical_registry(value: Dictionary) -> Dictionary:
	var registry: Dictionary = value.duplicate(true)
	if registry.get("revision") is int or registry.get("revision") is float: registry.revision = int(registry.revision)
	if registry.get("next_faction_id") is int or registry.get("next_faction_id") is float: registry.next_faction_id = int(registry.next_faction_id)
	if registry.get("coverage") is Dictionary and registry.coverage.get("sources") is Array:
		var sources: Array = []
		for source: Variant in registry.coverage.sources:
			if source is Dictionary: sources.append(canonical_receipt(source))
			else: sources.append(source)
		registry.coverage.sources = sources
	if registry.get("peerage") is Dictionary: registry.peerage = RegionPeerage.canonical(registry.peerage)
	if registry.get("diplomacy") is Dictionary: registry.diplomacy = RegionDiplomacy.canonical(registry.diplomacy)
	if registry.get("battles") is Dictionary: registry.battles = RegionBattleLog.canonical(registry.battles)
	if registry.get("entries") is Dictionary:
		for entry: Variant in registry.entries.values():
			if entry is Dictionary and entry.get("kind") == "bandit" and entry.get("bandit") is Dictionary: entry.bandit = canonical_bandit(entry.bandit)
	return registry

static func migration(states: Array[Dictionary], receipts: Array[Dictionary], reserved: Array, previous: Dictionary, now: float, complete: bool) -> Dictionary:
	if not complete or states.size() != receipts.size(): return fail("FACTION_SCAN_INCOMPLETE")
	var ids := {}
	if not previous.is_empty():
		var prior: Dictionary = validate(previous, now)
		if not prior.ok: return prior
	# Compare against the canonical form of the previous registry, so a same-source
	# republish (int previously stored, float freshly read) is not a new revision.
	var base: Dictionary = canonical_registry(previous) if not previous.is_empty() else {"version": VERSION, "revision": 0, "next_faction_id": 0, "migration_complete": true, "entries": {}, "coverage": {"complete": false, "sources": [], "counts": null}}
	var registry: Dictionary = base.duplicate(true)
	for id: Variant in reserved:
		if not whole(id, 0, MAX_ID): return fail("INVALID_FACTION")
		ids[str(int(id))] = true
	for state: Dictionary in states:
		var scan: Dictionary = collect_ids(state, ids)
		if not scan.ok: return scan
	for id: String in ids:
		if not registry.entries.has(id): registry.entries[id] = legacy_entry(int(id))
		registry.next_faction_id = maxi(int(registry.next_faction_id), int(id) + 1)
	var canonical_sources: Array = []
	for receipt: Dictionary in receipts: canonical_sources.append(canonical_receipt(receipt))
	registry.coverage = {"complete": false, "sources": canonical_sources, "counts": null}
	if previous.is_empty() or registry != base:
		if int(registry.revision) >= MAX_REVISION: return fail("FACTION_REVISION_EXHAUSTED")
		registry.revision = int(registry.revision) + 1
	# ID coverage is complete; demographic/scenario coverage is deliberately UNKNOWN.
	var validated: Dictionary = validate(registry, now)
	if not validated.ok: return validated
	var bound: Dictionary = reciprocal(registry, states)
	if not bound.ok: return bound
	return {"ok": true, "registry": registry}

## `fields` (name, color, kind, leader_ref, founded_at, duty_ai, bandit) overrides the legacy defaults of a founded faction, e.g.
## the player's own faction at the start (kind player, leader the player); the candidate is validated as a whole.
static func allocate(registry: Dictionary, expected_revision: int, now: float, fields: Dictionary = {}) -> Dictionary:
	var checked: Dictionary = validate(registry, now)
	if not checked.ok: return checked
	if int(registry.revision) != expected_revision: return fail("CONFLICT")
	if int(registry.next_faction_id) > MAX_ID: return fail("FACTION_ID_EXHAUSTED")
	if expected_revision >= MAX_REVISION: return fail("FACTION_REVISION_EXHAUSTED")
	var candidate: Variant = registry.duplicate(true)
	var id: int = int(candidate.next_faction_id)
	if id == NEUTRAL_FACTION_ID: id += 1 # reserved neutral side is never allocated
	var entry := legacy_entry(id)
	for key: String in ["name", "color", "kind", "leader_ref", "founded_at", "duty_ai"]:
		if fields.has(key): entry[key] = fields[key]
	if entry.kind == "bandit":
		if not fields.has("color"): entry.color = BANDIT_COLOR
		# A band never has formal duty AI; its raid AI lives in the sub-table (bandit spec §3.1).
		entry.duty_ai = false
		entry["bandit"] = canonical_bandit(fields.get("bandit", {}) if fields.get("bandit") is Dictionary else {})
	elif fields.has("bandit"): return fail("CORRUPT_SAVE", "bandit table on a non-bandit faction")
	candidate.entries[str(id)] = entry
	candidate.next_faction_id = id + 1
	candidate.revision = expected_revision + 1
	if not fields.is_empty():
		var founded: Dictionary = validate(candidate, now)
		if not founded.ok: return founded
	# A founder with a person ref is crowned king of the new faction (RegionPeerage head record). A noble who rebels
	# into it keeps his record until RegionPeerage.rebel makes him its king.
	# A bandit chief holds no title (bandit spec §1.2).
	if entry.kind != "bandit" and ref_valid(entry.leader_ref, "person") and RegionPeerage.record_of(candidate, entry.leader_ref).is_empty():
		var crowned: Dictionary = RegionPeerage.crown_founder(candidate, id, entry.leader_ref, now)
		if not crowned.ok: return crowned
		candidate = crowned.registry
	return {"ok": true, "registry": candidate, "faction_id": id}

## An unmapped legacy/trial nation cannot acquire a formal faction by inference.
static func bound_faction(registry: Dictionary, state: Dictionary, nation_id: String) -> Dictionary:
	var nation: Dictionary = state.get("equipment_nations", {}).get(nation_id, {})
	if not nation_schema(nation, nation_id) or not nation.has("faction_id"): return fail("NO_FORMAL_NATION")
	var selected: Dictionary = active(registry, int(nation.faction_id))
	if not selected.ok: return selected
	var reference: Variant = state.get("travel_identity", {}).get("refs", {}).get("nation", {}).get(nation_id)
	if not ref_valid(reference, "nation") or selected.entry.nation_ref != reference: return fail("FACTION_BINDING_MISMATCH")
	return {"ok": true, "faction_id": int(nation.faction_id), "nation_ref": reference.duplicate(true), "revision": int(registry.revision)}
