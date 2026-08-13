---
id: WF-001
title: Reconcile the current Phase 1 scope and status
parent: MAP.md
type: research
mode: AFK
status: open
assignee:
blocked_by: []
---

# WF-001 — Reconcile the current Phase 1 scope and status

## Decision / question

Какой набор решений, acceptance criteria и оставшихся проверок является
каноническим после T-04 и реализации T-05, чтобы PLAN, README, CONTEXT и
JOURNAL не расходились по текущей фазе?

## Why it matters

Сейчас README, PLAN, JOURNAL и readiness-аудит описывают разные срезы
состояния. Без согласованного статуса следующий исполнитель может начать
уже выполненную работу или пропустить оставшийся визуальный/owner gate.

## Context

- `README.md` — Phase 1 scope и acceptance criteria.
- `CONTEXT.md` — доменные и архитектурные правила.
- `docs/prototype/PLAN-v0.1-deepseek.md` — execution roadmap T-01…T-07.
- `docs/prototype/JOURNAL.md` — фактическая хронология.
- `docs/research/phase-1-readiness-audit.md` — отложенные gaps.

## Work

1. Сверить последние записи JOURNAL с PLAN и README.
2. Выписать завершённое, текущее, заблокированное и следующее.
3. Обновить live status в `CONTEXT.md`.
4. Обновить только явно устаревшие формулировки в README/PLAN.

## Done when

- В `CONTEXT.md` есть один актуальный блок Current status.
- README не выдаёт исторический этап за текущий.
- PLAN помечен как execution roadmap и содержит актуальный frontier.
- Все remaining checks имеют ссылку на локальный ticket или execution task.

## Evidence to record

- Фактические записи JOURNAL и даты.
- Проверки Windows/Godot, если они влияют на статус.
- Ссылки на изменённые документы.

## Resolution

Открыт. Решение появляется только в resolution block после проверки и
обновления документов.
