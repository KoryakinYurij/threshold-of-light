---
id: WF-003
title: Validate the owner-playable hub to extraction loop
parent: MAP.md
type: prototype
mode: HITL
status: open
assignee:
blocked_by: []
---

# WF-003 — Validate the owner-playable hub to extraction loop

## Decision / question

Достаточно ли текущего greybox-цикла **hub → expedition → combat →
extraction/death → hub**, чтобы передавать его в следующий execution-этап,
или остаются видимые разрывы, которые меняют решение о готовности Phase 1?

## Why it matters

Headless-тесты подтверждают кодовые инварианты, но не подтверждают, что
владелец может пройти цикл и понять его без ручного редактирования состояния.

## Context

- `README.md` acceptance criteria Phase 1.
- `docs/prototype/BUILD.md` — Windows build/test workflow.
- `docs/prototype/JOURNAL.md` — T-04 и T-05 implementation evidence.
- `docs/specs/SPEC-01-bootstrap-and-state.md`.
- `docs/specs/SPEC-02-hub-and-module.md`.
- `docs/specs/SPEC-03-expedition.md`.
- `docs/specs/SPEC-04-combat-baseline.md`.

## Work with owner

1. Собрать и запустить свежий Windows build.
2. Пройти старт → хаб → модуль → экспедиция → минимум один очищенный узел →
   эвакуация или смерть → возврат (ADR-007).
3. Отдельно проверить повторяемость карты при том же seed.
4. Записать наблюдения, а не предложения по вкусу агента.

## Done when

- Есть evidence по каждому acceptance criterion.
- Все найденные разрывы либо превращены в новый decision ticket, либо
  явно признаны out of scope.
- JOURNAL содержит дату, commit/build и owner observations.

## Resolution

Открыт. Закрывается только после owner playtest и записи evidence.
