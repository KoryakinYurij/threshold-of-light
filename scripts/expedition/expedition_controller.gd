extends Node
## Владелец прохождения экспедиции (SPEC-03 §6). Автолоад №6, без class_name
## (ADR-005). Не знает про боевую арену — только про типы узлов.
##
## Flow: expedition_requested -> begin_expedition -> граф из мастер-сида ->
## expedition_started -> карта. Выбор узла -> node_entered (SceneRouter ведёт
## боевые типы на арену, карта разрешает небоевые на месте). Завершение ->
## node_cleared -> накопление pending_* + save_requested("node_cleared").
##
## UI не мутирует состояние: только эмитит, этот контроллер отвечает.

var graph: RouteGraph.RouteGraphData = null


func _ready() -> void:
	EventBus.expedition_requested.connect(_on_expedition_requested)
	EventBus.node_entered.connect(_on_node_entered)
	EventBus.node_cleared.connect(_on_node_cleared)


## Старт экспедиции из хаба. Новый мастер-сид, если не передан (тесты/debug
## передают фиксированный). Единственное место, где граф попадает в контроллер.
func begin_expedition(master_seed: int = -1) -> RunState:
	var run := GameState.begin_run(master_seed)
	graph = RouteGraph.generate(run.master_seed)
	run.current_node_index = graph.start_index
	run.visited_nodes = PackedInt32Array([graph.start_index])
	EventBus.expedition_started.emit(run.master_seed)
	return run


func _on_expedition_requested() -> void:
	begin_expedition()


## Вход в узел: запоминаем позицию на карте. Точка сохранения не здесь
## (SPEC-01 §6: «узел завершён», «эвакуация», «смерть», «хаб»).
func _on_node_entered(node_index: int, _node_type: int) -> void:
	if not GameState.has_run():
		return
	var run := GameState.current_run
	run.current_node_index = node_index
	if not run.visited_nodes.has(node_index):
		run.visited_nodes.append(node_index)


## Узел зачищен: награды в pending (под риском, ADR-002), точка сохранения
## «узел завершён» (SPEC-01 §6).
func _on_node_cleared(node_index: int, rewards: Dictionary) -> void:
	if not GameState.has_run():
		return
	var run := GameState.current_run
	run.pending_materials += int(rewards.get("materials", 0))
	run.pending_unstable_loot += int(rewards.get("unstable_loot", 0))
	run.pending_memories += int(rewards.get("memories", 0))
	EventBus.save_requested.emit("node_cleared")
