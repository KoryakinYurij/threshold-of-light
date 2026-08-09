class_name Guardian extends EnemyBase
## Страж (ANSWERS Q-13, SPEC-04 §11): Преследователь со статистикой ×3 HP как
## потолком + один новый телеграфируемый паттерн — РЫВОК — и свой силуэт.
## Фаз в Phase 1 нет; HP 90 фиксировано (Q-13: потолок ×3, не «толще»).
##
## FSM: IDLE -> SEEK -> TELEGRAPH -> LUNGE -> RECOVER. Рывок телеграфируется
## линией направления (как замах Преследователя, только сильнее) — честный
## телеграф, дэш с i-frames по-прежнему спасает.
## Наследует EnemyBase, а не Pursuer: переопределение членов родителя
## (state/attack_done/...) — parse error в GDScript.

enum State { IDLE, SEEK, TELEGRAPH, LUNGE, RECOVER }

const BASE_HP: int = 90            # 3 × 30 Преследователя (Q-13)
const BASE_SPEED: float = 140.0
const LUNGE_DAMAGE: int = 30
const LUNGE_SPEED: float = 520.0
const LUNGE_DURATION: float = 0.28
const ENGAGE_RANGE: float = 60.0
const CONTACT_RANGE: float = 34.0
const TELEGRAPH_SECONDS: float = 0.55
const RECOVER_SECONDS: float = 0.75

var state: State = State.IDLE
var state_elapsed: float = 0.0
var attack_done: bool = false
var attack_cooldown_left: float = 0.0
var lunge_direction: Vector2 = Vector2.UP
var lunge_flash: float = 0.0


func _ready() -> void:
	arena = get_parent()
	health.set_maximum(BASE_HP)
	queue_redraw()


func _physics_process(delta: float) -> void:
	tick_fx(delta)
	if dead:
		velocity = Vector2.ZERO
		return
	if target == null or not is_instance_valid(target) or target.get("dead") == true:
		velocity = Vector2.ZERO
		return
	state_elapsed += delta
	attack_cooldown_left = maxf(0.0, attack_cooldown_left - delta)
	lunge_flash = maxf(0.0, lunge_flash - delta)
	var distance: float = global_position.distance_to(target.global_position)
	match state:
		State.IDLE:
			_change_state(State.SEEK)
		State.SEEK:
			velocity = global_position.direction_to(target.global_position) * eff_speed(BASE_SPEED)
			move_and_slide()
			if distance <= ENGAGE_RANGE:
				_change_state(State.TELEGRAPH)
		State.TELEGRAPH:
			velocity = Vector2.ZERO
			lunge_direction = global_position.direction_to(target.global_position)
			if state_elapsed >= TELEGRAPH_SECONDS:
				_change_state(State.LUNGE)
		State.LUNGE:
			velocity = lunge_direction * LUNGE_SPEED
			move_and_slide()
			if not attack_done:
				var target_health: Node = find_health(target)
				if distance <= CONTACT_RANGE and target_health != null:
					attack_done = true
					var data := DamageData.new(LUNGE_DAMAGE, get_instance_id(), lunge_direction * 140.0)
					target_health.take_damage(data)
					arena.emit_feedback(target.global_position, 1.0, 0.12)
					lunge_flash = 0.2
			if state_elapsed >= LUNGE_DURATION:
				_change_state(State.RECOVER)
		State.RECOVER:
			velocity = Vector2.ZERO
			if state_elapsed >= RECOVER_SECONDS:
				attack_cooldown_left = 0.0
				_change_state(State.SEEK)
	queue_redraw()


func _change_state(next: State) -> void:
	state = next
	state_elapsed = 0.0
	attack_done = false
	queue_redraw()


func _fx_radius() -> float:
	return 22.0


func _draw() -> void:
	var alpha: float = 1.0
	if death_fade > 0.0:
		alpha = clampf(death_fade / DEATH_FADE, 0.0, 1.0)
	draw_circle(Vector2.ZERO, 22.0, Color("#b26bd6", alpha))
	draw_circle(Vector2.ZERO, 22.0, Color("#241035", alpha), false, 2.0)
	# Корона-«гребень»: силуэт, отличный от Преследователя (Q-13).
	draw_polygon(
		PackedVector2Array([Vector2(-14, -22), Vector2(-8, -34), Vector2(-2, -22), Vector2(4, -36), Vector2(10, -22), Vector2(16, -30), Vector2(14, -20)]),
		PackedColorArray([Color("#ffd76a", alpha)])
	)
	draw_line(Vector2.ZERO, Vector2(0, -26), Color("#ffe9a8", alpha), 3.0)
	draw_rect(Rect2(-22, -41, 44, 4), Color("#241035", alpha))
	draw_rect(Rect2(-22, -41, 44.0 * float(health.current) / float(maxi(1, health.maximum)), 4), Color("#ffd76a", alpha))
	if death_fade > 0.0:
		var p: float = 1.0 - death_fade / DEATH_FADE
		draw_circle(Vector2.ZERO, 22.0 + p * 22.0, Color(1.0, 0.95, 0.8, (1.0 - p) * 0.7), false, 4.0)
		return
	if state == State.TELEGRAPH:
		var pulse: float = 1.0 + sin(state_elapsed * 18.0) * 0.12
		draw_circle(Vector2.ZERO, 36.0 * pulse, Color("#ff3d81", 0.28), false, 4.0)
		draw_line(Vector2.ZERO, lunge_direction * 70.0, Color("#ff3d81"), 6.0)
	elif state == State.LUNGE or lunge_flash > 0.0:
		draw_line(-lunge_direction * 34.0, Vector2.ZERO, Color("#ffd76a", 0.35), 10.0)
		draw_circle(Vector2.ZERO, 30.0, Color("#ff4757", 0.4), false, 5.0)
	draw_fx()
