---
id: WF-004
title: Resolve the remaining Phase 1 handoff gaps
parent: MAP.md
type: research
mode: AFK
status: open
assignee:
blocked_by: [WF-003]
---

# WF-004 — Resolve the remaining Phase 1 handoff gaps

## Decision / question

Какие оставшиеся gaps действительно блокируют следующий execution-этап, а
какие являются техническим долгом или Phase 2 scope после полного playtest?

## Why it matters

Readiness-аудит перечисляет workflow/spec gaps, а JOURNAL фиксирует уже
реализованные системы. Нужна одна проверенная граница между «надо сделать
до handoff» и «осознанно отложено».

## Context

- `docs/research/phase-1-readiness-audit.md` §3 и §7.
- `docs/prototype/JOURNAL.md` — evidence текущей реализации.
- `docs/adr/` — принятые архитектурные контракты.
- `docs/specs/` — системные acceptance contracts.
- `MAP.md` — destination и decisions so far.

## Work

1. Сверить gaps аудита с текущим кодом, тестами и JOURNAL.
2. Для каждого gap выбрать только один исход: execution task, decision
   ticket, out of scope или Phase 2.
3. Обновить MAP, PLAN и/или ADR только там, где evidence этого требует.
4. Сформировать короткий handoff checklist в существующем живом документе,
   не создавая REPORT/HANDOFF-файл.

## Done when

- Ни одного remaining gap без владельца и следующего адреса.
- MAP Decisions so far обновлён ссылками на закрытые tickets.
- PLAN содержит только execution work, который действительно остался.
- Handoff checklist проверяем на Windows.

## Resolution

Открыт. Решение записывается после WF-003.
