class_name DefinitionLoader extends RefCounted
## Типизированный загрузчик статических определений (ADR-006): JSON-таблицы
## из `res://data/`, читаются через FileAccess и проходят явные касты (ADR-003)
## в одном месте. Канон баланса — JSON; при битом/отсутствующем файле падаем
## на дефолты EncounterDefinition.fallback_for (не роняем игру) с предупреждением.

const ENCOUNTERS_PATH: String = "res://data/encounters/encounters.json"

static func load_module(path: String) -> ModuleDefinition:
	var data: Dictionary = _read_json(path)
	if data.is_empty():
		push_warning("DefinitionLoader: %s не прочитан или пуст" % path)
		return ModuleDefinition.new()
	return ModuleDefinition.from_dict(data)

## Карта node_type -> EncounterDefinition.
static func load_encounters() -> Dictionary:
	var result: Dictionary = {}
	var data: Dictionary = _read_json(ENCOUNTERS_PATH)
	if data.is_empty():
		push_warning("DefinitionLoader: %s не прочитан, беру дефолтные энкаунтеры" % ENCOUNTERS_PATH)
		return _defaults()
	var any_ok := false
	for key: Variant in data:
		var type_value := _type_from_key(String(key))
		if type_value < 0:
			continue
		var def := EncounterDefinition.from_dict(_as_dict(data[key]))
		def.node_type = type_value
		result[type_value] = def
		any_ok = true
	if not any_ok:
		push_warning("DefinitionLoader: %s не содержит ни одной валидной записи" % ENCOUNTERS_PATH)
		return _defaults()
	# Пропущенные типы дополняем дефолтами — карта всегда полная.
	for t: int in [RouteGraph.NodeType.COMBAT, RouteGraph.NodeType.ELITE, RouteGraph.NodeType.GUARDIAN,
			RouteGraph.NodeType.RESOURCE, RouteGraph.NodeType.EVENT, RouteGraph.NodeType.CAMP]:
		if not result.has(t):
			result[t] = EncounterDefinition.fallback_for(t)
	return result


static func _defaults() -> Dictionary:
	var result: Dictionary = {}
	for t: int in [RouteGraph.NodeType.COMBAT, RouteGraph.NodeType.ELITE, RouteGraph.NodeType.GUARDIAN,
			RouteGraph.NodeType.RESOURCE, RouteGraph.NodeType.EVENT, RouteGraph.NodeType.CAMP]:
		result[t] = EncounterDefinition.fallback_for(t)
	return result


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_string(path)
	if raw.is_empty():
		return {}
	var json := JSON.new()
	if json.parse(raw) != OK:
		return {}
	var parsed: Variant = json.data
	return parsed if parsed is Dictionary else {}


static func _as_dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _as_int(value: Variant, default: int) -> int:
	if value is float or value is int:
		return int(value)
	return default


static func _as_string_array(value: Variant) -> PackedStringArray:
	if value is Array:
		var out := PackedStringArray()
		for item: Variant in value:
			out.append(String(item))
		return out
	return PackedStringArray()


## Диапазон [min, max] из JSON-массива [lo, hi] с кастами и страховкой lo <= hi.
static func _as_int_range(value: Variant, default_lo: int, default_hi: int) -> Array:
	if value is Array and (value as Array).size() >= 2:
		var lo: int = _as_int(value[0], default_lo)
		var hi: int = _as_int(value[1], default_hi)
		return [mini(lo, hi), maxi(lo, hi)]
	return [default_lo, default_hi]


static func _type_from_key(key: String) -> int:
	var names: Array = RouteGraph.NodeType.keys()
	var values: Array = RouteGraph.NodeType.values()
	for i: int in names.size():
		if String(names[i]).to_lower() == key.to_lower():
			return int(values[i])
	return -1
