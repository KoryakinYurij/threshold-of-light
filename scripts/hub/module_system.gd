class_name ModuleSystem extends Node
## Система управления модулями хаба (SPEC-02 §5–6).

var loaded_definitions: Dictionary = {}  # module_id: String -> ModuleDefinition


func _ready() -> void:
	EventBus.module_upgrade_requested.connect(_on_module_upgrade_requested)
	_load_unlocked_modules()


func _load_unlocked_modules() -> void:
	if GameState.profile == null:
		return
	for module_id: String in GameState.profile.unlocked_modules:
		var path := "res://data/hub_modules/%s.json" % module_id
		var def: ModuleDefinition = DefinitionLoader.load_module(path)
		if def != null and not def.module_id.is_empty():
			loaded_definitions[def.module_id] = def


func _on_module_upgrade_requested(module_id: String) -> void:
	var def: ModuleDefinition = loaded_definitions.get(module_id, null)
	if def == null:
		var path := "res://data/hub_modules/%s.json" % module_id
		def = DefinitionLoader.load_module(path)
		if def != null and not def.module_id.is_empty():
			loaded_definitions[module_id] = def
	if def == null:
		return

	var current_level: int = GameState.hub.modules.get(module_id, 1)
	if current_level >= def.max_level:
		return

	# Стоимость перехода с current_level на current_level + 1
	var mat_cost: int = def.cost_materials[current_level] if current_level < def.cost_materials.size() else 0
	var mem_cost: int = def.cost_memories[current_level] if current_level < def.cost_memories.size() else 0

	if GameState.hub.materials < mat_cost or GameState.profile.memories < mem_cost:
		return

	GameState.hub.materials -= mat_cost
	GameState.profile.memories -= mem_cost
	var new_level: int = current_level + 1
	GameState.hub.modules[module_id] = int(new_level)

	EventBus.module_upgraded.emit(module_id, new_level)
	EventBus.module_built.emit(module_id, new_level)
	EventBus.save_requested.emit("hub")
