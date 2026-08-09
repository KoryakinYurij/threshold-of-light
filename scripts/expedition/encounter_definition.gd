class_name EncounterDefinition extends RefCounted
## Декларативное описание узла-энкаунтера (техдолг T-04): состав врагов и
## награды по типу узла. Живёт как JSON-таблица (ADR-006) в
## `res://data/encounters/encounters.json`, читается типизированным
## загрузчиком (DefinitionLoader, дисциплина ADR-003: все касты здесь).
##
## Награды — по таблице SPEC-04 §8 (канон баланса — JSON, docs/ — справочные).

var node_type: int = RouteGraph.NodeType.COMBAT
var display_name: String = ""
var threat_text: String = ""
var composition: PackedStringArray = PackedStringArray()  # имена классов врагов
var enemy_count: int = 0
var elite_count: int = 0
var materials_min: int = 0
var materials_max: int = 0
var unstable_min: int = 0
var unstable_max: int = 0
var memories_min: int = 0
var memories_max: int = 0


## Награды узла (SPEC-04 §8). Разброс — на сидированном rng (loot-поток,
## SPEC-04 §8: не на combat_seed, иначе выстрелы в бою сдвинут лут).
func roll_rewards(rng: RandomNumberGenerator) -> Dictionary:
	return {
		"materials": rng.randi_range(materials_min, materials_max),
		"unstable_loot": rng.randi_range(unstable_min, unstable_max),
		"memories": rng.randi_range(memories_min, memories_max),
	}


## Из JSON-словаря с явными кастами (ADR-003). Касты живут здесь — и только здесь.
static func from_dict(d: Dictionary) -> EncounterDefinition:
	var def := EncounterDefinition.new()
	def.display_name = String(d.get("display_name", ""))
	def.threat_text = String(d.get("threat", ""))
	def.composition = DefinitionLoader._as_string_array(d.get("composition", []))
	def.enemy_count = _clamp_i(DefinitionLoader._as_int(d.get("enemy_count", 0), 0), 0, 8)
	def.elite_count = _clamp_i(DefinitionLoader._as_int(d.get("elite_count", 0), 0), 0, 8)
	var mats: Array = DefinitionLoader._as_int_range(d.get("materials", []), 0, 0)
	def.materials_min = mats[0]
	def.materials_max = mats[1]
	var unstable: Array = DefinitionLoader._as_int_range(d.get("unstable_loot", []), 0, 0)
	def.unstable_min = unstable[0]
	def.unstable_max = unstable[1]
	var memories: Array = DefinitionLoader._as_int_range(d.get("memories", []), 0, 0)
	def.memories_min = memories[0]
	def.memories_max = memories[1]
	return def


static func _clamp_i(value: int, lo: int, hi: int) -> int:
	return clampi(value, lo, hi)


## Дефолт на случай отсутствия/повреждения JSON: не ронять игру.
static func fallback_for(node_type_value: int) -> EncounterDefinition:
	var def := EncounterDefinition.new()
	def.node_type = node_type_value
	match node_type_value:
		RouteGraph.NodeType.COMBAT:
			def.display_name = "Бой"
			def.threat_text = "2 врага"
			def.composition = PackedStringArray(["Pursuer", "Swarm"])
			def.enemy_count = 2
			def.materials_min = 6
			def.materials_max = 10
		RouteGraph.NodeType.ELITE:
			def.display_name = "Элита"
			def.threat_text = "вероятна элитка"
			def.composition = PackedStringArray(["Pursuer", "Swarm", "Shooter"])
			def.enemy_count = 3
			def.elite_count = 1
			def.materials_min = 10
			def.materials_max = 15
			def.unstable_min = 3
			def.unstable_max = 6
			def.memories_max = 1
		RouteGraph.NodeType.GUARDIAN:
			def.display_name = "Страж"
			def.threat_text = "страж порога"
			def.composition = PackedStringArray(["Guardian"])
			def.enemy_count = 1
			def.materials_min = 20
			def.materials_max = 30
			def.unstable_min = 8
			def.unstable_max = 12
			def.memories_min = 1
			def.memories_max = 1
		RouteGraph.NodeType.RESOURCE:
			def.display_name = "Залежь"
			def.threat_text = "материалы"
			def.materials_min = 12
			def.materials_max = 18
		RouteGraph.NodeType.EVENT:
			def.display_name = "Событие"
			def.threat_text = "событие"
			def.materials_min = 0
			def.materials_max = 5
		RouteGraph.NodeType.CAMP:
			def.display_name = "Лагерь"
			def.threat_text = "лагерь"
			def.materials_min = 0
			def.materials_max = 5
	return def
