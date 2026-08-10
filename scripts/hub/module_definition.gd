class_name ModuleDefinition extends Resource
## Определение модуля хаба (SPEC-02 §2–3, ADR-006).

@export var module_id: String = ""
@export var display_name: String = ""
@export var max_level: int = 3
@export var socket_index: int = -1

## Индексируется уровнем-1: levels[0] = ур.1
@export var cost_materials: PackedInt32Array = []    # стоимость апгрейда ДО этого уровня
@export var cost_memories: PackedInt32Array = []
@export var level_description: Array[String] = []   # текст для каждого уровня

## Правило экспедиции — поля для forge_of_form
@export var projectile_pierce: PackedInt32Array = []
@export var projectile_cooldown: PackedFloat32Array = []
@export var projectile_bounces: PackedInt32Array = []


static func from_dict(d: Dictionary) -> ModuleDefinition:
	var def := ModuleDefinition.new()
	def.module_id = String(d.get("module_id", ""))
	def.display_name = String(d.get("display_name", ""))
	def.max_level = int(d.get("max_level", 3))
	def.socket_index = int(d.get("socket_index", -1))
	
	var mats: Array = d.get("cost_materials", [])
	var packed_mats := PackedInt32Array()
	for m: Variant in mats:
		packed_mats.append(int(m))
	def.cost_materials = packed_mats

	var mems: Array = d.get("cost_memories", [])
	var packed_mems := PackedInt32Array()
	for m: Variant in mems:
		packed_mems.append(int(m))
	def.cost_memories = packed_mems

	var descs: Array = d.get("level_description", [])
	var typed_descs: Array[String] = []
	for s: Variant in descs:
		typed_descs.append(String(s))
	def.level_description = typed_descs

	var pierces: Array = d.get("projectile_pierce", [])
	var packed_pierces := PackedInt32Array()
	for p: Variant in pierces:
		packed_pierces.append(int(p))
	def.projectile_pierce = packed_pierces

	var cooldowns: Array = d.get("projectile_cooldown", [])
	var packed_cooldowns := PackedFloat32Array()
	for c: Variant in cooldowns:
		packed_cooldowns.append(float(c))
	def.projectile_cooldown = packed_cooldowns

	var bounces: Array = d.get("projectile_bounces", [])
	var packed_bounces := PackedInt32Array()
	for b: Variant in bounces:
		packed_bounces.append(int(b))
	def.projectile_bounces = packed_bounces

	return def
