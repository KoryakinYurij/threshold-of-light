extends Node
## T-05 hub smoke test (scene-based). Проверяет:
## 1. Апгрейд с достаточными ресурсами: HubState.modules["forge_of_form"] растёт на 1, материалы/память списаны
## 2. Апгрейд без ресурсов: отклонён, state не изменился
## 3. При max_level апгрейд не проходит
## 4. Загрузка ModuleDefinition из JSON: поля не пустые, массивы имеют правильную длину
## 5. CombatArena применяет параметры модуля
## Run: godot --headless --path . res://tests/hub_smoke.tscn

const TEST_SLOT: int = 2

var _checks: int = 0
var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.current_slot = TEST_SLOT
	SaveManager.delete_slot(TEST_SLOT)

	_smoke_module_definition()
	await _smoke_upgrade_success()
	await _smoke_upgrade_no_resources()
	await _smoke_upgrade_max_level()
	await _smoke_combat_arena_module_integration()

	SaveManager.delete_slot(TEST_SLOT)
	print("")
	if _failures.is_empty():
		print("ЗЕЛЕНО: hub smoke %d проверок" % _checks)
		get_tree().quit(0)
	else:
		print("КРАСНО: %d из %d проверок упало" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - %s" % failure)
		get_tree().quit(1)


func _smoke_module_definition() -> void:
	print("[модуль: загрузка JSON]")
	var def: ModuleDefinition = DefinitionLoader.load_module("res://data/hub_modules/forge_of_form.json")
	_check(def != null, "ModuleDefinition загружен")
	if def == null:
		return
	_check(def.module_id == "forge_of_form", "module_id == forge_of_form")
	_check(not def.display_name.is_empty(), "display_name не пустой")
	_check(def.max_level == 3, "max_level == 3")
	_check(def.cost_materials.size() == 3, "cost_materials size == 3")
	_check(def.cost_memories.size() == 3, "cost_memories size == 3")
	_check(def.projectile_pierce.size() == 3, "projectile_pierce size == 3")
	_check(def.projectile_cooldown.size() == 3, "projectile_cooldown size == 3")
	_check(def.projectile_bounces.size() == 3, "projectile_bounces size == 3")


func _smoke_upgrade_success() -> void:
	print("[апгрейд: успех при достаточных ресурсах]")
	GameState.reset()
	GameState.hub.materials = 20
	GameState.profile.memories = 5
	GameState.hub.modules["forge_of_form"] = 1

	var sys := ModuleSystem.new()
	add_child(sys)
	await get_tree().process_frame

	EventBus.module_upgrade_requested.emit("forge_of_form")
	await get_tree().process_frame

	_check(GameState.hub.modules.get("forge_of_form", 0) == 2, "уровень модуля вырос до 2")
	_check(GameState.hub.materials == 15, "материалы списаны (20 -> 15)")
	_check(GameState.profile.memories == 5, "память не изменилась (стоимость ур.2 == 0)")
	_check(typeof(GameState.hub.modules["forge_of_form"]) == TYPE_INT, "уровень сохранён как TYPE_INT (ADR-003)")

	sys.queue_free()


func _smoke_upgrade_no_resources() -> void:
	print("[апгрейд: отказ при нехватке ресурсов]")
	GameState.reset()
	GameState.hub.materials = 2  # нужно 5 для ур.2
	GameState.profile.memories = 0
	GameState.hub.modules["forge_of_form"] = 1

	var sys := ModuleSystem.new()
	add_child(sys)
	await get_tree().process_frame

	EventBus.module_upgrade_requested.emit("forge_of_form")
	await get_tree().process_frame

	_check(GameState.hub.modules.get("forge_of_form", 0) == 1, "уровень модуля остался 1")
	_check(GameState.hub.materials == 2, "материалы не списаны")

	sys.queue_free()


func _smoke_upgrade_max_level() -> void:
	print("[апгрейд: отказ при достижении max_level]")
	GameState.reset()
	GameState.hub.materials = 100
	GameState.profile.memories = 10
	GameState.hub.modules["forge_of_form"] = 3

	var sys := ModuleSystem.new()
	add_child(sys)
	await get_tree().process_frame

	EventBus.module_upgrade_requested.emit("forge_of_form")
	await get_tree().process_frame

	_check(GameState.hub.modules.get("forge_of_form", 0) == 3, "уровень модуля остался 3 (max)")
	_check(GameState.hub.materials == 100, "материалы не списаны")

	sys.queue_free()


func _smoke_combat_arena_module_integration() -> void:
	print("[арена: применение параметров модуля]")
	GameState.reset()
	GameState.hub.modules["forge_of_form"] = 2  # Pierce 1, Cooldown 0.42

	var arena: CombatArena = (load("res://scenes/combat/combat_arena.tscn") as PackedScene).instantiate()
	add_child(arena)
	await get_tree().process_frame

	var scout: Scout = arena.get_node_or_null("Scout") as Scout
	_check(scout != null, "Scout присутствует на арене")
	if scout != null:
		_check(scout.projectile_pierce == 1, "Scout.projectile_pierce == 1 на ур.2")
		_check(is_equal_approx(scout.projectile_cooldown, 0.42), "Scout.projectile_cooldown == 0.42 на ур.2")

	arena.queue_free()


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("  ok   %s" % label)
	else:
		print("  FAIL %s" % label)
		_failures.append(label)
