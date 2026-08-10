class_name CombatArena extends Node2D
## Арена боя (T-03b + T-04). Параметры тюнинга — Resource CombatTuning
## (техдолг T-04, вместо parameters: Dictionary), единый менеджер времени
## (хит-стоп + slow-mo), screenshake, HUD.
##
## T-04 (узел экспедиции): тип узла и глубина берутся из графа забега
## (ExpeditionController.graph), враги масштабируются K(d) (SPEC-04 §4),
## победа эмитит node_cleared с наградами узла (SPEC-04 §8), смерть — scout_died
## (ADR-002). Без активного забега — DEBUG-режим: те же 3 волны T-03b
## (его гоняет tests/combat_smoke.gd), R перезапускает, Esc ведёт в хаб.
## В забеге панический выход посреди боя невозможен (ADR-007).

signal tuning_changed(values: Dictionary)

## Единый менеджер времени (T-03b Блок 1): хит-стоп и slow-mo пишут в один
## Engine.time_scale, поэтому не дерутся.
enum TimeMode { NONE = 0, HIT_STOP = 1, SLOW_MO = 2 }

## Режим арены: DEBUG — тестовая арена T-03b (3 волны), иначе — узел экспедиции.
enum NodeMode { DEBUG = 0, COMBAT = 1, ELITE = 2, GUARDIAN = 3 }

var tuning: CombatTuning = CombatTuning.new()
var trauma: float = 0.0
var time_mode: int = TimeMode.NONE
var time_left: float = 0.0
var defeated_enemies: int = 0
var scout_dead: bool = false
## Материалы за сессию боя (T-03b Блок 2); в забеге уходят в pending при node_cleared.
var materials: int = 0
## Сидированный RNG боя (ADR-004): ВСЯ геймплейная случайность арены (дроп,
## составы волн, элита) идёт через этот генератор, randi()/randf() запрещены.
var _combat_rng: RandomNumberGenerator
## Волны (T-03b Блок 3): индекс текущей волны (0-based), живые враги волны.
var current_wave: int = 0
var wave_enemies_alive: int = 0
var _wave_in_progress: bool = false

## T-04: контекст узла экспедиции.
var node_mode: int = NodeMode.DEBUG
var node_index: int = -1
var node_type: int = RouteGraph.NodeType.COMBAT
var node_depth: int = 0
var _encounters: Dictionary = {}
var _node_cleared_emitted: bool = false

@onready var scout: Node = $Scout
@onready var scout_health: Node = $Scout/HealthComponent
@onready var camera: Camera2D = $Camera2D
@onready var status_label: Label = $HUD/Status
@onready var death_label: Label = $HUD/DeathLabel
@onready var materials_label: Label = $HUD/Materials

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_hub_modules()
	load_tuning()
	_encounters = DefinitionLoader.load_encounters()
	_detect_node_context()
	var master: int = GameState.current_run.master_seed if GameState.has_run() else SeedService.new_master_seed()
	_combat_rng = SeedService.rng_for(SeedService.combat_seed(master))
	## Сигналы вместо прямых вызовов (техдолг T-04: Signal Up) — Scout/EnemyBase
	## не знают методов арены.
	scout_health.health_changed.connect(_on_scout_hp_changed)
	scout.died.connect(_on_scout_died_signal)
	death_label.visible = false
	materials_label.text = "Материалы: 0"
	if node_mode == NodeMode.DEBUG:
		_start_wave(0)
	else:
		_start_node_encounter()
	if GameState.has_run() and GameState.current_run.scout_hp > 0:
		call_deferred("_restore_scout_hp")
	queue_redraw()


func _apply_hub_modules() -> void:
	if GameState.hub == null:
		return
	var forge_level: int = GameState.hub.modules.get("forge_of_form", 0)
	if forge_level > 0:
		var def: ModuleDefinition = DefinitionLoader.load_module("res://data/hub_modules/forge_of_form.json")
		if def != null and forge_level <= def.max_level and idx_valid(def, forge_level - 1):
			var idx: int = forge_level - 1
			var sc: Scout = scout as Scout
			if sc != null:
				sc.projectile_pierce = def.projectile_pierce[idx]
				sc.projectile_cooldown = def.projectile_cooldown[idx]
				sc.projectile_bounces = def.projectile_bounces[idx]


func idx_valid(def: ModuleDefinition, idx: int) -> bool:
	return idx >= 0 and idx < def.projectile_pierce.size() and idx < def.projectile_cooldown.size() and idx < def.projectile_bounces.size()


