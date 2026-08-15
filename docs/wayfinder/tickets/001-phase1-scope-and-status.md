---
id: WF-001
title: Reconcile the current Phase 1 scope and status
parent: MAP.md
type: research
mode: AFK
status: resolved
assignee: buffy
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

**Канонический статус Phase 1 (2026-08-14, исправлен после независимого review и дополнен gate-reconciliation 2026-08-15):**
- **Реализовано:** T-03b (combat), T-04 (экспедиция), T-05 (хаб/экономика) — JOURNAL 2026-08-09/10.
- **ADR-007 в runtime:** `expedition_map.gd` больше не требует 2 узла — эвакуация доступна после любого очищенного узла.
- **Проверено автоматикой** (Windows headless, Godot 4.7.1, 2026-08-14): import RC=0, run_tests 79/79, combat_smoke 25/25, expedition_smoke 27/27, hub_smoke 20/20, GUT 6/6 (13025 ассертов), `--quit-after 60` RC=0.
- **Исправление честности прогона:** ранние 20/20 (expedition) и 9/9 (hub) были неполными из-за пропущенных `await` в smoke-тестах; после исправления счётчики 27 и 20, все зелёные.
- **Owner combat gate:** WF-002 resolved 2026-08-15 — владелец подтвердил, что повторный mini-gate после T-03b уже был пройден до начала T-04; отсутствовала запись результата, а не проверка. Точные исходные дата/build/формулировка неизвестны и не реконструируются.
- **Не проверено владельцем:** визуальный playtest полного цикла hub → expedition → combat → extraction/death → hub.
- **Current frontier:** WF-003 (owner-playable full loop); следом WF-004.
- **Решение владельца 2026-08-14:** папка `docs/ai-agents/` удалена, идея AI-профилей отменена.

**Исправленные противоречия:** runtime `expedition_map.gd` → ADR-007; `await` в expedition/hub smoke; `tools/test.cmd` сохраняет RC import; PLAN (T-04 не «блокирована», HITL-политика, техдолг T-03b синхронизирован (всё сделано, кроме `data/*` — частично и «Звук» — deferred T-07), явный frontier); README (UID-примечание удалено — UID валиден, acceptance → ADR-007, дерево помечено целевым); CONTEXT (MCP — предпочтение, не требование); godot-mcp в AGENTS.md — предпочтение; `blocked_by` WF-002/003 очищен; удалены `docs/ai-agents/` (13 tracked-файлов) и untracked `TEMPLATE.md`.

**Изменённые файлы:** `scenes/expedition/expedition_map.gd`, `tests/expedition_smoke.gd`, `tests/hub_smoke.gd`, `tools/test.cmd`, `CONTEXT.md`, `README.md`, `PLAN-v0.1-deepseek.md`, `MAP.md`, `AGENTS.md`, `JOURNAL.md`, `docs/wayfinder/tickets/002…004`.

**Ограничения проверки:** headless scene flow (menu → hub) намеренно пропускается `run_tests.gd`; owner playtest не выполнен.
