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
- `data/hub_modules/forge_of_form.json` — исполняемый канон ADR-006.
- Известные gaps для классификации после WF-003:
  - runtime-цены Кузницы 0/5/12 Материалов + 0/0/1 Воспоминаний расходятся с
    исследовательским таргетом Q-08 0/70/140 + 0/6/14 Нестабильной добычи;
    документы теперь явно разделяют эти слои, но финальный выбор темпа/роли
    валют ещё не сделан;
  - четыре позиции сокетов существуют, но пустые `Socket1`–`Socket3` — только
    невидимые `Marker2D`, поэтому требование SPEC-02/Q-10 «игрок видит свободные
    места» не реализовано.
- `MAP.md` — destination и decisions so far.

## Work

1. Сверить gaps аудита с текущим кодом, тестами и JOURNAL.
2. По evidence WF-003 отдельно классифицировать расхождение экономики Кузницы:
   оставить runtime prototype override, вернуть исследовательский таргет либо
   завести точечный owner decision ticket; не смешивать валюты молча.
3. Для каждого gap выбрать только один исход: execution task, decision
   ticket, out of scope или Phase 2.
4. Обновить MAP, PLAN и/или ADR только там, где evidence этого требует.
5. Сформировать короткий handoff checklist в существующем живом документе,
   не создавая REPORT/HANDOFF-файл.

## Done when

- Ни одного remaining gap без владельца и следующего адреса.
- MAP Decisions so far обновлён ссылками на закрытые tickets.
- PLAN содержит только execution work, который действительно остался.
- Handoff checklist проверяем на Windows.

## Resolution

Открыт. Решение записывается после WF-003.
