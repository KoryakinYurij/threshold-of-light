extends Control
## Заглушка хаба (T-02, план: «заглушка вместо сцены — норма»).
## Настоящий хаб с маяком и сокетами — T-05.
## T-04: кнопка «Экспедиция» стартует забег через EventBus.expedition_requested.
## Вход в бой — только через карту экспедиции (combat_requested — DEBUG, T-04).

func _ready() -> void:
	%HubLabel.text = "Хаб — заглушка (T-05)\n\nМатериалы: %d\nНестабильная добыча: %d\nЗабегов: %d · Смертей: %d" \
			% [GameState.hub.materials, GameState.hub.unstable_loot, GameState.profile.runs_completed, GameState.profile.runs_died]
	%ExpeditionButton.pressed.connect(_on_expedition_pressed)


func _on_expedition_pressed() -> void:
	EventBus.expedition_requested.emit()
