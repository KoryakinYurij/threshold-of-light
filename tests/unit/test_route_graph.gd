extends GutTest
## Тесты генератора графа (SPEC-03 §5, GUT 9.7.1). Запуск через
## addons/gut/gut_cmdln.gd -gdir=res://tests/unit (см. tools/test.cmd).
## Закрывают анти-паттерн «валидация глазами в редакторе» (§4.4): молчаливая
## регрессия генератора невозможна.

const TEST_SLOT: int = 2

func test_same_seed_same_graph() -> void:
	assert_eq(RouteGraph.generate(42).serialize(), RouteGraph.generate(42).serialize(), "G7: сид 42 детерминирован")
	assert_eq(RouteGraph.generate(0).serialize(), RouteGraph.generate(0).serialize(), "G7: сид 0 детерминирован")
	assert_eq(RouteGraph.generate(SeedService.MAX_SEED).serialize(), RouteGraph.generate(SeedService.MAX_SEED).serialize(), "G7: сид MAX_SEED детерминирован")


func test_invariants_over_1000_seeds() -> void:
	for s: int in 1000:
		var g := RouteGraph.generate(s)
		assert_true(g.is_graph_connected(), "G1 @ %d" % s)
		assert_true(g.all_nonfinal_have_outgoing(), "G2 @ %d" % s)
		assert_true(g.node_type_count("EXTRACTION") == 0, "G3 (нет EXTRACTION) @ %d" % s)
		assert_true(g.elite_min_depth() >= 3, "G4 (элитка не раньше глубины 3) @ %d" % s)
		assert_true(g.no_repeated_strong_on_path(), "G5 (сильные не подряд) @ %d" % s)
		assert_true(g.siblings_distinct(), "G6 (дети родителя разных типов) @ %d" % s)
		assert_true(g.difficulty_nondecreasing(), "G8 (сложность не убывает) @ %d" % s)


func test_seed_survives_save_roundtrip() -> void:
	## ADR-004 §5: сид переживает JSON-роундтрип на граничных кейсах,
	## и граф после восстановления побайтово совпадает.
	for s: int in [0, 1, SeedService.MAX_SEED - 1, SeedService.MAX_SEED]:
		SaveManager.delete_slot(TEST_SLOT)
		GameState.reset()
		GameState.begin_run(s)
		assert_true(SaveManager.save_to_slot(TEST_SLOT), "запись сида %d" % s)
		GameState.reset()
		var env := SaveManager.load_from_slot(TEST_SLOT)
		var restored: int = -1
		if env != null and env.run_state != null:
			restored = env.run_state.master_seed
		assert_eq(restored, s, "сид %d пережил JSON-роундтрип" % s)
		assert_eq(RouteGraph.generate(restored).serialize(), RouteGraph.generate(s).serialize(), "граф восстановленного сида совпадает @ %d" % s)
	SaveManager.delete_slot(TEST_SLOT)


func test_every_step_has_2_to_3_children() -> void:
	## UX-контракт ADR-008: «обычно 2–3 варианта» на каждом шаге. Исключение —
	## предпоследний ряд: единственный GUARDIAN (ADR-008 §2) схлопывает выбор,
	## узлы, ведущие к нему, имеют ровно 1 ребёнка — это финал, не тупик.
	for s: int in 300:
		var g := RouteGraph.generate(s)
		for node: RouteGraph.RouteNodeData in g.nodes:
			if node.index == g.guardian_index:
				continue
			if node.children.size() == 1 and node.children[0] == g.guardian_index:
				continue  # предпоследний ряд: выбор схлопывается на финале
			assert_between(node.children.size(), 2, 3, "дети узла @ сид %d узел %d" % [s, node.index])


func test_node_count_between_12_and_17() -> void:
	## ADR-008: 12-17 узлов на карте, 7 рядов.
	for s: int in 300:
		var g := RouteGraph.generate(s)
		assert_between(g.node_count(), 12, 17, "всего узлов @ %d" % s)
		var rows: Array[int] = []
		for _d: int in RouteGraph.ROW_COUNT:
			rows.append(0)
		for node: RouteGraph.RouteNodeData in g.nodes:
			rows[node.row] += 1
		assert_eq(rows[0], 1, "ряд 0 = START @ %d" % s)
		assert_eq(rows[RouteGraph.ROW_COUNT - 1], 1, "ряд 6 = GUARDIAN @ %d" % s)
		for d: int in range(1, RouteGraph.ROW_COUNT - 1):
			assert_between(rows[d], 2, 3, "ряд %d @ %d" % [d, s])


func test_start_has_distinct_options() -> void:
	## «2-3 видимых варианта за шаг» с самого старта (SPEC-03 §1.1).
	for s: int in 300:
		var g := RouteGraph.generate(s)
		var children: PackedInt32Array = g.children_of(g.start_index)
		assert_between(children.size(), 2, 3, "вариантов на старте @ %d" % s)
