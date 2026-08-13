---
id: WF-002
title: Re-run the owner combat repeatability gate
parent: MAP.md
type: grilling
mode: HITL
status: open
assignee:
blocked_by: [WF-001]
---

# WF-002 — Re-run the owner combat repeatability gate

## Decision / question

После актуальной сборки T-03b хочет ли владелец повторить бой семь раз за
один забег, и подтверждает ли он, что дэш и телеграф остаются читаемыми?

## Why it matters

Владелец — единственный источник решения по ощущению боя. Агент не может
закрыть этот HITL ticket ресёрчем или собственным мнением.

## Context

Исходный gate в `docs/prototype/PLAN-v0.1-deepseek.md` § «Гейт перед T-04»
дал ответ: бой x7 — «нет», дэш — «да», телеграф — «видно». После T-03b
добавлены награды, типы врагов, волны и game feel, поэтому gate нужно
повторить на свежем билде.

## Work with owner

1. Запустить актуальную Windows-сборку.
2. Владелец играет около 10 минут.
3. Зафиксировать ответы дословно в `docs/prototype/JOURNAL.md`.
4. Не подменять ответы владельца агентским verdict.

## Done when

- Есть три ответа владельца: бой x7, дэш, телеграф.
- В JOURNAL записаны дата и версия/коммит билда.
- Решение «открывает следующий execution step» или создаёт новый ticket
  доработки боя.

## Resolution

Открыт. HITL ticket нельзя закрыть без живого ответа владельца.
