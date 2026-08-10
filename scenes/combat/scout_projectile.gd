class_name ScoutProjectile extends Area2D
## Снаряд разведчика (T-05 / SPEC-02).
## Поддерживает пробитие (pierce) и рикошет от стен (bounces).

const LIFE: float = 2.5
const RADIUS: float = 6.0

var direction: Vector2 = Vector2.RIGHT
var damage: int = 10
var speed: float = 450.0
var pierce_remaining: int = 0
var bounces_remaining: int = 0
var arena: Node = null

var _elapsed: float = 0.0
var _hit_areas: Array[Area2D] = []


func setup_scout_projectile(arena_node: Node, origin: Vector2, dir: Vector2, amount: int, pierce: int = 0, bounces: int = 0) -> void:
	arena = arena_node
	global_position = origin
	direction = dir.normalized()
	damage = amount
	pierce_remaining = pierce
	bounces_remaining = bounces
	speed = 450.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 8  # Enemy Hurtbox (EnemyBase.ENEMY_LAYER = 8)
	area_entered.connect(_on_area_entered)
	z_index = 40


func _physics_process(delta: float) -> void:
	var unscaled: float = delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
	_elapsed += unscaled
	if _elapsed >= LIFE:
		queue_free()
		return

	var next_pos: Vector2 = global_position + direction * speed * unscaled
	
	# Wall bounce check
	if bounces_remaining > 0:
		if next_pos.x <= 40.0 or next_pos.x >= 1240.0:
			direction.x = -direction.x
			bounces_remaining -= 1
			next_pos.x = clampf(next_pos.x, 41.0, 1239.0)
		if next_pos.y <= 100.0 or next_pos.y >= 680.0:
			direction.y = -direction.y
			bounces_remaining -= 1
			next_pos.y = clampf(next_pos.y, 101.0, 679.0)
	
	global_position = next_pos
	queue_redraw()


func _on_area_entered(area: Area2D) -> void:
	if _hit_areas.has(area) or not (area is Hurtbox):
		return
	_hit_areas.append(area)
	if area.take_attack(self):
		if arena != null and arena.has_method("on_projectile_hit"):
			arena.on_projectile_hit(area.global_position, damage)
	
	if pierce_remaining > 0:
		pierce_remaining -= 1
	else:
		queue_free()


func build_attack() -> DamageData:
	return DamageData.new(damage, 0, direction * 80.0, DamageData.AttackType.RANGED)


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, Color("#88ffff"))
	draw_circle(Vector2.ZERO, RADIUS, Color("#005577"), false, 1.5)
	draw_line(Vector2.ZERO, -direction * 14.0, Color("#d8ffff"), 3.0)
