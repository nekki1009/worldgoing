class_name SiteStockpiles
extends RefCounted

# Only storage locations for the original Site resources and item records.
# People, transport, production and construction retain their existing owners.
const Runtime := preload("res://scripts/terrain_lab/site_runtime.gd")
## Facilities whose stock only stores (never a processing supply): the warehouse and the market (貿易 T3 §5.2).
const STORE_ONLY := ["warehouse", "market"]

static func eligible(feature: Dictionary) -> bool:
	var kind := str(feature.get("kind", ""))
	return kind == "shipyard" and Runtime.valid_technology_shipyard_work(feature) or kind in STORE_ONLY or Runtime.FEATURES.has(kind) and Runtime.FEATURES[kind].has("input")

static func capacity(feature: Dictionary) -> int:
	if not eligible(feature): return 0
	var grade := int(feature.get("building_grade", 1))
	if grade < 1 or grade > 3: return 0
	if str(feature.kind) == "shipyard":
		# A finite original local holder can accept one complete existing hull
		# recipe. Capacity grants no manufacture permission or order allowance.
		var largest := 0
		for kind: String in Runtime.Ships.KINDS: largest = maxi(largest, Runtime.inventory_size(Runtime.Ships.build_cost(kind)))
		return largest
	return (60 if str(feature.kind) == "warehouse" else 20) * (grade + 1)

static func identity(key: String) -> String:
	return "feature:" + key

## The room (units) a facility's stock still has, found by its own holder ("feature:<key>"); -1 for any other holder
## (a vehicle keeps its own limit). A store is never filled past its capacity: a save refuses such a Site
## (validate: 設施資源與實物合計超過容量), and every later save of it with it.
static func room_of(data: TerrainData, holder: Dictionary, cargo: Dictionary) -> int:
	var name := str(holder.get("holder", ""))
	if not name.begins_with("feature:"): return -1
	var feature: Variant = data.site.get("features", {}).get(name.trim_prefix("feature:"))
	return maxi(0, capacity(feature) - Runtime.carried_size(cargo, holder)) if feature is Dictionary else 0

static func storage(data: TerrainData, key: String) -> Dictionary:
	return data.site.get("stockpiles", {}).get(key, {})

static func ensure_storage(data: TerrainData, key: String, faction: int) -> Dictionary:
	var feature: Dictionary = data.site.get("features", {}).get(key, {})
	if not eligible(feature) or str(feature.get("stage", "")) != "complete": return Runtime.fail("NO_TARGET")
	if int(feature.get("owner_faction", -1)) < 0 or int(feature.owner_faction) != faction: return Runtime.fail("NO_AUTHORITY")
	if feature.has("pending_build") or feature.has("repair"): return Runtime.fail("BUSY")
	if int(data.site.get("item_storage_version", 0)) != Runtime.ITEM_STORAGE_VERSION: return Runtime.fail("INVALID", "原實物持有資料尚未初始化")
	if not data.site.has("stockpiles"): data.site["stockpiles"] = {}
	if not data.site.stockpiles.has(key):
		data.site.stockpiles[key] = {"version": 1, "cargo": {}, "holder": Runtime.new_item_state(identity(key))}
		data.environment_revision += 1
	return Runtime.ok("已啟用原設施的現場庫存", {"stock": data.site.stockpiles[key]})

static func set_local_supply(data: TerrainData, key: String, enabled: bool, faction: int) -> Dictionary:
	var feature: Dictionary = data.site.get("features", {}).get(key, {})
	if not eligible(feature) or str(feature.get("kind", "")) in STORE_ONLY: return Runtime.fail("NO_TARGET")
	if bool(feature.get("batch_paid", false)) or float(feature.get("production", 0.0)) != 0.0 or Runtime._feature_has_work(data, key):
		return Runtime.fail("BUSY", "先停止原加工工作並領出已付批次")
	for zone: Dictionary in data.site.get("zones", []):
		if str(zone.get("feature", "")) == key and str(zone.get("action", "")) == "operate" and bool(zone.get("active", false)):
			return Runtime.fail("BUSY", "先停止原加工工作區，才可切換供料位置")
	var checked := ensure_storage(data, key, faction)
	if not checked.ok: return checked
	if enabled: feature["supply_mode"] = "local"
	else: feature.erase("supply_mode")
	data.environment_revision += 1
	return Runtime.ok("加工由本人實際卸入的現場物資供料" if enabled else "加工沿原營地供料")

## The stock an organization (settlement or nation operation, procurement, treasury, research, food order) may bind or
## draw: as stock_endpoint, except that a family estate warehouse is never an organization's source (§4.1, TR-22).
static func org_endpoint(data: TerrainData, key: String) -> Dictionary:
	return {} if family_estate(data, key) else stock_endpoint(data, key)

