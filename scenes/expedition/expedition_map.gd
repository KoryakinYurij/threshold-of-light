extends Control
## Карта экспедиции (SPEC-03 §6, T-04): игрок видит ВЕСЬ граф сразу — это
## «обещание честного выбора» (§1.1). Кликабельны только дети текущего узла,
## у каждого доступного узла подписан тип и оценка угрозы (промт §12:
## непрозрачной случайностью не наказываем). Пройденный путь подсвечен.
##
## После каждого очищенного узла — выбор «эвакуироваться / продолжить» с явными
## цифрами: сколько уносит сейчас и что теряет при смерти (ADR-007 §3, Q-06).
## Эвакуация — только после ≥2 узлов (Q-06). Победа над guardian — тоже выход.
##
## Состояние карты живёт в RunState, сцена перестраивается из него — поэтому
## возврат с арены (новый инстанс карты) рисует то же самое.

const ROW_TOP: float = 130.0
const ROW_BOTTOM: float = 600.0
const MAP_LEFT: float = 250.0
const MAP_RIGHT: float = 1030.0
const BTN_SIZE: float = 46.0

const TYPE_ABBREV: Dictionary = {
	RouteGraph.NodeType.START: "СТАРТ",
	RouteGraph.NodeType.COMBAT: "БОЙ",
	RouteGraph.NodeType.EVENT: "СОБ.",
	RouteGraph.NodeType.RESOURCE: "ЗАЛ.",
	RouteGraph.NodeType.CAMP: "ЛАГ.",
	RouteGraph.NodeType.ELITE: "ЭЛИТА",
	RouteGraph.NodeType.GUARDIAN: "СТРАЖ",
}

const TYPE_COLOR: Dictionary = {
	RouteGraph.NodeType.START: Color("#7dffb0"),
	RouteGraph.NodeType.COMBAT: Color("#ff6b6b"),
	RouteGraph.NodeType.EVENT: Color("#bfe8ff"),
	RouteGraph.NodeType.RESOURCE: Color("#ffd76a"),
	RouteGraph.NodeType.CAMP: Color("#9fe8c0"),
	RouteGraph.NodeType.ELITE: Color("#ff9d2e"),
	RouteGraph.NodeType.GUARDIAN: Color("#b26bd6"),
}

var graph: RouteGraph.RouteGraphData = null
var _row_sizes: Array[int] = []
var _buttons: Dictionary = {}
var _labels: Dictionary = {}
var _encounters: Dictionary = {}

var _hud_label: Label
var _resources_label: Label
var _status_label: Label
var _choice_panel: VBoxContainer
var _choice_text: Label
var _evacuate_button: Button

func _ready() -> void:
	EventBus.node_cleared.connect(_on_node_cleared)
	_encounters = DefinitionLoader.load_encounters()
	graph = ExpeditionController.graph
	_build_ui()
	_refresh()

func _process(_delta: float) -> void:
	queue_redraw()  # пульс текущего узла

