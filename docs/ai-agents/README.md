# docs/ai-agents — AI-агенты проекта «Порог Света»

> Это папка с **проект-специфичной документацией** по набору AI-агентов,
> которые участвуют в разработке прототипа. Не путать с `.agents/skills/`
> (это библиотека скиллов для агентов).

## Что здесь лежит

| Файл | Зачем |
|---|---|
| `README.md` | Этот файл. Что, зачем, как читать. |
| `decisions.md` | Почему такой набор, какие источники, что отвергли. |
| `patterns.md` | Какие паттерны оркестрации используем (orchestrator-worker, producer→reviewer→publisher, handoff). |
| `setup.md` | Команды MiniMax для создания 4 новых профилей. |
| `profiles/mavis.md` | Оркестратор (я). |
| `profiles/general.md` | Встроенный универсал. |
| `profiles/coder.md` | Встроенный software engineer общего профиля. |
| `profiles/verifier.md` | Встроенный read-only ревьюер. |
| `profiles/godot-architect.md` | Планировщик / ресёрчер (новый). |
| `profiles/godot-game-dev.md` | Узкий имплементатор (новый). |
| `profiles/godot-tester.md` | Тест-инженер (новый). |
| `profiles/godot-build-engineer.md` | Сборка / релиз (новый). |

## Краткая карта ролей

```
                          ┌─────────────────┐
                          │     mavis       │
                          │  (оркестратор)  │
                          └────────┬────────┘
                                   │ делегирует
            ┌──────────────────────┼──────────────────────┐
            │                      │                      │
   ┌────────▼────────┐   ┌─────────▼──────────┐   ┌──────▼──────────┐
   │ godot-architect │   │  godot-game-dev    │   │  godot-tester   │
   │ план / ресёрч   │   │  имплементация     │   │  GUT / smoke    │
   └─────────────────┘   └─────────┬──────────┘   └─────────────────┘
                                   │                     ▲
                                   │                     │ gap-анализ
                                   ▼                     │
                          ┌────────────────┐             │
                          │ godot-build-   │─────────────┘
                          │   engineer     │  сборка + smoke
                          └────────────────┘
                                   │
                                   ▼
                          ┌────────────────┐
                          │   verifier     │  независимый
                          │  (read-only)   │  adversarial PASS/FAIL
                          └────────────────┘
```

`general` и `coder` (встроенные) — на fallback / non-Godot задачи.

## Жизненный цикл тикета

1. **Владелец** ставит задачу `mavis` (текстом или через issue-трекер).
2. **`mavis`** декомпозирует. Если задача = план / Q-ответ → делегирует
   `godot-architect`. Если задача = имплементация → `godot-game-dev`.
3. **`godot-architect`** (если подключён) пишет decision ticket в
   `docs/wayfinder/tickets/`, а execution plan — в `docs/prototype/PLAN-*.md`.
4. **`godot-game-dev`** исполняет тикет. Один тикет = один чат = один коммит.
   ADR-чек в начале, headless smoke в конце.
5. **`godot-tester`** прогоняет `tools\test.cmd` + GUT, ищет gap-ы.
6. **`godot-build-engineer`** (если пришла пора билда) готовит `.exe`.
7. **`verifier`** делает независимую adversarial-проверку. Выдаёт
   `VERDICT: PASS` / `VERDICT: FAIL`.
8. **`mavis`** фиксирует запись в `docs/prototype/JOURNAL.md` (≤ 20 строк
   снизу, в формате соседей).
9. Если есть user-owned решение (Q-01..Q-14) — `mavis` геитит владельца
   через `ask_user`.

Подробнее про паттерны — `patterns.md`. Про «почему так» — `decisions.md`.

## Ключевые принципы

1. **Specialization > универсальность.** Каждый worker имеет узкую зону.
   «Specialized prompts focus the agent on different meaningful aspects.
   Creating tension between roles produces better results than a single
   agent doing everything» (David Waltermire, LinkedIn).
2. **Read-only по умолчанию** для `verifier` и `godot-architect` в части
   правки прод-кода.
3. **Single responsibility.** Один worker = одна зона. Не лезет в чужую.
4. **Producer → Reviewer → Publisher** — обязательный loop для high-risk
   шагов.
5. **Context isolation.** Subagent не видит твою историю. Передаём через
   файлы (`docs/prototype/ANSWERS-v0.1.md`, ticket-task, коммиты).