## Trade plan §4.1: is warehouse `key` this Site's family estate?
static func family_estate(data: TerrainData, key: String) -> bool:
	return bool(storage(data, key).get("family_estate", false))

## May `identity` load or unload family estate `key`? Only members of this Site's family (non-members and the stock of
## other organizations never touch it). Any other warehouse: always.
static func estate_access(data: TerrainData, key: String, identity: int) -> bool:
	if not family_estate(data, key): return true
	var family: Variant = data.site.get("family")
	if not family is Dictionary: return false
	for member: Variant in family.get("members", []):
		if member is Dictionary and int(member.get("person_id", -1)) == identity and str(member.get("site_id", "")) == str(data.site.get("id", "")): return true
	return false

static func removal_guard(data: TerrainData, key: String) -> Dictionary:
	var stock := storage(data, key)
	if not stock.is_empty() and (Runtime.inventory_size(stock.cargo) != 0 or not stock.holder.item_ids.is_empty()):
		return Runtime.fail("BUSY", "先沿原装卸入口取出設施全部原物資")
	return Runtime.ok()

static func stock_endpoint(data: TerrainData, key: String) -> Dictionary:
	var feature: Dictionary = data.site.get("features", {}).get(key, {})
	var stock := storage(data, key)
	if not eligible(feature) or str(feature.get("stage", "")) != "complete" or stock.is_empty(): return {}
	return {"holder": stock.holder, "cargo": stock.cargo,
		"cell": data.cell_from_index(int(feature.entrance)), "capacity": capacity(feature),
		"team_id": 0, "feature_id": key, "faction": int(feature.get("owner_faction", -1)),
		"withdraw_only": not Runtime.feature_usable(feature, "intake")}

static func validate(state: Dictionary) -> Dictionary:
	var stockpiles: Variant = state.get("stockpiles", {})
	if not stockpiles is Dictionary: return Runtime.fail("CORRUPT_SAVE", "設施庫存欄位")
	for key: Variant in stockpiles:
		if not key is String or not state.features.has(key): return Runtime.fail("CORRUPT_SAVE", "設施庫存引用不存在")
		if not state.features[key] is Dictionary: return Runtime.fail("CORRUPT_SAVE", "設施庫存引用格式")
		var feature: Dictionary = state.features[key]
		var stock: Variant = stockpiles[key]
		if not eligible(feature) or str(feature.get("stage", "")) != "complete" or not stock is Dictionary or stock.size() != 3 + int(stock.has("nation_id")) + int(stock.has("family_estate")) \
			or not Runtime._building_integer(stock.get("version"), 1, 1) or not stock.get("cargo") is Dictionary \
			or not stock.get("holder") is Dictionary or stock.holder.size() != 4 \
			or not stock.holder.get("holder") is String or stock.holder.holder != identity(key) \
			or not Runtime._building_integer(stock.holder.get("version"), 0, 2147483647) \
			or not stock.holder.get("item_ids") is Array or not stock.holder.get("equipped") is Dictionary \
			or not stock.holder.equipped.is_empty():
			return Runtime.fail("CORRUPT_SAVE", "設施庫存版本／原持物位置")
		if stock.has("nation_id") and (not stock.nation_id is String or stock.nation_id.is_empty()):
			return Runtime.fail("CORRUPT_SAVE", "公用國庫的明示國家引用")
		# Trade plan §4.1 (Q5 A): a family estate warehouse, bound to this Site's family; never also a treasury.
		if stock.has("family_estate") and (stock.family_estate != true or str(feature.get("kind", "")) != "warehouse" or stock.has("nation_id") or not state.get("family") is Dictionary):
			return Runtime.fail("CORRUPT_SAVE", "家產倉庫引用")
		for item: Variant in stock.cargo:
			if not item is String or not Runtime.Env.ITEM_NAMES.has(item) or not Runtime._building_integer(stock.cargo[item], 0, 1000000):
				return Runtime.fail("CORRUPT_SAVE", "設施庫存資源數量")
		if Runtime.carried_size(stock.cargo, stock.holder) > capacity(feature):
			return Runtime.fail("CORRUPT_SAVE", "設施資源與實物合計超過容量")
	for key: Variant in state.features:
		if not state.features[key] is Dictionary: return Runtime.fail("CORRUPT_SAVE", "設施格式")
		var feature: Dictionary = state.features[key]
		if feature.has("supply_mode") and (feature.supply_mode != "local" or str(feature.kind) in STORE_ONLY \
			or not eligible(feature) or not stockpiles.has(key)):
			return Runtime.fail("CORRUPT_SAVE", "加工現場供料引用不合法")
	return Runtime.ok()

static func normalize(state: Dictionary) -> void:
	for stock: Dictionary in state.get("stockpiles", {}).values():
		stock.version = int(stock.version)
		stock.holder.version = int(stock.holder.version)
		for item: Variant in stock.cargo: stock.cargo[item] = int(stock.cargo[item])