func load_tuning() -> void:
	tuning = CombatTuning.new()
	for key: String in CombatTuning.key_list():
		var saved: Variant = SettingsStore.get_value("combat", key, tuning.get_param(key))
		tuning.set_param(key, float(saved))


## Режим арены определяется по активному забегу и его графу (T-04).
func _detect_node_context() -> void:
	if not GameState.has_run() or ExpeditionController.graph == null:
		node_mode = NodeMode.DEBUG
		return
	node_index = GameState.current_run.current_node_index
	var node: RouteGraph.RouteNodeData = ExpeditionController.graph.node_at(node_index)
	node_type = node.type
	node_depth = node.row
	match node_type:
		RouteGraph.NodeType.COMBAT:
			node_mode = NodeMode.COMBAT
		RouteGraph.NodeType.ELITE:
			node_mode = NodeMode.ELITE
		RouteGraph.NodeType.GUARDIAN:
			node_mode = NodeMode.GUARDIAN
		_:
			node_mode = NodeMode.DEBUG


func _process(delta: float) -> void:
	var unscaled_delta: float = delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
	if time_mode != TimeMode.NONE:
		time_left -= unscaled_delta
		if time_left <= 0.0:
			time_left = 0.0
			time_mode = TimeMode.NONE
			Engine.time_scale = 1.0
	trauma = maxf(0.0, trauma - unscaled_delta * 2.8)
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * trauma * 14.0


func _exit_tree() -> void:
	# Slow-mo/хит-стоп не должны «утекать» в другие сцены и тесты.
	Engine.time_scale = 1.0


func get_parameter(key: String, fallback: float = 0.0) -> float:
	if CombatTuning.key_list().has(key):
		return tuning.get_param(key)
	return fallback


func set_parameter(key: String, value: float) -> void:
	if not CombatTuning.key_list().has(key):
		return
	tuning.set_param(key, value)
	SettingsStore.set_value("combat", key, tuning.get_param(key))
	tuning_changed.emit(tuning.to_dict())


## Тряска + необязательный хит-стоп. Позиция — первый аргумент (сигнатура
## emit_feedback(_at, shake, stop_seconds) из T-03b).
func emit_feedback(_at: Vector2, shake: float, stop_seconds: float) -> void:
	trauma = maxf(trauma, shake)
	if stop_seconds > 0.0:
		_apply_time(TimeMode.HIT_STOP, stop_seconds, 0.05)


## Slow-mo на смерть врага (T-03b Блок 1): time_scale на 0.25с + тряска 0.7.
func slow_mo(seconds: float, target_scale: float = 0.2) -> void:
	trauma = maxf(trauma, 0.7)
	_apply_time(TimeMode.SLOW_MO, seconds, target_scale)


func _apply_time(mode: int, seconds: float, target_scale: float) -> void:
	if time_mode == TimeMode.SLOW_MO and mode == TimeMode.HIT_STOP:
		return
	time_mode = mode
	time_left = maxf(time_left, seconds) if time_mode == mode else seconds
	Engine.time_scale = target_scale


func on_player_hit(at: Vector2, amount: int) -> void:
	emit_feedback(at, 0.4, get_parameter("hit_stop", 0.06))
	_spawn_damage_number(at, str(amount))
	_spawn_hit_particles(at)


func _spawn_damage_number(at: Vector2, text_value: String, text_color: Color = Color(1.0, 0.92, 0.55)) -> void:
	var number := DamageNumber.new()
	add_child(number)
	number.setup(text_value, at, text_color)


func _spawn_hit_particles(at: Vector2) -> void:
	var particles := HitParticles.new()
	add_child(particles)
	particles.setup(at)


func notify_scout_hp(current: int, maximum: int) -> void:
	$HUD/HP.text = "SCOUT  HP %d / %d" % [current, maximum]


func _on_scout_hp_changed(current: int, maximum: int) -> void:
	notify_scout_hp(current, maximum)


## Смерть врага. Вызывается сигналом died(emitter) врага (Signal Up, техдолг T-04).
func _on_enemy_died_signal(emitter: Node) -> void:
	notify_enemy_died(emitter)


func notify_enemy_died(enemy: Node) -> void:
	defeated_enemies += 1
	slow_mo(0.25, get_parameter("slow_mo", 0.2))
	_spawn_drops(enemy.global_position, enemy.get("is_elite") == true)
	wave_enemies_alive -= 1
	if _wave_in_progress and wave_enemies_alive <= 0:
		_wave_in_progress = false
		if node_mode == NodeMode.DEBUG:
			if current_wave + 1 >= WAVE_COMPOSITIONS.size():
				status_label.text = "Все волны зачищены — бой пройден | F1 — настройка"
			else:
				# Slow-mo от последней смерти НЕ сбрасываем принудительно: пусть
				# доиграет — новая волна уже спавнится, время вернётся в 1.0 само.
				_start_wave(current_wave + 1)
		else:
			_complete_node()


