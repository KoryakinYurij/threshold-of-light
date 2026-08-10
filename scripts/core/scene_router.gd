extends Node
## Смена сцен по сигналам шины (SPEC-01 §1, автолоад №5). Единственное место,
## где вызывается change_scene_to_file — сцены друг о друге не знают.
## Без class_name (ADR-005).
##
## Маршруты — SPEC-01 §3 + T-04 (карта экспедиции). Магическое число
## node_type == 0 заменено на константы RouteGraph.NodeType (техдолг T-04).

const HUB_SCENE: String = "res://scenes/hub/hub_screen.tscn"
const EXPEDITION_MAP_SCENE: String = "res://scenes/expedition/expedition_map.tscn"
const COMBAT_ARENA_SCENE: String = "res://scenes/combat/combat_arena.tscn"

## Типы, чей вход ведёт на боевую арену (SPEC-03 §6).
const COMBAT_TYPES: Array[int] = [
	RouteGraph.NodeType.COMBAT,
	RouteGraph.NodeType.ELITE,
	RouteGraph.NodeType.GUARDIAN,
]


func _ready() -> void:
	EventBus.game_started.connect(_on_game_started)
	EventBus.combat_requested.connect(func() -> void: _goto(COMBAT_ARENA_SCENE))  # DEBUG (T-04)
	EventBus.expedition_requested.connect(func() -> void: _goto(EXPEDITION_MAP_SCENE))
	EventBus.node_entered.connect(_on_node_entered)
	EventBus.node_cleared.connect(func(_index: int, _rewards: Dictionary) -> void: _goto(EXPEDITION_MAP_SCENE))
	EventBus.extraction_completed.connect(func(_rewards: Dictionary) -> void: _goto(HUB_SCENE))
	EventBus.scout_died.connect(func(_index: int) -> void: _goto(HUB_SCENE))
	EventBus.returned_to_hub.connect(func() -> void: _goto(HUB_SCENE))
	EventBus.hub_requested.connect(func() -> void: _goto(HUB_SCENE))


func _on_game_started(_slot: int) -> void:
	_goto(HUB_SCENE)


## Боевые типы ведут на арену; небоевые (RESOURCE/EVENT/CAMP) разрешаются
## картой на месте — сцену не меняем (T-04).
func _on_node_entered(node_index: int, node_type: int) -> void:
	if COMBAT_TYPES.has(node_type):
		_goto(COMBAT_ARENA_SCENE)


func _goto(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_error("SceneRouter: %s не существует, сцена не переключена" % path)
		return
	# Уже на этой сцене (например, node_cleared небоевого узла на карте) —
	# не перезагружаем её, состояние карты живёт в RunState, а не в сцене.
	var current: Node = get_tree().current_scene
	if current != null and current.scene_file_path == path:
		return
	get_tree().change_scene_to_file(path)