func _build_ui() -> void:
	_hud_label = Label.new()
	_hud_label.position = Vector2(28, 16)
	_hud_label.add_theme_font_size_override("font_size", 20)
	add_child(_hud_label)

	_resources_label = Label.new()
	_resources_label.position = Vector2(700, 16)
	_resources_label.size = Vector2(552, 30)
	_resources_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_resources_label.add_theme_font_size_override("font_size", 18)
	add_child(_resources_label)

	_status_label = Label.new()
	_status_label.position = Vector2(28, 50)
	_status_label.size = Vector2(1224, 40)
	_status_label.add_theme_font_size_override("font_size", 16)
	add_child(_status_label)

	if graph != null:
		_row_sizes = []
		for _d: int in RouteGraph.ROW_COUNT:
			_row_sizes.append(0)
		for node: RouteGraph.RouteNodeData in graph.nodes:
			_row_sizes[node.row] += 1
		for node: RouteGraph.RouteNodeData in graph.nodes:
			_build_node_button(node)

	# Панель выбора «эвакуироваться / продолжить» (низ экрана).
	_choice_panel = VBoxContainer.new()
	_choice_panel.position = Vector2(330, 618)
	_choice_panel.size = Vector2(620, 96)
	_choice_panel.add_theme_constant_override("separation", 8)
	add_child(_choice_panel)
	_choice_text = Label.new()
	_choice_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_choice_text.add_theme_font_size_override("font_size", 14)
	_choice_panel.add_child(_choice_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_choice_panel.add_child(row)
	_evacuate_button = Button.new()
	_evacuate_button.custom_minimum_size = Vector2(380, 40)
	_evacuate_button.pressed.connect(_on_evacuate_pressed)
	row.add_child(_evacuate_button)
	_choice_panel.visible = false


func _build_node_button(node: RouteGraph.RouteNodeData) -> void:
	var pos := _node_pos(node)
	var btn := Button.new()
	btn.position = pos - Vector2(BTN_SIZE / 2.0, BTN_SIZE / 2.0)
	btn.size = Vector2(BTN_SIZE, BTN_SIZE)
	btn.text = str(TYPE_ABBREV.get(node.type, "?"))
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_stylebox_override("normal", _style(node.type, false))
	btn.add_theme_stylebox_override("hover", _style(node.type, true))
	btn.add_theme_stylebox_override("pressed", _style(node.type, true))
	btn.add_theme_stylebox_override("disabled", _style(node.type, false))
	btn.pressed.connect(func() -> void: _on_node_button_pressed(node.index))
	add_child(btn)
	_buttons[node.index] = btn

	var lbl := Label.new()
	lbl.position = Vector2(pos.x - 110.0, pos.y + BTN_SIZE / 2.0 + 2.0)
	lbl.size = Vector2(220, 44)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	add_child(lbl)
	_labels[node.index] = lbl


func _style(type: int, active: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var color: Color = TYPE_COLOR.get(type, Color.WHITE)
	sb.bg_color = Color(color, 0.14)
	sb.border_color = color if active else Color(color, 0.5)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 2.0
	sb.content_margin_right = 2.0
	return sb


func _node_pos(node: RouteGraph.RouteNodeData) -> Vector2:
	var y: float = ROW_TOP + float(node.row) * (ROW_BOTTOM - ROW_TOP) / float(RouteGraph.ROW_COUNT - 1)
	var size: int = _row_sizes[node.row] if node.row < _row_sizes.size() else 1
	var x: float = (MAP_LEFT + MAP_RIGHT) / 2.0 if size <= 1 \
			else MAP_LEFT + float(node.col) * (MAP_RIGHT - MAP_LEFT) / float(size - 1)
	return Vector2(x, y)


func _refresh() -> void:
	if graph == null or not GameState.has_run():
		return
	var run := GameState.current_run
	var node: RouteGraph.RouteNodeData = graph.node_at(run.current_node_index)
	var cleared: int = run.visited_nodes.size() - 1

	_hud_label.text = "ЭКСПЕДИЦИЯ · сид %d" % run.master_seed
	_resources_label.text = "Материалы %d  ·  Нест. %d  ·  Восп. %d" % [run.pending_materials, run.pending_unstable_loot, run.pending_memories]

	var available: PackedInt32Array = graph.children_of(run.current_node_index)
	if run.current_node_index == graph.start_index:
		_status_label.text = "Выберите первый узел маршрута (из %d)" % available.size()
	else:
		var cur_def: EncounterDefinition = _encounters.get(node.type, EncounterDefinition.fallback_for(node.type))
		_status_label.text = "Глубина %d/%d · %s — узел зачищен, выберите следующий" % [node.row + 1, RouteGraph.ROW_COUNT, cur_def.display_name]

	for index: Variant in _buttons:
		var btn: Button = _buttons[index]
		var lbl: Label = _labels[index]
		var can: bool = available.has(int(index))
		btn.disabled = not can
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0 if can else 0.3)
		lbl.modulate = Color(1.0, 1.0, 1.0, 1.0 if can else 0.4)
		lbl.text = _node_label_text(int(index), can)

	# Выбор «эвакуироваться / продолжить» (ADR-007): после любого очищенного узла.
	if node.type == RouteGraph.NodeType.GUARDIAN:
		_choice_text.text = "Страж побеждён! Добыча забрана полностью (100%)."
		_evacuate_button.text = "Завершить забег (забрать %d)" % run.pending_materials
		_evacuate_button.disabled = false
		_choice_panel.visible = true
	elif run.current_node_index == graph.start_index:
		_choice_panel.visible = false
	else:
		_choice_text.text = "Узел зачищен — глубина %d/%d\nЗабрать сейчас: Материалы %d · Нест. %d · Восп. %d\nПри смерти дальше: нестабильная добыча и половина воспоминаний пропадают" \
				% [node.row + 1, RouteGraph.ROW_COUNT, run.pending_materials, run.pending_unstable_loot, run.pending_memories]
		if cleared < 2:
			_evacuate_button.text = "Эвакуация после 2 узлов (зачищено: %d)" % cleared
			_evacuate_button.disabled = true
		else:
			_evacuate_button.text = "Эвакуироваться (забрать %d)" % run.pending_materials
			_evacuate_button.disabled = false
		_choice_panel.visible = true
	queue_redraw()


func _node_label_text(index: int, available_now: bool) -> String:
	var node := graph.node_at(index)
	var def: EncounterDefinition = _encounters.get(node.type, EncounterDefinition.fallback_for(node.type))
	if index == graph.start_index:
		return "Старт"
	if available_now:
		return "%s · %s" % [def.display_name, def.threat_text]
	return def.display_name


func _on_node_button_pressed(index: int) -> void:
	if graph == null or not GameState.has_run():
		return
	var run := GameState.current_run
	if not graph.children_of(run.current_node_index).has(index):
		return
	var node: RouteGraph.RouteNodeData = graph.node_at(index)
	EventBus.node_entered.emit(index, node.type)
	# Небоевые узлы разрешаются здесь же, на карте (SPEC-03 §6).
	if not _is_combat_type(node.type):
		_resolve_non_combat_node(index)


func _is_combat_type(type_value: int) -> bool:
	return type_value == RouteGraph.NodeType.COMBAT \
			or type_value == RouteGraph.NodeType.ELITE \
			or type_value == RouteGraph.NodeType.GUARDIAN


func _resolve_non_combat_node(index: int) -> void:
	var run := GameState.current_run
	var node: RouteGraph.RouteNodeData = graph.node_at(index)
	var def: EncounterDefinition = _encounters.get(node.type, EncounterDefinition.fallback_for(node.type))
	var rng := SeedService.node_loot_rng(run.master_seed, index)
	EventBus.node_cleared.emit(index, def.roll_rewards(rng))
	# _on_node_cleared обновит карту


func _on_node_cleared(_index: int, _rewards: Dictionary) -> void:
	_refresh()


func _on_evacuate_pressed() -> void:
	if not GameState.has_run():
		return
	# Порог Q-06: минимум 2 пройденных узла.
	if GameState.current_run.visited_nodes.size() - 1 < 2:
		return
	EventBus.extraction_requested.emit()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#080f16"))
	if graph == null or not GameState.has_run():
		return
	var run := GameState.current_run
	# Рёбра: приглушённые; от текущего узла к детям — яркие.
	for node: RouteGraph.RouteNodeData in graph.nodes:
		var from: Vector2 = _node_pos(node)
		var is_current: bool = node.index == run.current_node_index
		for c: int in node.children:
			var to: Vector2 = _node_pos(graph.node_at(c))
			if is_current:
				draw_line(from, to, Color("#ffd76a", 0.8), 3.0)
			else:
				draw_line(from, to, Color("#3a5568", 0.45), 2.0)
	# Пройденный путь.
	if run.visited_nodes.size() >= 2:
		var points := PackedVector2Array()
		for v: int in run.visited_nodes:
			points.append(_node_pos(graph.node_at(v)))
		draw_polyline(points, Color("#7dffb0", 0.75), 3.0)
	# Индикатор текущего узла (пульс).
	var cur: Vector2 = _node_pos(graph.node_at(run.current_node_index))
	draw_arc(cur, BTN_SIZE / 2.0 + 8.0 + sin(Time.get_ticks_msec() / 180.0) * 3.0, 0.0, TAU, 24, Color("#ffd76a", 0.7), 2.0)