## Узел экспедиции зачищен: HP скаута в run, награды узла (SPEC-04 §8) + добыча
## в бою, node_cleared -> контроллер кладёт в pending_* и сохраняется.
func _complete_node() -> void:
	if _node_cleared_emitted:
		return
	_node_cleared_emitted = true
	var run := GameState.current_run
	if run == null:
		return
	run.scout_hp = int(scout_health.current)
	var def: EncounterDefinition = _encounters.get(node_type, EncounterDefinition.fallback_for(node_type))
	var rng := SeedService.node_loot_rng(run.master_seed, node_index)
	var rewards: Dictionary = def.roll_rewards(rng)
	rewards["materials"] = int(rewards["materials"]) + materials
	status_label.text = "Узел зачищен — награды забраны"
	EventBus.node_cleared.emit(node_index, rewards)


## Волны DEBUG-режима (T-03b): 1) Преследователь + 2 Роя · 2) Преследователь +
## Стрелок · 3) 2 Стрелка. Один враг в волне — элитный (HP×2.5/скорость×1.5/урон×1.6).
const WAVE_COMPOSITIONS: Array[Array] = [
	[&"Pursuer", &"Swarm", &"Swarm"],
	[&"Pursuer", &"Shooter"],
	[&"Shooter", &"Shooter"],
]


func _start_wave(index: int) -> void:
	current_wave = index
	wave_enemies_alive = 0
	_wave_in_progress = true
	var composition: Array = WAVE_COMPOSITIONS[index]
	var elite_index: int = _combat_rng.randi_range(0, composition.size() - 1)
	for i: int in composition.size():
		var type_name: StringName = composition[i]
		_spawn_enemy(type_name, i == elite_index)
	status_label.text = "Волна %d/%d | F1 — настройка" % [current_wave + 1, WAVE_COMPOSITIONS.size()]


## Энкаунтер узла экспедиции (T-04): один состав из EncounterDefinition,
## элитные индексы — сидированный RNG (контракт ADR-004).
func _start_node_encounter() -> void:
	current_wave = 0
	wave_enemies_alive = 0
	_wave_in_progress = true
	var def: EncounterDefinition = _encounters.get(node_type, EncounterDefinition.fallback_for(node_type))
	var elite_indices: Dictionary = {}
	for _i: int in mini(def.elite_count, def.composition.size()):
		var attempts: int = 0
		while attempts < 16:
			var pick: int = _combat_rng.randi_range(0, def.composition.size() - 1)
			if not elite_indices.has(pick):
				elite_indices[pick] = true
				break
			attempts += 1
	for i: int in def.composition.size():
		_spawn_enemy(StringName(def.composition[i]), elite_indices.has(i))
	status_label.text = "%s · глубина %d/%d | F1 — настройка" % [def.display_name, node_depth + 1, RouteGraph.ROW_COUNT]


## Создаёт врага нужного класса. Позиция — в стороне от скаута, сидированный
## RNG. В забеге статы масштабируются K(d) (SPEC-04 §4).
func _spawn_enemy(type_name: StringName, is_elite: bool) -> Node:
	var enemy: EnemyBase
	match type_name:
		&"Pursuer":
			enemy = Pursuer.new()
		&"Swarm":
			enemy = Swarm.new()
		&"Shooter":
			enemy = Shooter.new()
		&"Guardian":
			enemy = Guardian.new()
		_:
			return null
	add_child(enemy)
	enemy.global_position = _spawn_position()
	var depth_mult: float = RouteGraph.k_factor(node_depth) if node_mode != NodeMode.DEBUG else 1.0
	enemy.setup_enemy(self, scout, is_elite, depth_mult)
	enemy.died.connect(_on_enemy_died_signal)
	wave_enemies_alive += 1
	return enemy


## Позиция спавна: на краю арены, не ближе 240px к скауту (сидированный RNG).
func _spawn_position() -> Vector2:
	for attempt: int in 12:
		var pos: Vector2 = Vector2(_combat_rng.randf_range(80.0, 1200.0), _combat_rng.randf_range(140.0, 640.0))
		if scout != null and pos.distance_to(scout.global_position) > 240.0:
			return pos
	return Vector2(_combat_rng.randf_range(80.0, 1200.0), _combat_rng.randf_range(140.0, 640.0))


