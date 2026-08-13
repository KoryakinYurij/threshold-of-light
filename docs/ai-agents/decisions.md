# decisions.md — почему такой набор профилей

## Контекст

Прототип «Порог Света» (Godot 4.7.1, GDScript 2.0, 2D, ветка
`прототип-дипсик`). Этап — T-03b (доработка боя), впереди T-04..T-07.
Владелец играет руками и сам гейтит дизайн-развилки.

Из коробки в MiniMax уже есть `mavis`, `general`, `coder`, `verifier`
— глобальные, общие. Этого мало: `coder` не знает про ADR-003/004/005,
`verifier` не знает специфики GDScript. Нужны проект-специфичные
worker-агенты.

## Источники

### 1. Anthropic / Claude Code — subagents
- **Anthropic subagents blog:** subagent = «isolated Claude instance
  with its own context window», используется для трёх вещей: context
  protection, parallelization, specialization.
- **Когда использовать:** «if the task creates lots of context and
  whether it can be split into clear roles». Если три из пяти вопросов
  да — пробуем subagents.
- **Когда НЕ использовать:** «small edits, vague requirements, constant
  negotiation, or multiple agents writing the same files».
- **Рекомендуемое число:** «start with 3 to 5 roles», не 17.

### 2. Orchestrator-Worker pattern
- **agentpatterns.ai:** «Lead agent decomposes a complex task and
  assigns independent subtasks to specialized workers running in parallel».
  Worker-ы не координируются между собой, только через оркестратора.
- **Anthropic research system:** explicit effort-scaling rules
  (1 для простого, 2–4 для среднего, 10+ для сложного).
- **Стоимость:** «Multi-agent systems consume ~15x the tokens of chat».
- **AWS Prescriptive Guidance:** «The orchestration workflow is ideal
  for scenarios that are complex, hierarchical, or multidisciplinary,
  requiring structured decomposition and specialized execution».

### 3. David Waltermire — 17 агентов для AAA
- **LinkedIn пост:** 17 специализированных агентов (Planning →
  Development → Testing → Release → Meta) для полного цикла.
- **Главный вывод:** «Specialized prompts focus the agent on
  different meaningful aspects. Creating tension between roles produces
  better results than a single agent doing everything».
- **Но:** для маленькой команды / прототипа — overkill. Сам автор
  признаёт, что ручной workflow даёт больше контроля, чем авто-
  оркестратор.

### 4. GodotPrompter — 9 агентов для Godot 4.x
- **GitHub:** github.com/jame581/GodotPrompter
- **Набор:** godot-game-architect, godot-game-dev, godot-code-reviewer,
  godot-shader-author, godot-performance-profiler, godot-animator,
  godot-csharp-engineer, godot-ui-designer, godot-tools-engineer.
- **Плюс 48 skills** для предметной области.
- **Принцип:** специализация по доменам Godot (combat, animation,
  shader, UI и т.д.).

### 5. Rajiv Prab — dev-workflow 13 steps
- **GitHub:** software.rajivprab.com, статья про Claude Code subagents.
- **Workflow:** research → plan → tests (test-author) →
  implement (implementer) → review (code-reviewer) → judge
  (code-review-judge) → verify (verifier) → docs.
- **Главное правило:** test-author и implementer — разные subagent-ы.
  Тесты не должны «мошенничать» вместе с имплементацией.
- **Verdict-роль отдельно от implementer-а.**

### 6. Knightli — subagent fit guide
- **knightli.com:** subagent решает три проблемы: изоляция контекста,
  параллелизация, стабильные роли.
- **Read-only по умолчанию** для ревьюеров.
- **Стартовый набор 3–5 ролей:** code-reviewer, test-runner,
  docs-researcher, security-reviewer, refactor-planner.

### 7. LangGraph / MongoDB / AWS — multi-agent patterns
- **Multi-agent review and critique pattern** (generator + critic) —
  именно это мы делаем через producer → verifier.
- **Hierarchical / supervisor pattern** — именно наш orchestrator-
  worker.
- **Reflection** — модель сама себя критикует, лёгкая версия
  evaluator-optimizer.

## Выбор: 4 новых worker-агента

