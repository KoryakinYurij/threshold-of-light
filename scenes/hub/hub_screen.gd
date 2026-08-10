class_name HubScreen extends Control
## Главный экран хаба (SPEC-02 §5, 7).

@onready var label_materials: Label = %LabelMaterials
@onready var label_memories: Label = %LabelMemories
@onready var btn_expedition: Button = %BtnExpedition
@onready var socket_0: Marker2D = %Socket0
@onready var module_system: ModuleSystem = $ModuleSystem


func _ready() -> void:
	EventBus.module_upgraded.connect(_on_module_upgraded)
	btn_expedition.pressed.connect(_on_expedition_pressed)
	
	_update_resources()
	call_deferred("_instantiate_modules")


func _update_resources() -> void:
	if label_materials != null:
		label_materials.text = "Материалы: %d" % GameState.hub.materials
	if label_memories != null:
		label_memories.text = "Память: %d" % GameState.profile.memories


func _instantiate_modules() -> void:
	if socket_0 == null:
		return
	# Чистим старые инстансы при повторном _ready
	for c in socket_0.get_children():
		c.queue_free()

	var forge_def: ModuleDefinition = DefinitionLoader.load_module("res://data/hub_modules/forge_of_form.json")
	if forge_def != null:
		var view_scene: PackedScene = load("res://scenes/hub/hub_module_view.tscn")
		if view_scene != null:
			var view: HubModuleView = view_scene.instantiate()
			socket_0.add_child(view)
			# Смещение карточки относительно маркера для центрирования
			view.position = Vector2(-130, -110)
			var current_lvl: int = GameState.hub.modules.get("forge_of_form", 1)
			view.setup(forge_def, current_lvl)


func _on_module_upgraded(_module_id: String, _new_level: int) -> void:
	_update_resources()


func _on_expedition_pressed() -> void:
	EventBus.expedition_requested.emit()
