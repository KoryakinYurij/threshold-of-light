# patterns.md — паттерны оркестрации

## 1. Orchestrator-Worker (базовый)

**Источники:** Anthropic subagents, agentpatterns.ai, AWS Prescriptive
Guidance.

```
┌────────────────┐
│  orchestrator  │  (mavis)
│  план / роутинг│
└───────┬────────┘
        │  bounded subtask
        ├──────────┬──────────┐
        │          │          │
        ▼          ▼          ▼
   ┌────────┐ ┌────────┐ ┌────────┐
   │ worker │ │ worker │ │ worker │
   │    A   │ │    B   │ │    C   │
   └───┬────┘ └───┬────┘ └───┬────┘
       │          │          │
       └──────────┼──────────┘
                  ▼
            результаты
                  │
                  ▼
         синтез в mavis
```

**Правила:**
- Worker-ы не общаются между собой. Только через оркестратора.
- Каждый worker получает **bounded subtask** с конкретными acceptance
  criteria.
- Worker работает в **свежем контексте** — не видит историю оркестратора.
- Передача контекста — через **файлы** (`docs/prototype/ANSWERS-v0.1.md`,
  `ticket-NN-task.md`, коммиты).
- Оркестратор **синтезирует**, не агрегирует. Это reasoning step:
  «какие результаты надёжны, какие противоречат друг другу, какой
  вывод сильнее».

**Применяется:** в прототипе всегда. Каждый тикет = worker-сессия.

## 2. Producer → Reviewer → Publisher

**Источники:** MongoDB multi-agent patterns, Rajiv Prab dev-workflow,
skywork.ai best practices.

```
producer → reviewer → publisher
   │           │           │
   │           │           └─ mavis (запись в JOURNAL.md)
   │           └─ verifier (VERDICT: PASS/FAIL)
   └─ godot-game-dev (diff)
```

**Правила:**
- **Producer** пишет код/план/тест, отдаёт **reviewer-у**.
- **Reviewer** (read-only) делает adversarial-проверку, выдаёт
  `VERDICT: PASS` / `VERDICT: FAIL` с цитатами.
- **Publisher** (оркестратор) фиксирует в `JOURNAL.md` только после
  `VERDICT: PASS`.
- Если `VERDICT: FAIL` — откат к producer-у с конкретным указанием.
- **Reviewer не правит файлы** — это load-bearing независимость.
- Reviewer не доверяет тестам producer-а, перепрогоняет или анализирует
  покрытие сам.

**Применяется:** на каждом тикете. Особенно важно для T-02 (каркас),
T-04 (граф), T-05 (экономика).

## 3. TDD: Test-Author ↔ Implementer (отдельные профили)

**Источники:** Rajiv Prab (test-author отделён от implementer),
skywork.ai (тесты не должны «мошенничать»).

```
test-author (godot-tester)         implementer (godot-game-dev)
   │                                       │
   │ пишет failing test                    │ пишет код
   │                                       │
   └────────► failing test ────────────────┘
                          │
                          ▼
                    test становится зелёным
```

**Правила:**
- **Test-author** не пишет прод-код. Если нашёл баг в проде — пишет
  failing test, отдаёт implementer-у.
- **Implementer** доводит до зелёного теста. Не модифицирует тест
  (если тест неправильный — фиксирует у автора, не правда за спиной).
- **Один и тот же subagent не пишет тест и имплементацию** для одного
  тикета.

**Применяется:** T-02, T-03b, T-04, T-05. На T-07 (полировка) —
опционально.

## 4. Specialist Routing (Handoff)

**Источники:** Philschmid, MongoDB (LLM as a router).

```
                   ┌── godot-architect (план)
задача ──mavis─────┼── godot-game-dev (код)
                   ├── godot-tester (тест)
                   ├── godot-build-engineer (сборка)
                   └── verifier (ревью)
```

**Правила:**
- `mavis` классифицирует задачу по типу (план / код / тест / сборка /
  ревью) и роутит в нужного worker-а.
- Не пытается сам всё делать (это вернёт нас к «general»-режиму).
- Worker, получив задачу не из своей зоны, **отказывается и
  возвращает в `mavis`** для пере-роутинга.

**Применяется:** в начале каждой задачи.

## 5. Context Isolation (Subagent)

