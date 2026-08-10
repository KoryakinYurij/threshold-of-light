class_name HubModuleView extends Control
## Визуальная карточка модуля хаба (SPEC-02 §2, 6).

var definition: ModuleDefinition = null
var current_level: int = 1

@onready var label_name: Label = %LabelName
@onready var label_level: Label = %LabelLevel
@onready var label_description: Label = %LabelDescription
@onready var label_cost: Label = %LabelCost
@onready var btn_upgrade: Button = %BtnUpgrade
@onready var bg_panel: Panel = %BgPanel


func _ready() -> void:
	EventBus.module_upgraded.connect(_on_module_upgraded)
	btn_upgrade.pressed.connect(_on_upgrade_pressed)
	refresh()


func setup(def: ModuleDefinition, level: int) -> void:
	definition = def
	current_level = level
	refresh()


func refresh() -> void:
	if not is_inside_tree() or definition == null:
		return

	label_name.text = definition.display_name
	
	if current_level >= definition.max_level:
		label_level.text = "Ур. %d / %d (МАКС)" % [current_level, definition.max_level]
		label_description.text = "Максимальный уровень достигнут"
		label_cost.text = "—"
		btn_upgrade.disabled = true
	else:
		label_level.text = "Ур. %d / %d" % [current_level, definition.max_level]
		var next_idx: int = current_level
		if next_idx < definition.level_description.size():
			label_description.text = definition.level_description[next_idx]
		else:
			label_description.text = ""

		var mat_cost: int = definition.cost_materials[next_idx] if next_idx < definition.cost_materials.size() else 0
		var mem_cost: int = definition.cost_memories[next_idx] if next_idx < definition.cost_memories.size() else 0
		if mem_cost > 0:
			label_cost.text = "Цена: %d матер., %d памяти" % [mat_cost, mem_cost]
		else:
			label_cost.text = "Цена: %d матер." % mat_cost

		var can_afford: bool = GameState.hub.materials >= mat_cost and GameState.profile.memories >= mem_cost
		btn_upgrade.disabled = not can_afford

	# Визуальное изменение по уровню (SPEC-02 §5: Color / Scale)
	var colors := [Color(0.15, 0.3, 0.45), Color(0.25, 0.5, 0.65), Color(0.35, 0.7, 0.85)]
	var color_idx: int = clampi(current_level - 1, 0, colors.size() - 1)
	if bg_panel != null:
		bg_panel.modulate = colors[color_idx]


func _on_upgrade_pressed() -> void:
	if definition != null:
		EventBus.module_upgrade_requested.emit(definition.module_id)


func _on_module_upgraded(module_id: String, new_level: int) -> void:
	if definition != null and module_id == definition.module_id:
		current_level = new_level
		refresh()
