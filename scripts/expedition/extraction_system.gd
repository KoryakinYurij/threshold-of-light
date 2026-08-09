extends Node
## Перенос наград по таблице ADR-002 (SPEC-03 §7). Автолоад №7, без class_name
## (ADR-005). Единственное место, где pending_* банкуется в HubState/ProfileState:
##
## | Исход | Материалы | Нест. добыча | Воспоминания |
## | Эвакуация | 100% | 100% | 100% |
## | Победа над guardian | 100% | 100% | 100% |
## | Смерть | 100% | 0% | ~50% |
##
## Порядок внутри обработчика важен: банк -> end_run -> save_requested (сейв
## синхронный) — только потом SceneRouter (отложенно) меняет сцену.

func _ready() -> void:
	EventBus.extraction_requested.connect(_on_extraction_requested)
	EventBus.scout_died.connect(_on_scout_died)


func _on_extraction_requested() -> void:
	if not GameState.has_run():
		return
	var run := GameState.current_run
	GameState.hub.materials += run.pending_materials
	GameState.hub.unstable_loot += run.pending_unstable_loot
	GameState.profile.memories += run.pending_memories
	GameState.profile.runs_completed += 1
	var rewards: Dictionary = {
		"materials": run.pending_materials,
		"unstable_loot": run.pending_unstable_loot,
		"memories": run.pending_memories,
	}
	GameState.end_run()
	EventBus.save_requested.emit("extraction")
	EventBus.extraction_completed.emit(rewards)


## Смерть разведчика: материалы 100%, воспоминания ~50%, нестабильная добыча 0.
func _on_scout_died(_node_index: int) -> void:
	if not GameState.has_run():
		return
	var run := GameState.current_run
	GameState.hub.materials += run.pending_materials
	GameState.profile.memories += int(floor(float(run.pending_memories) * 0.5))
	# pending_unstable_loot отбрасывается (ADR-002)
	GameState.profile.runs_died += 1
	GameState.end_run()
	EventBus.save_requested.emit("death")
