# Порог Света / Threshold of Light

2D hub-builder + extraction-lite + action-roguelite.

- **Engine:** Godot 4.7.x
- **Language:** GDScript 2.0 (static typing)
- **Renderer:** Compatibility
- **License:** MIT
- **Status:** Phase 1 Greybox; T-05 implementation is recorded complete, visual loop verification and handoff remain. See `CONTEXT.md` and `MAP.md`.

## Quick summary

Игрок управляет живым маяком на границе тёмного мира. На постоянном экране хаба строит модули вокруг центрального маяка. Отправляет разведчика в короткие (5–12 мин) процедурные экспедиции по графу из 7 рядов (12–17 узлов; путь игрока — 7 узлов), сражается, добывает ресурсы и решает: рисковать дальше или эвакуироваться. После возвращения добыча идёт на строительство. Ключевая мета-идея: модули меняют правила экспедиции, а экспедиции меняют хаб.

## Documentation

- [`MAP.md`](MAP.md) — локальная Wayfinder-карта решений.
- [`CONTEXT.md`](CONTEXT.md) — доменный язык, архитектурные правила и живой статус.
- [`docs/agents/issue-tracker.md`](docs/agents/issue-tracker.md) — формат локальных tickets и операции Wayfinder.
- [`docs/wayfinder/tickets/`](docs/wayfinder/tickets/) — физические decision tickets.
- [`docs/prototype/PLAN-v0.1-deepseek.md`](docs/prototype/PLAN-v0.1-deepseek.md) — execution roadmap, не tracker решений.
- [`docs/prototype/JOURNAL.md`](docs/prototype/JOURNAL.md) — хронология проверок и owner observations.
- [`docs/prompt_hub_expeditions_professional.md`](docs/prompt_hub_expeditions_professional.md) — исходный продуктовый и технический промт.
- [`docs/adr/`](docs/adr/) — архитектурные решения.
- [`docs/specs/`](docs/specs/) — контракты систем.
- [`docs/design/OPEN-QUESTIONS.md`](docs/design/OPEN-QUESTIONS.md) — owner-owned дизайн-развилки.
- [`docs/research/`](docs/research/) — справочные материалы, не автоматические требования.

## Для нового агента

Канонический маршрут чтения:

1. `AGENTS.md` — границы, ветка, Windows/VPS workflow.
2. `README.md` — что это за игра и acceptance criteria Phase 1.
3. `CONTEXT.md` — доменный язык, архитектурные правила и текущий статус.
4. `MAP.md` — открытые decision tickets и frontier.
5. `docs/agents/issue-tracker.md` — как claim/resolve локальный ticket.
6. Связанный ticket из `docs/wayfinder/tickets/`.
7. Релевантные `docs/specs/` и `docs/adr/`.
8. `docs/prototype/BUILD.md` и `docs/windows-development.md` — если нужны
   запуск, тесты или сборка.

Не начинай с `docs/research/`: это справочники. Не ищи рабочие tickets в
`.scratch/` или GitHub Issues.

## Architecture

```
res://
  scenes/
    main/           → Main меню, bootstrap
    hub/            → HubScreen, HubModuleView, ModuleSlot
    expedition/     → ExpeditionMap, RouteNode, ExtractionZone
    combat/         → CombatArena, Player, Enemy, Projectile
    entities/       → Shared entity components
    ui/             → HUD, resource bar, modifier picker
  scripts/
    core/           → GameState, EventBus, SeedService, SimulationClock
    hub/            → HubSystem, ModuleSystem, PlacementSystem
    expedition/     → ExpeditionController, RouteGraph, ExtractionSystem
    combat/         → CombatDirector, DamageSystem, Hitbox/Hurtbox, FSM
    progression/    → ModifierSystem, UnlockSystem, BuildSystem
    persistence/    → SaveManager, SaveSchema, SaveMigrations
  data/
    hub_modules/    → ModuleDefinition (JSON, ADR-006)
    enemies/        → EnemyDefinition (JSON, ADR-006)
    encounters/     → EncounterDefinition (JSON, ADR-006)
    modifiers/      → ModifierDefinition (JSON, ADR-006)
    loot_tables/    → LootTable (JSON, ADR-006)
  tests/            → Unit/integration тесты
  assets/           → Аудио, шрифты, текстуры (позже)
```

## MVP constraints

- 2D only.
- Хаб — один постоянный экран.
- Экспедиция — 7 рядов глубины, 12–17 узлов на карте, путь игрока — 7 узлов; seed-воспроизводимый граф (ADR-008).
- 4 ресурса: Свет, Материалы, Воспоминания, Нестабильная добыча.
- 3 врага, 1 стартовое оружие, 1 способность, 1 уклонение.
- 5 модулей хаба, каждый с 3 уровнями и trade-off.
- Сохранения: JSON, atomic write, 3 слота, backup.
- Без внешних зависимостей в MVP.

## Phase 1 — Greybox (goal: полный цикл без placeholder-меню)

1. GameState + EventBus + SeedService
2. SaveManager
3. HubScreen с центральным маяком и 1 модулем
4. ModuleDefinition (JSON-определение, ADR-006)
5. ExpeditionMap — 7 рядов глубины / 12–17 узлов, seed-генератор с инвариантами (ADR-008)
6. ExpeditionController — переход между узлами
7. Player (scout) — движение, projectile, dash
8. Enemy (Преследователь) — FSM: IDLE → SEEK → TELEGRAPH → ATTACK → RECOVER (5 состояний, SPEC-04 §5)
9. CombatDirector — урон, death, награда
10. ExtractionSystem — эвакуация после любого узла (ADR-007), возврат в хаб
11. RunState + ProfileState — сериализация

## Acceptance criteria for Phase 1

- [ ] Хаб отображается с маяком и 1 модулем.
- [ ] Запуск экспедиции → карта из 7 рядов глубины (12–17 узлов), путь игрока — 7 узлов.
- [ ] Прохождение минимум 2 узлов → эвакуация → возврат в хаб.
- [ ] Добытые ресурсы тратятся на улучшение модуля.
- [ ] Улучшение модуля меняет хотя бы одно правило экспедиции.
- [ ] Полный цикл работает без ручного редактирования состояния.
- [ ] Тот же seed даёт тот же граф.
- [ ] Сохранение в хабе и после эвакуации работает; после смерти сохраняется профиль.

## Development

Требуется Godot 4.7.x stable. Откройте `project.godot` в редакторе и запустите основную сцену.

### UID-примечание

`main_menu.tscn` содержит невалидный UID (`uid="uid://bq6v0xmainmenu"` — 14 символов после
`uid://`, движок допускает максимум 13). Движок молча заменит его при первом пересохранении
сцены в редакторе (Ctrl+S). Это известный техдолг — см. раздел T-04 в
`docs/prototype/PLAN-v0.1-deepseek.md`.
## License

MIT

## Windows Development

See docs/windows-development.md for the verified local Godot setup and daily workflow.