6. **ADR — закон.** Нарушение ADR = стоп, эскалация в `mavis`.
7. **Владельца не спрашиваем** по дизайну. Блокер → ресёрч → выбор с
   источниками (`godot-architect` пишет, `mavis` гейтит, если owner-owned).
8. **Минимум токенов.** Multi-agent стоит ~15x обычного чата. Не плодим
   роли без нужды.

## Что НЕ лежит в этой папке

- **Скиллы** — в `.agents/skills/` (рекомендательная библиотека,
  см. `AGENTS.md`, раздел «Скиллы и справочники»).
- **ADR-документы** — в `docs/adr/`. Здесь только ссылки на релевантные.
- **Журнал** — в `docs/prototype/JOURNAL.md`. Эта папка не журнал.
- **Decision tickets** — в `docs/wayfinder/tickets/`, карта — в `MAP.md`.
- **Execution plans** — в `docs/prototype/PLAN-*.md`.

## Статус

- **Спроектированы, но не созданы в MiniMax:** 4 профиля с пометкой
  *«спроектирован, не создан — см. `setup.md`»*. Перед `mavis agent create`
  владелец (с независимым ревьюером) должен подтвердить черновики.
- **Существуют в MiniMax:** `mavis`, `general`, `coder`, `verifier` —
  встроенные, не требуют создания.

## Где это лежит на диске

```
D:\Code AI\Games\Godot v1\
├── docs\
│   ├── ai-agents\              ← ты здесь
│   │   ├── README.md           (этот файл)
│   │   ├── decisions.md
│   │   ├── patterns.md
│   │   ├── setup.md
│   │   └── profiles\
│   │       ├── mavis.md
│   │       ├── general.md
│   │       ├── coder.md
│   │       ├── verifier.md
│   │       ├── godot-architect.md
│   │       ├── godot-game-dev.md
│   │       ├── godot-tester.md
│   │       └── godot-build-engineer.md
│   ├── adr\
│   ├── design\
│   ├── prototype\
│   │   ├── PLAN-v0.1-deepseek.md
│   │   ├── ANSWERS-v0.1.md
│   │   ├── BUILD.md
│   │   └── JOURNAL.md
│   └── research\
└── .agents\
    └── skills\                 (скиллы, отдельно)
```

---

## Для независимого ревьюера

Если ты — агент, которого владелец позвал для независимой проверки
этого набора профилей, начни с этого чеклиста:

1. **Читай `decisions.md`** — там зафиксировано, какие источники
   использованы (orchestrator-worker, GodotPrompter, David Waltermire,
   Anthropic subagents). Если найдёшь более сильные источники — фиксируй.
2. **Читай `patterns.md`** — какие паттерны оркестрации применяются.
   Проверь, что они не противоречат ADR и `CONTEXT.md`.
3. **Прочитай все 8 профилей** в `profiles/`. Проверь:
   - **Нет дублирования зон.** Каждый worker имеет уникальную роль.
   - **Нет противоречий** в `persona` vs `system_prompt` vs
     «Что НЕ делает».
   - **Single responsibility** соблюдён.
   - **Handoff** ясен: куда worker отдаёт результат.
   - **Skills** — существуют в `.agents/skills/`, не выдуманы.
4. **Проверь `setup.md`** — команды должны быть валидны для текущей
   версии MiniMax CLI.
5. **Проверь `godot-game-dev.md` особенно тщательно** — это самый
   рискованный профиль, он ближе всего к прод-коду. Должен помнить
   ADR-003/004/005, CONTEXT.md, именование.
6. **Сопоставь с `PLAN-v0.1-deepseek.md`** — план упоминает агента
   «Buffy» (планировщик). Это маппится в `godot-architect`. Проверь,
   что покрытие полное.
7. **Найди GAP-ы:** что не покрыто? Может, нужен `godot-ui-designer`
   для T-05? `godot-animator` для финальной полировки? Запиши в
   `decisions.md` секцию «Что не покрыто и почему».
8. **Adversarial probe:** придумай сценарий, при котором профили
   начнут конфликтовать. Например, `godot-tester` находит баг в
   game logic и идёт чинить сам (запрещено). Или `godot-architect`
   начинает писать прод-код «для скорости» (запрещено). Есть ли в
   профилях явный стоп-кран?

Формат отчёта — на твоё усмотрение, но verdict (PASS/FAIL/GAP) по
каждому пункту обязателен. После проверки — запись в
`docs/prototype/JOURNAL.md` через `mavis`.
