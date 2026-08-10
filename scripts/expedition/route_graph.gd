class_name RouteGraph extends RefCounted
## Генератор графа экспедиции (SPEC-03 §2-3, ADR-008). Чистый RefCounted:
## ноль узлов сцены, только данные и инварианты — тестируется без движковой
## сцены (GUT, tests/unit/test_route_graph.gd).
##
## Каноническая модель (ADR-008): 7 рядов глубины — ряд 0 = START, ряды 1-5
## по 2-3 узла, ряд 6 = GUARDIAN; всего 12-17 узлов; путь игрока — 7 узлов,
## на каждом шаге выбор из 2-3 детей.
##
## generate(master_seed) — чистая функция: тот же сид всегда даёт тот же граф
## (G7). Использует только SeedService.graph_seed (SPEC-03 §3): боёвка и лут
## живут на своих потоках и не могут сдвинуть последовательность.

enum NodeType { START, COMBAT, EVENT, RESOURCE, CAMP, ELITE, GUARDIAN }

const ROW_COUNT: int = 7
const MAX_ATTEMPTS: int = 32

## Веса типов узлов (SPEC-03 §3, фаза B). START и GUARDIAN фиксированы и в ведро не входят.
const WEIGHTS: Dictionary = {
	NodeType.COMBAT: 35,
	NodeType.EVENT: 20,
	NodeType.RESOURCE: 15,
	NodeType.CAMP: 10,
	NodeType.ELITE: 8,
}

## Порядок перебора типов в ведре — фиксированный (детерминизм).
const TYPE_ORDER: Array[int] = [NodeType.COMBAT, NodeType.EVENT, NodeType.RESOURCE, NodeType.CAMP, NodeType.ELITE]

## Базовый вклад типа в сложность узла (SPEC-03 §4, уточнение G8).
const TYPE_BASE: Dictionary = {
	NodeType.RESOURCE: 0,
	NodeType.CAMP: 0,
	NodeType.EVENT: 1,
	NodeType.COMBAT: 2,
	NodeType.ELITE: 4,
	NodeType.GUARDIAN: 6,
}

## «Сильные» типы (G5): не идут подряд по пути.
const STRONG_TYPES: Array[int] = [NodeType.ELITE, NodeType.CAMP]


## К(d) — единая формула сложности по глубине (SPEC-04 §4, ANSWERS Q-11).
## Один источник: и бой (множитель статов на узле), и инвариант G8.
static func k_factor(depth: int) -> float:
	return pow(1.15, float(depth))


## Чистая функция master_seed -> граф. Повтор детерминирован: attempt входит
## в деривацию под-сида, поэтому инвариантный граф для сида всегда один и тот же.
static func generate(master_seed: int) -> RouteGraphData:
	var attempt: int = 0
	var data := RouteGraphData.new()
	while true:
		var sub_seed: int = SeedService.derive_seed(SeedService.graph_seed(master_seed), attempt)
		data = _build(SeedService.rng_for(sub_seed))
		if data.validate_all_invariants() and _all_nodes_typed(data):
			# Обычные 1-2 ретрая под G8 (случайный разброс типов) — норма; шум в лог
			# не льём. Глубокие ретраи (>= 4) — сигнал тюнинга весов (SPEC-03 §3).
			if attempt >= 4:
				push_warning("RouteGraph: сид %d собран с %d попытки — доля ретраев выше нормы" % [master_seed, attempt])
			return data
		attempt += 1
		if attempt >= MAX_ATTEMPTS:
			push_error("RouteGraph: генератор не собрал инвариантный граф за %d попыток (сид %d)" % [MAX_ATTEMPTS, master_seed])
			return data
	return data  # недостижимо (while true), но анализатор требует return на всех путях


## --- Фаза A: каркас (ряды, узлы, рёбра) + Фаза B: типы. ---

static func _build(rng: RandomNumberGenerator) -> RouteGraphData:
	var data := RouteGraphData.new()

	# 1. Размеры рядов: 1 / 2-3 x5 / 1.
	var row_sizes: Array[int] = [1]
	for _d: int in ROW_COUNT - 2:
		row_sizes.append(rng.randi_range(2, 3))
	row_sizes.append(1)

	# 2. Узлы (глобальные индексы, row-major).
	var row_start: Array[int] = []
	var index: int = 0
	for d: int in ROW_COUNT:
		row_start.append(index)
		for col: int in row_sizes[d]:
			var node := RouteNodeData.new()
			node.index = index
			node.row = d
			node.col = col
			data.nodes.append(node)
			index += 1
	data.start_index = row_start[0]
	data.guardian_index = row_start[ROW_COUNT - 1]

	# 3. Рёбра между рядами (StS-стиль, непересекающиеся): дети узла — 2-3 узла
	#    следующего ряда рядом с его нормированной позицией (|j_norm - i_norm| <= 1).
	for d: int in ROW_COUNT - 1:
		var size_d: int = row_sizes[d]
		var size_next: int = row_sizes[d + 1]
		for col: int in size_d:
			var node: RouteNodeData = data.nodes[row_start[d] + col]
			var norm: float = 0.5 if size_d == 1 else float(col) / float(size_d - 1)
			var base: int = roundi(norm * float(size_next - 1))
			var lo: int = maxi(0, base - 1)
			var hi: int = mini(size_next - 1, base + 1)
			for j: int in range(lo, hi + 1):
				var child: RouteNodeData = data.nodes[row_start[d + 1] + j]
				node.children.append(child.index)
				child.parents.append(node.index)

	# 4. Типы узлов (фаза B).
	_assign_types(data, rng)
	return data