| Новый профиль | Источник обоснования | Что закрывает |
|---|---|---|
| `godot-architect` | Waltermire «Game Designer / Technical Architect», GodotPrompter «godot-game-architect» | Планирование, ресёрч, ADR, ответы на Q-вопросы. Заменяет абстрактного «Buffy» из плана. |
| `godot-game-dev` | GodotPrompter «godot-game-dev», `coder` (встроенный) — суженный | Имплементация Godot/GDScript с ADR-003/004/005. Не ресёрчит, не планирует. |
| `godot-tester` | Rajiv Prab «test-author» (отделён от implementer), Knightli «test-runner» | GUT, headless smoke, gap-анализ. Не правит прод-код. |
| `godot-build-engineer` | Waltermire «Build Engineer / DevOps Specialist», GodotPrompter «godot-tools-engineer» (частично) | export_presets.cfg, build.cmd, headless-импорт. Не имплементирует фичи. |

## Что отвергли и почему

| Кандидат | Источник | Причина отказа |
|---|---|---|
| `godot-shader-author` | GodotPrompter | У прототипа нет шейдеров (Compatibility renderer, 2D, без 3D). Не нужен до Phase 2. |
| `godot-csharp-engineer` | GodotPrompter | Стек — GDScript, не C#. Не применимо. |
| `godot-animator` | GodotPrompter | Сейчас greybox, анимации в Phase 2. Не нужен. |
| `godot-performance-profiler` | GodotPrompter | Прототип, не критично до Phase 2. Добавим если упрёмся в fps. |
| `godot-tools-engineer` | GodotPrompter | Не пишем плагины / аддоны. |
| `godot-ui-designer` | GodotPrompter | UI хаба будет в T-05. Добавим, когда дойдём. Сейчас — `general` + `coder` хватит. |
| `godot-code-reviewer` (отдельно от `verifier`) | GodotPrompter | `verifier` уже read-only и adversarial. Отдельный ревьюер = дубль. |
| `godot-resource-data-patterns` (как агент) | — | Это скилл, не роль. |
| 17-агентный набор Waltermire | Waltermire | Overkill для прототипа. 4 профиля покрывают цикл «план → код → тест → билд → ревью» через существующих встроенных + 4 новых. |
| Глобальный авто-оркестратор (как у Anthropic research) | Anthropic | Сложно отлаживать, теряется контроль. Ручной routing через `mavis` даёт больше прозрачности. |

## Anti-patterns, которых избегаем

1. **Один «general»-агент на всё.** Это исходная точка, но мы уже
   упёрлись: `coder` не знает про GDScript, `verifier` — про
   Godot-архитектуру.
2. **17+ специализированных.** Overkill, не окупается на прототипе.
3. **R-роли без read-only защиты.** `verifier` не должен мочь
   править прод-код. Жёстко зашито в system_prompt.
4. **Producer и reviewer — один агент.** Это «мошенничество» —
   агент проверяет сам себя. У нас разные профили.
5. **Test-author = implementer.** То же самое. У нас разделено.
6. **Inter-worker coordination.** Worker-ы не общаются между собой
   напрямую, только через `mavis` (оркестратор).

## Что не покрыто

- **Дизайн-документация и нарратив.** Сейчас идёт через
  `godot-architect` + владелец. Если вырастет объём, добавим
  `godot-narrative-designer`.
- **Арт / ассеты.** Не AI-задача, делает владелец или внешний
  художник.
- **Музыка / звук.** Дефер до Phase 2.
- **Локализация.** Дефер до Phase 2.
- **Маркетинг / page copy / press-kit.** Если понадобится —
  `general` или отдельный профиль.

## Будущие изменения

- **Phase 2 (после прототипа):** `godot-ui-designer`, `godot-animator`,
  `godot-performance-profiler`, `godot-shader-author` (если будет
  compositor effect).
- **Вертикальный срез:** `godot-narrative-designer` если будет
  storyline.
- **Steam-релиз:** возможно, отдельный `godot-release-manager`.

## Open questions для независимого ревьюера

1. **Покрытие:** какие роли могут понадобиться, которые мы упустили?
2. **Single responsibility:** нет ли размытых границ между
   `godot-architect` и `mavis` (оба планируют)?
3. **Toolset:** правильно ли, что `godot-architect` может писать
   в `docs/adr/` (это черновики, не финальные ADR)?
4. **Handoff:** достаточно ли явны точки передачи между worker-ами?
5. **Skills:** все ли скиллы из `profiles/*.md` существуют в
   `.agents/skills/`? Нет ли выдуманных?
6. **Anti-patterns:** есть ли паттерн, который мы разрешаем, но не
   должны?