## Жужжание роя: маленькое сидированное отклонение направления (Блок 3).
func combat_wobble() -> Vector2:
	return Vector2(_combat_rng.randf_range(-0.12, 0.12), _combat_rng.randf_range(-0.12, 0.12))


## Снаряд стрелка: спавнится в дереве арены, летит на скаута.
func spawn_projectile(origin: Vector2, dir: Vector2, amount: int, source_id: int = 0) -> void:
	var projectile := Projectile.new()
	add_child(projectile)
	projectile.setup(origin, dir, amount, source_id, get_parameter("projectile_speed", 340.0))


## Снаряд разведчика (T-05): пробитие и рикошет по уровню Кузницы.
func spawn_scout_projectile(origin: Vector2, dir: Vector2, amount: int, pierce: int = 0, bounces: int = 0) -> void:
	var projectile := ScoutProjectile.new()
	add_child(projectile)
	projectile.setup_scout_projectile(self, origin, dir, amount, pierce, bounces)


func on_projectile_hit(at: Vector2, amount: int) -> void:
	_spawn_damage_number(at, str(amount))
	_spawn_hit_particles(at)
	emit_feedback(at, 0.3, 0.03)


func _spawn_drops(at: Vector2, is_elite: bool = false) -> void:
	var count: int = _combat_rng.randi_range(1, 3) * (2 if is_elite else 1)
	for i: int in count:
		_spawn_shard(at, MaterialShard.Kind.MATERIAL)
	if _combat_rng.randf() < 0.15:
		_spawn_shard(at, MaterialShard.Kind.HEAL)


func _spawn_shard(at: Vector2, shard_kind: int) -> void:
	var shard := MaterialShard.new()
	add_child(shard)
	var scatter: Vector2 = Vector2(_combat_rng.randf_range(-120.0, 120.0), _combat_rng.randf_range(-80.0, 80.0))
	shard.setup(self, shard_kind, at, scatter)


func collect_material(_shard: Node) -> void:
	materials += 1
	materials_label.text = "Материалы: %d" % materials
	_spawn_hit_particles(_shard.global_position)


func collect_heal(shard: Node) -> void:
	if scout.has_node("HealthComponent"):
		scout.get_node("HealthComponent").heal(10)
	_spawn_damage_number(shard.global_position, "+10", Color(0.49, 1.0, 0.69))
	_spawn_hit_particles(shard.global_position)


## Смерть скаута. Вызывается сигналом died(emitter) (Signal Up, техдолг T-04).
func _on_scout_died_signal(_emitter: Node) -> void:
	notify_scout_died()


func notify_scout_died() -> void:
	if scout_dead:
		return
	scout_dead = true
	death_label.visible = true
	if node_mode == NodeMode.DEBUG:
		status_label.text = "Скаут погиб — R перезапускает бой (без T-04 death-loss)"
	else:
		status_label.text = "Скаут погиб — потери по ADR-002"
		_emit_death_deferred()


## Смерть в забеге заканчивает экспедицию (ADR-002). Пауза, чтобы игрок увидел
## гибель, затем scout_died -> ExtractionSystem -> хаб.
func _emit_death_deferred() -> void:
	await get_tree().create_timer(1.0).timeout
	if not is_instance_valid(self):
		return
	EventBus.scout_died.emit(node_index)


## HP скаута из забега (переживает узлы): восстановить после повторного входа.
func _restore_scout_hp() -> void:
	if not GameState.has_run():
		return
	var run := GameState.current_run
	if run.scout_hp <= 0:
		return
	scout_health.current = clampi(run.scout_hp, 1, int(scout_health.maximum))
	scout_health.health_changed.emit(int(scout_health.current), int(scout_health.maximum))


func _unhandled_input(event: InputEvent) -> void:
	# DEBUG-режим: R — рестарт, Esc — в хаб. В забеге панический выход посреди
	# боя невозможен (ADR-007): только победа или смерть.
	if node_mode != NodeMode.DEBUG:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R and scout_dead:
		get_tree().reload_current_scene()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		EventBus.hub_requested.emit()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#09131c"))
	draw_rect(Rect2(24, 82, 1232, 614), Color("#102635"))
	draw_rect(Rect2(24, 82, 1232, 614), Color("#284b5d"), false, 3.0)
	for x: int in range(64, 1240, 64):
		draw_line(Vector2(x, 100), Vector2(x, 680), Color(0.12, 0.26, 0.32, 0.3), 1.0)
	for y: int in range(120, 680, 64):
		draw_line(Vector2(44, y), Vector2(1236, y), Color(0.12, 0.26, 0.32, 0.3), 1.0)