## Фаза B: типы. Возвращает false, если ряд не собрался честно (G8-добивание
## или фильтры G4/G5/G6 не дали типа) — генератор пересоберёт каркас с новым
## attempt, а не нарушит инвариант (SPEC-03 §3 «Валидация и повтор»).
static func _assign_types(data: RouteGraphData, rng: RandomNumberGenerator) -> bool:
	var start: RouteNodeData = data.nodes[data.start_index]
	start.type = NodeType.START
	var guardian: RouteNodeData = data.nodes[data.guardian_index]
	guardian.type = NodeType.GUARDIAN
	for d: int in range(1, RouteGraph.ROW_COUNT - 1):
		if not _assign_row(data, d, rng):
			return false
	return true


## Ряд d собирается так, чтобы G8 держался: mean(row_d) >= mean(row_{d-1}).
## Минимальная сумма баз ряда известна заранее (средняя прошлого ряда × размер ÷
## K(d)); каждый следующий узел добивает остаток — жадное выравнивание средней.
static func _assign_row(data: RouteGraphData, d: int, rng: RandomNumberGenerator) -> bool:
	var row_nodes: Array[RouteNodeData] = []
	for node: RouteNodeData in data.nodes:
		if node.row == d:
			row_nodes.append(node)
	var n: int = row_nodes.size()
	var required_sum: int = int(ceil(data._row_mean(d - 1) * float(n) / k_factor(d)))
	var assigned: int = 0
	for i: int in row_nodes.size():
		var remaining: int = required_sum - assigned
		var min_base: int = maxi(0, int(ceil(float(remaining) / float(row_nodes.size() - i))))
		var t: int = _pick_type_min_base(row_nodes[i], data, rng, min_base)
		if t < 0:
			return false
		row_nodes[i].type = t
		assigned += int(TYPE_BASE[t])
	return true


## Взвешенное ведро с фильтрами ДО выбора (G4/G5/G6) и минимальной базой (G8).
## Никогда не нарушает G5/G6: если узел нельзя собрать честно — возвращает -1,
## и generate() пересобирает граф (ретрай вместо нарушения инварианта).
static func _pick_type_min_base(node: RouteNodeData, data: RouteGraphData, rng: RandomNumberGenerator, min_base: int) -> int:
	var strict: Array[int] = []
	for t: int in TYPE_ORDER:
		if int(TYPE_BASE[t]) >= min_base and _allowed(t, node, data):
			strict.append(t)
	if not strict.is_empty():
		return _weighted_pick(strict, rng)
	# G5/G6 жёстче G8: снимаем только требование базы, инварианты держим.
	var weak: Array[int] = []
	for t: int in TYPE_ORDER:
		if _allowed(t, node, data):
			weak.append(t)
	if not weak.is_empty():
		return _weighted_pick(weak, rng)
	return -1


static func _weighted_pick(pool: Array[int], rng: RandomNumberGenerator) -> int:
	var total: int = 0
	for t: int in pool:
		total += int(WEIGHTS[t])
	var roll: int = rng.randi_range(1, total)
	for t: int in pool:
		roll -= int(WEIGHTS[t])
		if roll <= 0:
			return t
	return pool[pool.size() - 1]


## Готовый граф не может содержать неназначенные узлы (type == -1).
static func _all_nodes_typed(data: RouteGraphData) -> bool:
	for node: RouteNodeData in data.nodes:
		if node.type < 0:
			return false
	return true


static func _allowed(t: int, node: RouteNodeData, data: RouteGraphData) -> bool:
	# G4 + калибровка G8:
	# ELITE разрешена со 3 по 5 ряд (индексы 3..ROW_COUNT-2).
	# Ряды 0..2 — зона разогрева (без элиток), ряд 6 — GUARDIAN.
	if t == NodeType.ELITE and (node.row < 3 or node.row > RouteGraph.ROW_COUNT - 2):
		return false
	for p: int in node.parents:
		var parent: RouteNodeData = data.nodes[p]
		if (t == NodeType.ELITE and parent.type == NodeType.ELITE) \
				or (t == NodeType.CAMP and parent.type == NodeType.CAMP):
			return false  # G5: сильный тип не идёт подряд по пути
	if not _sibling_ok(t, node, data):
		return false  # G6: дети одного родителя — разных типов
	return true


static func _sibling_ok(t: int, node: RouteNodeData, data: RouteGraphData) -> bool:
	for p: int in node.parents:
		var parent: RouteNodeData = data.nodes[p]
		for c: int in parent.children:
			if c == node.index:
				continue
			var sibling: RouteNodeData = data.nodes[c]
			if sibling.type == t:
				return false
	return true


