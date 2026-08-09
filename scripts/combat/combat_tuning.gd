class_name CombatTuning extends Resource
## Параметры боя (техдолг T-04): типизированные свойства вместо
## `parameters: Dictionary` в арене. Дефолты — ANSWERS Q-14; диапазоны — как
## были в combat_arena.gd DEFAULTS/RANGES (единый источник). Настройки F1
## переживают рестарт через SettingsStore (см. CombatArena.load_tuning).
##
## Волшебные строки сведены в одно место — key_list() (для F1-панели и сейва);
## сам код арены/врагов ходит в типизированные поля через get_param().
## Доступ из других скриптов — через статические функции, а не константы:
## константы сложных типов (PackedStringArray/Dictionary) не сворачиваются
## при кросс-скриптовом обращении на этапе компиляции.
const KEY_LIST: PackedStringArray = [
	"iframes", "dash_cooldown", "telegraph", "enemy_damage", "scout_hp", "speed",
	"hit_stop", "slow_mo", "swarm_hp", "swarm_damage", "swarm_speed",
	"shooter_hp", "shooter_damage", "shooter_range", "projectile_speed",
]

## Диапазоны ползунков (Vector2(lo, hi)). Дубликаты значений из тюнинг-панели
## недопустимы: панель берёт min/max отсюда.
const RANGES: Dictionary = {
	"iframes": Vector2(0.05, 0.5),
	"dash_cooldown": Vector2(0.2, 2.0),
	"telegraph": Vector2(0.1, 1.0),
	"enemy_damage": Vector2(5.0, 50.0),
	"scout_hp": Vector2(25.0, 200.0),
	"speed": Vector2(100.0, 400.0),
	"hit_stop": Vector2(0.0, 0.15),
	"slow_mo": Vector2(0.1, 0.5),
	"swarm_hp": Vector2(4.0, 30.0),
	"swarm_damage": Vector2(3.0, 25.0),
	"swarm_speed": Vector2(160.0, 420.0),
	"shooter_hp": Vector2(8.0, 60.0),
	"shooter_damage": Vector2(3.0, 25.0),
	"shooter_range": Vector2(100.0, 320.0),
	"projectile_speed": Vector2(180.0, 560.0),
}


static func key_list() -> PackedStringArray:
	return KEY_LIST


static func ranges() -> Dictionary:
	return RANGES

@export_range(0.05, 0.5, 0.01) var iframes: float = 0.18
@export_range(0.2, 2.0, 0.05) var dash_cooldown: float = 0.8
@export_range(0.1, 1.0, 0.05) var telegraph: float = 0.5
@export_range(5.0, 50.0, 1.0) var enemy_damage: float = 25.0
@export_range(25.0, 200.0, 5.0) var scout_hp: float = 100.0
@export_range(100.0, 400.0, 5.0) var speed: float = 220.0
@export_range(0.0, 0.15, 0.005) var hit_stop: float = 0.06
@export_range(0.1, 0.5, 0.01) var slow_mo: float = 0.2
@export_range(4.0, 30.0, 1.0) var swarm_hp: float = 10.0
@export_range(3.0, 25.0, 1.0) var swarm_damage: float = 10.0
@export_range(160.0, 420.0, 5.0) var swarm_speed: float = 260.0
@export_range(8.0, 60.0, 1.0) var shooter_hp: float = 20.0
@export_range(3.0, 25.0, 1.0) var shooter_damage: float = 10.0
@export_range(100.0, 320.0, 5.0) var shooter_range: float = 180.0
@export_range(180.0, 560.0, 10.0) var projectile_speed: float = 340.0


func get_param(key: String) -> float:
	return float(get(key))


## Значение кэпится диапазоном RANGES перед записью.
func set_param(key: String, value: float) -> void:
	var limits: Vector2 = RANGES.get(key, Vector2(-INF, INF))
	set(key, clampf(value, limits.x, limits.y))


func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for key: String in KEY_LIST:
		out[key] = get(key)
	return out