**Источники:** Anthropic, hidekazu-konishi.com, claude.com/blog.

**Правила:**
- Worker не получает историю диалога оркестратора.
- Worker получает **только**: ticket-task, релевантные ADR, путь к
  `ANSWERS-v0.1.md`, путь к `CONTEXT.md`, путь к фиче-ветке / коммиту.
- Worker возвращает **только**: diff-ссылку, вывод smoke, отчёт.
- Оркестратор не отправляет worker-у «контекст в 10 экранах» —
  контекст = файлы на диске, не copy-paste.

**Применяется:** всегда, при делегации.

## 6. Reflection (внутри worker-а)

**Источники:** aiagentics.io, Philschmid.

**Правила:**
- Worker перед `VERDICT: PASS` / отчётом «готово» **сам себя
  критикует**:
  - Что могло сломаться, что я не проверил?
  - Не нарушил ли я ADR-003/004/005?
  - Не оставил ли я мёртвый код / TODO / распечатанный debug?
- Это лёгкий self-criticism loop, не полноценный evaluator.

**Применяется:** внутри каждого worker-а перед финальным отчётом.

## 7. Read-only по умолчанию (для verifier и частично architect)

**Источники:** Knightli, skywork.ai, Anthropic subagent tool
permissions.

**Правила:**
- `verifier` — **жёсткий read-only**. Не может `edit` / `write` в
  файлы проекта. Может писать только в `%TEMP%` / `/tmp` для теста.
- `godot-architect` — read-only в `res://`, может писать в `MAP.md`,
  `docs/wayfinder/tickets/`, `docs/`, `docs/adr/`.
- `godot-game-dev` — полный доступ в `res://`, ограниченный в
  `docs/` (только `JOURNAL.md` через `mavis`).
- `godot-tester` — может писать только в `tests/`.
- `godot-build-engineer` — может писать в `export_presets.cfg`,
  `tools/build.cmd`, `docs/prototype/BUILD.md`.

**Применяется:** через явные system_prompt-обязательства, контроль
через список файлов на выходе.

## 8. Stop the line (эскалация)

**Источники:** Lean manufacturing, applied to AI.

**Правила:**
- Любой worker, увидевший нарушение ADR, конфликт с `CONTEXT.md`,
  или owner-owned решение, **останавливается** и эскалирует в
  `mavis`.
- Не пытается решить «на месте» (это вернёт нас к самовольным
  правкам).
- `mavis` либо разрешает (с фиксацией в `JOURNAL.md`), либо
  пере-роутит, либо геитит владельца.

**Применяется:** при любом подозрении на architectural violation.

## Сводная таблица паттернов → ролям

| Паттерн | mavis | godot-architect | godot-game-dev | godot-tester | godot-build-engineer | verifier |
|---|---|---|---|---|---|---|
| Orchestrator-Worker | ★ главный | — | — | — | — | — |
| Producer-Reviewer-Publisher | ★ publisher | producer (план) | producer (код) | producer (тест) | producer (билд) | ★ reviewer |
| TDD Test↔Implementer | — | — | ★ implementer | ★ test-author | — | — |
| Specialist Routing | ★ router | specialist | specialist | specialist | specialist | specialist |
| Context Isolation | ★ sender | ★ receiver | ★ receiver | ★ receiver | ★ receiver | ★ receiver |
| Reflection | ★ | ★ | ★ | ★ | ★ | ★ (плюс adversarial) |
| Read-only | partial | partial | full | test-only | partial | ★ full |
| Stop the line | ★ owner | ★ relay | ★ relay | ★ relay | ★ relay | ★ relay |

## Что НЕ применяем (и почему)

- **Group chat** (MongoDB pattern) — не подходит для проекта:
  3+ агентов в одной дискуссии создают шум, и у нас нет сценария
  «три эксперта спорят и находят консенсус».
- **Magentic pattern** (autonomous agent без предзаданного пути) —
  рискованно для прототипа, не хватает контроля.
- **Sequential pipeline (A → B → C в коде)** — у нас routing в
  оркестраторе, не в коде. Это даёт гибкость без перекомпиляции.
- **Ensemble / voting** (K samples + judge) — слишком дорого для
  прототипа, ни одна задача не требует такой надёжности.
