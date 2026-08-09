extends Node
## T-04 expedition smoke test (scene-based). Проверяет:
## - генератор (быстрый смоук инвариантов; полный прогон — GUT);
## - контроллер: забег, вход/зачистка узлов, накопление pending_*;
## - эвакуацию и смерть по таблице ADR-002 (100% / 0% / ~50%);
## - карту: все узлы на месте, кликабельны только дети, небоевой узел
##   разрешается на месте, порог эвакуации (Q-06: минимум 2 узла).
## Run: godot --headless --path . res://tests/expedition_smoke.tscn

const TEST_SLOT: int = 2

var _checks: int = 0
var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.current_slot = TEST_SLOT
	SaveManager.delete_slot(TEST_SLOT)
	# Смоук эмитит node_cleared/extraction_completed, а SceneRouter меняет по ним
	# сцену (это и есть его работа). В тесте это убило бы текущую сцену — поэтому
	# на время прогона роутер отключается, в конце возвращается.
	_detach_router()

	_smoke_graph()
	_smoke_controller_extraction()
	_smoke_death_losses()
	_smoke_map()

	_reattach_router()
	SaveManager.delete_slot(TEST_SLOT)
	print("")
	if _failures.is_empty():
		print("ЗЕЛЕНО: expedition smoke %d проверок" % _checks)
		get_tree().quit(0)
	else:
		print("КРАСНО: %d из %d проверок упало" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - %s" % failure)
		get_tree().quit(1)


## Генератор: 200 сидов на все инварианты (полный прогон 1000 — в GUT).
func _smoke_graph() -> void:
	print("[граф: инварианты, 200 сидов]")
	var ok := true
	for s: int in 200:
		var g := RouteGraph.generate(s)
		if not (g.is_graph_connected() and g.all_nonfinal_have_outgoing()
				and g.node_type_count("EXTRACTION") == 0 and g.elite_min_depth() >= 3
				and g.no_repeated_strong_on_path() and g.siblings_distinct()
				and g.difficulty_nondecreasing()):
			ok = false
			break
	_check(ok, "G1-G8 на 200 сидах")
	_check(RouteGraph.generate(123).serialize() == RouteGraph.generate(123).serialize(), "детерминизм сида 123")


## Полный забег до эвакуации через методы контроллера (без маршрутизации сцен).
func _smoke_controller_extraction() -> void:
	print("[забег: вход -> 2 узла -> эвакуация]")
	GameState.reset()
	GameState.hub.materials = 0
	GameState.hub.unstable_loot = 0
	GameState.profile.memories = 0
	GameState.profile.runs_completed = 0
	GameState.profile.runs_died = 0

	var run: RunState = ExpeditionController.begin_expedition(12345)
	_check(run != null and GameState.has_run(), "begin_expedition создаёт забег")
	if run == null:
		return
	_check(ExpeditionController.graph != null, "граф создан")
	_check(run.current_node_index == ExpeditionController.graph.start_index, "текущий узел = START")
	_check(run.visited_nodes.size() == 1, "посещён только START")

	var graph := ExpeditionController.graph
	var first: int = graph.children_of(graph.start_index)[0]
	ExpeditionController._on_node_entered(first, graph.node_at(first).type)
	ExpeditionController._on_node_cleared(first, {"materials": 5, "unstable_loot": 0, "memories": 0})
	_check(run.pending_materials == 5, "после 1-го узла: материалы 5")

	var second: int = graph.children_of(first)[0]
	ExpeditionController._on_node_entered(second, graph.node_at(second).type)
	ExpeditionController._on_node_cleared(second, {"materials": 7, "unstable_loot": 3, "memories": 1})
	_check(run.pending_materials == 12 and run.pending_unstable_loot == 3 and run.pending_memories == 1, "после 2-го узла: 12/3/1")
	_check(run.visited_nodes.size() == 3, "visited: START + 2 узла")

	ExtractionSystem._on_extraction_requested()
	_check(GameState.hub.materials == 12, "эвакуация: материалы 100%")
	_check(GameState.hub.unstable_loot == 3, "эвакуация: нестабильная 100%")
	_check(GameState.profile.memories == 1, "эвакуация: воспоминания 100%")
	_check(GameState.profile.runs_completed == 1, "runs_completed == 1")
	_check(not GameState.has_run(), "забег завершён (current_run == null)")


## Смерть: потери по ADR-002.
func _smoke_death_losses() -> void:
	print("[смерть: ADR-002]")
	GameState.reset()
	GameState.hub.materials = 0
	GameState.hub.unstable_loot = 0
	GameState.profile.memories = 0
	GameState.profile.runs_died = 0

	var run: RunState = ExpeditionController.begin_expedition(777)
	var graph := ExpeditionController.graph
	var first: int = graph.children_of(graph.start_index)[0]
	ExpeditionController._on_node_entered(first, graph.node_at(first).type)
	ExpeditionController._on_node_cleared(first, {"materials": 4, "unstable_loot": 2, "memories": 2})
	ExtractionSystem._on_scout_died(first)
	_check(GameState.hub.materials == 4, "смерть: материалы 100%")
	_check(GameState.hub.unstable_loot == 0, "смерть: нестабильная 0% (отброшена)")
	_check(GameState.profile.memories == 1, "смерть: воспоминания ~50% (2 -> 1)")
	_check(GameState.profile.runs_died == 1, "runs_died == 1")
	_check(not GameState.has_run(), "забег после смерти завершён")


## Карта: рендер, кликабельность детей, разрешение небоевого узла, порог эвакуации.
func _smoke_map() -> void:
	print("[карта: рендер и выбор]")
	# Найти сид, где у START есть небоевой ребёнок (для теста без маршрутизации).
	var seed_with_noncombat := -1
	var noncombat_child := -1
	for s: int in 2000:
		var g := RouteGraph.generate(s)
		for c: int in g.children_of(g.start_index):
			var t: int = g.node_at(c).type
			if t != RouteGraph.NodeType.COMBAT:
				seed_with_noncombat = s
				noncombat_child = c
				break
		if seed_with_noncombat >= 0:
			break
	_check(seed_with_noncombat >= 0, "найден сид с небоевым ребёнком старта (%d)" % seed_with_noncombat)
	if seed_with_noncombat < 0:
		return

	GameState.reset()
	GameState.hub.materials = 0
	var run: RunState = ExpeditionController.begin_expedition(seed_with_noncombat)
	var map: Control = (load("res://scenes/expedition/expedition_map.tscn") as PackedScene).instantiate()
	add_child(map)
	await get_tree().process_frame
	await get_tree().process_frame

	_check(int(map._buttons.size()) == ExpeditionController.graph.node_count(), "на карте все %d узлов" % ExpeditionController.graph.node_count())

	var start_children: PackedInt32Array = ExpeditionController.graph.children_of(run.current_node_index)
	var clickable := 0
	for idx: int in start_children:
		if not (map._buttons[idx] as Button).disabled:
			clickable += 1
	_check(clickable == start_children.size(), "дети старта кликабельны (%d из %d)" % [clickable, start_children.size()])

	# Клик по небоевому узлу: карта разрешает его на месте (SPEC-03 §6).
	var before: int = run.pending_materials
	map._on_node_button_pressed(noncombat_child)
	await get_tree().process_frame
	_check(run.current_node_index == noncombat_child, "текущий узел сменился на выбранный")
	_check(run.visited_nodes.size() == 2, "небоевой узел засчитан (visited == 2)")
	_check(run.pending_materials > before, "небоевой узел дал награду (%d -> %d)" % [before, run.pending_materials])
	_check((map._evacuate_button as Button).disabled, "после 1 узла эвакуация заблокирована (Q-06)")
	_check((map._evacuate_button as Button).text.begins_with("Эвакуация после 2"), "текст порога виден")

	# Симуляция второго зачищенного узла (без маршрутизации сцены) -> порог открыт.
	var graph := ExpeditionController.graph
	var second: int = graph.children_of(noncombat_child)[0]
	run.visited_nodes.append(second)
	run.current_node_index = second
	map._refresh()
	await get_tree().process_frame
	_check(not (map._evacuate_button as Button).disabled, "после 2 узлов эвакуация доступна")
	_check((map._evacuate_button as Button).text.begins_with("Эвакуироваться"), "текст кнопки эвакуации")

	map.queue_free()


# --- Мелочи ---

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("  ok   %s" % label)
	else:
		print("  FAIL %s" % label)
		_failures.append(label)


## Отключить SceneRouter на время смоука: тест эмитит те же сигналы, что и
## игровой флоу, но смена сцены в headless-тесте завершила бы его досрочно.
var _router_conns: Array = []

func _detach_router() -> void:
	_router_conns.clear()
	for routed_signal: Signal in [EventBus.node_entered, EventBus.node_cleared, EventBus.extraction_completed, EventBus.scout_died, EventBus.expedition_requested]:
		for c: Dictionary in routed_signal.get_connections():
			if c.callable.get_object() == SceneRouter:
				_router_conns.append({"signal": routed_signal, "callable": c.callable, "flags": int(c.get("flags", 0))})
				routed_signal.disconnect(c.callable)


func _reattach_router() -> void:
	for conn: Dictionary in _router_conns:
		var sig: Signal = conn["signal"]
		sig.connect(conn["callable"], int(conn["flags"]))
	_router_conns.clear()