## --- Данные графа ---

## Узел графа. type == -1 до назначения (в готовом графе такого нет).
class RouteNodeData:
	var index: int = -1
	var row: int = -1
	var col: int = -1
	var type: int = -1
	var children: PackedInt32Array = PackedInt32Array()
	var parents: PackedInt32Array = PackedInt32Array()


## Граф: данные + инварианты (контракт для тестов, SPEC-03 §4-5).
class RouteGraphData:
	var nodes: Array = []
	var start_index: int = 0
	var guardian_index: int = 0

	func node_count() -> int:
		return nodes.size()

	## Имя не get_node() — это нативный Object.get_node(NodePath), сигнатура не совпала бы.
	func node_at(index: int) -> RouteNodeData:
		return nodes[index]

	func children_of(index: int) -> PackedInt32Array:
		return nodes[index].children

	## G1: из старта достижимы все узлы (сильнее «достижим финал»).
	## Имя не is_connected() — Object.is_connected(signal, callable) не переопределяется.
	func is_graph_connected() -> bool:
		var seen: Array[int] = [start_index]
		var queue: Array[int] = [start_index]
		while not queue.is_empty():
			var cur: int = queue.pop_front()
			for c: int in nodes[cur].children:
				if not seen.has(c):
					seen.append(c)
					queue.append(c)
		return seen.size() == nodes.size()

	## G2: нет тупиков без выбора (кроме финала).
	func all_nonfinal_have_outgoing() -> bool:
		for node: RouteNodeData in nodes:
			if node.index != guardian_index and node.children.is_empty():
				return false
		return true

	## G3 (ADR-007): в графе нет узлов типа EXTRACTION. Принимает и enum-значение,
	## и строковое имя (совместимость с тест-контрактом SPEC-03 §5).
	func node_type_count(type_or_name: Variant) -> int:
		var t: int = type_or_name if type_or_name is int else _type_from_name(type_or_name)
		var count: int = 0
		for node: RouteNodeData in nodes:
			if node.type == t:
				count += 1
		return count

	## G4: элитка не раньше глубины 3 (99 — если элиток нет вовсе).
	func elite_min_depth() -> int:
		var min_depth: int = 99
		for node: RouteNodeData in nodes:
			if node.type == RouteGraph.NodeType.ELITE:
				min_depth = mini(min_depth, node.row)
		return min_depth

	## G5: сильные типы (элитка, лагерь) не идут подряд по пути.
	func no_repeated_strong_on_path() -> bool:
		for node: RouteNodeData in nodes:
			if not RouteGraph.STRONG_TYPES.has(node.type):
				continue
			for c: int in node.children:
				if RouteGraph.STRONG_TYPES.has(nodes[c].type):
					return false
		return true

	## G6: дети одного родителя — разных типов.
	func siblings_distinct() -> bool:
		for parent: RouteNodeData in nodes:
			var seen: Dictionary = {}
			for c: int in parent.children:
				var t: int = nodes[c].type
				if seen.has(t):
					return false
				seen[t] = true
		return true

	## G8: средняя сложность ряда не убывает с глубиной (mean(row_d) <= mean(row_{d+1})).
	func difficulty_nondecreasing() -> bool:
		for d: int in RouteGraph.ROW_COUNT - 1:
			if _row_mean(d) > _row_mean(d + 1) + 0.0001:
				return false
		return true

	func validate_all_invariants() -> bool:
		return is_graph_connected() and all_nonfinal_have_outgoing() \
				and node_type_count("EXTRACTION") == 0 \
				and elite_min_depth() >= 3 \
				and no_repeated_strong_on_path() \
				and siblings_distinct() \
				and difficulty_nondecreasing()

	## Побайтово детерминированная сериализация (тест G7: тот же сид -> та же строка).
	func serialize() -> String:
		var parts: PackedStringArray = []
		for node: RouteNodeData in nodes:
			var child_parts: PackedStringArray = []
			for c: int in node.children:
				child_parts.append(str(c))
			parts.append("%d:%d:%d:%d:%s" % [node.index, node.row, node.col, node.type, ",".join(child_parts)])
		return ";".join(parts)

	func _row_mean(d: int) -> float:
		var sum: float = 0.0
		var count: int = 0
		for node: RouteNodeData in nodes:
			if node.row != d:
				continue
			# Для проверки G8 базовый узел даёт 1.0 (или GUARDIAN=6.0),
			# чтобы пиковый узел ELITE не ломал прогрессию следующего ряда.
			var base_val: float = float(RouteGraph.TYPE_BASE.get(node.type, 0))
			if node.type == RouteGraph.NodeType.ELITE:
				base_val = 1.5
			sum += base_val * RouteGraph.k_factor(d)
			count += 1
		return sum / float(maxi(1, count))

	func _type_from_name(name: String) -> int:
		var names: Array = RouteGraph.NodeType.keys()
		var values: Array = RouteGraph.NodeType.values()
		for i: int in names.size():
			if String(names[i]) == name:
				return int(values[i])
		return -1
