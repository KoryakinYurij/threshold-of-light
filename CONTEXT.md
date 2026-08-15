# CONTEXT.md

## Project

**Threshold of Light / Порог Света** — 2D hub-builder + extraction-lite + action-roguelite.

- Working title: `threshold-of-light`
- Engine: Godot 4.7.1 stable (pinned; see ADR-001)
- Renderer: Compatibility (Windows first)
- Language: GDScript 2.0 with static typing
- Target: PC first, potential Web export later

## Domain language

- **Hub** — single persistent screen with central Lighthouse and modular sockets around it.
- **Module** — buildable/upgradeable structure in the Hub that changes expedition rules.
- **Expedition** — short (5–12 min) run through a graph of 7 depth rows / 12–17 encounter nodes; the player traverses one 7-node path. See ADR-008.
- **Node** — one encounter on the expedition graph: combat, resource, event, safe camp, elite, guardian (no extraction type — exit is available after any node, ADR-007).
- **Scout** — player character sent into expeditions. Human silhouette (greybox: simple geometry).
- **Route** — ordered path through the expedition graph, chosen sequentially (2–3 options per step).
- **Extraction** — voluntary end of expedition, available after any cleared node; preserves stable loot, loses unstable loot on death. See ADR-007.
- **Light** — passive hub resource, powers modules.
- **Materials** — expedition resource, spent on hub modules.
- **Memories** — expedition reward, unlocks rules, modifiers, new enemies/events.
- **Unstable Loot** — high-value expedition resource, lost on death only; banked (100%) on successful extraction. See ADR-002.
- **Modifier** — temporary run upgrade chosen after encounters; changes gameplay style, not just numbers.
- **RunState** — mutable state during a single expedition.
- **HubState** — persistent hub layout, module levels, unlocked content.
- **ProfileState** — permanent unlocks, discoveries, settings.

## Architecture rules

- UI never mutates resources directly; it emits signals to the owning system.
- Systems cache node references; no `get_node()` inside loops.
- No God object; split into `GameState`, `RunState`, `HubState`, `ProfileState`.
- Visual Nodes are reconstructed from state after load; no Node references in save data.
- Stable runtime IDs for entities; signals named as past-tense events (`item_collected`, `enemy_defeated`, `module_built`).
- Fixed simulation tick for economy; physics tick for movement/collisions.
- Seed-controlled reproducible expeditions.
- Static definitions (modules, enemies, encounters, modifiers, loot tables) are **JSON tables** in `res://data/`, loaded by a typed loader (ADR-006). Scenes/themes stay `.tres` resources.

## Naming

- Scene and script files: snake_case (e.g., `hub_screen.tscn`, `hub_screen.gd`) — Godot convention; `class_name` and node names stay PascalCase (e.g., `HubScreen`)
- **Autoload singletons do NOT declare `class_name`** — the autoload registration name is the only global name (`GameState`, `EventBus`, `SeedService`). Declaring both raises `Class "X" hides an autoload singleton`. See ADR-005.
- Groups: snake_case (e.g., `enemies`, `interactables`)
- Data tables: snake_case JSON files in `res://data/` (ADR-006); type keys use PascalCase `Definition` naming (e.g., `EnemyDefinition`).

## Version

Godot 4.7.1 stable (patch version pinned; see ADR-001).

## MVP scope

See `README.md` for full design doc.

## Key decisions

- See `docs/adr/` for architecture decision records.
- See `docs/research/game-dev-handbook.md` for the comprehensive development guide.
- See `docs/research/godot-47-supplement.md` for Godot 4.7 / GDScript specifics and genre-technical details.
- See `docs/research/design-and-release-supplement.md` for game design and production: push-your-luck evacuation balance, 4-resource economy, route-graph generation invariants, game feel, 2D lighting, playtesting/telemetry, itch.io/Steam release path.
- See `docs/research/production-and-ai-workflow-supplement.md` for production pipeline (prototype vs vertical slice), tool stack, CI/CD, production SaveManager reference, and the prompt library for AI sessions.
- **MCP Server (предпочтительно, не обязательно):** `@coding-solo/godot-mcp` (`.mcp.json`) удобен для интерактивного запуска, инспекции сцен и debug capture; отсутствие MCP не блокирует документационную работу и headless-проверки.
- **Negative scope:** Strict single-player PC focus. No multiplayer/RPC, no MOBA lane/tower logic, no idle/clicker numbers scaling, no mobile touch controls.
- No external dependencies for MVP core loop.
- Save format: JSON via `FileAccess` for save slots; `ConfigFile` (INI) only for settings (see ADR-001). Atomic write, 3 slots, backup.
- **Save typing:** `JSON.parse_string` returns every number as float — cast each integer field explicitly on read, via a typed DTO layer per section. See ADR-003.
- **Master seed** is capped to `2^53-1` so it survives a JSON round-trip intact; sub-seeds are derived, never stored. See ADR-004.
- Static definitions are JSON tables — see ADR-006.
- Extraction is available after any cleared node — see ADR-007.
- Expedition graph: 7 depth rows, 12–17 nodes, one 7-node player path — see ADR-008.
- Ranged enemies must remain fair within visible/player-accessible arena bounds — see ADR-009.
- Hub layout: fixed socket positions around lighthouse (no free drag-and-drop in MVP).
- Expedition navigation: sequential choice (2–3 visible options per step).
- Audio: deferred to Phase 2.
- Scout visual: human silhouette; greybox uses simple geometry first.
- Phase 1 readiness audit: `docs/research/phase-1-readiness-audit.md` (2026-07-31) — resolved contradictions, deferred spec gaps.
- Saves (SaveManager + RunState/ProfileState) are in scope of Phase 1 — see audit, item 2.

## Current status

- **Branch:** `прототип-дипсик`.
- **Implemented milestone:** T-03b (combat), T-04 (expedition), T-05 (hub/economy) — JOURNAL 2026-08-09/10.
- **Automated verification (Windows headless, Godot 4.7.1, 2026-08-14):** import, run_tests 79/79, combat_smoke 25/25, expedition_smoke 27/27, hub_smoke 20/20, GUT 6/6 (13025 ассертов) — все RC=0.
- **Owner combat gate:** WF-002 закрыт 2026-08-15 — владелец подтвердил, что повторный mini-gate после T-03b уже проходил; пропущена была запись, а не проверка.
- **Owner verification still required:** визуальный playtest полного цикла hub → expedition → combat → extraction/death → hub.
- **Current frontier:** WF-003 (owner-playable full loop).
- **Following ticket:** WF-004 (handoff gaps после playtest).
- **Runtime economy contract for WF-003:** canonical JSON uses Forge costs 0/5/12 Materials + 0/0/1 Memories; the older 0/70/140 + 0/6/14 unstable-loot values are a research calibration target, not the current build. WF-004 classifies any retuning after playtest.
- **Known T-05 UI gap:** all four socket positions exist, but empty `Socket1`–`Socket3` are invisible `Marker2D`; visible placeholders required by SPEC-02/Q-10 remain for WF-004 classification.
- **Known verification limitation:** headless scene flow (menu → hub) намеренно пропускается в headless-режиме.
- **Decision map:** [`MAP.md`](MAP.md).
- **Decision tickets:** [`docs/wayfinder/tickets/`](docs/wayfinder/tickets/).
- **Execution roadmap:** `docs/prototype/PLAN-v0.1-deepseek.md`.
- **Evidence/history:** `docs/prototype/JOURNAL.md`.
- **Canonical tracker:** local Markdown Wayfinder files; GitHub Issues are legacy/reference only.
- **Last status review:** 2026-08-15.
