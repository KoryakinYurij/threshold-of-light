# Issue tracker

Канонический tracker проекта — локальная Wayfinder-карта и Markdown tickets:

- [`MAP.md`](../../MAP.md) — индекс решений и destination.
- [`docs/wayfinder/tickets/`](../wayfinder/tickets/) — физические decision
  tickets, по одному файлу на ticket.
- [`docs/prototype/PLAN-v0.1-deepseek.md`](../prototype/PLAN-v0.1-deepseek.md) —
  execution roadmap, не дубликат Wayfinder map.
- [`docs/prototype/JOURNAL.md`](../prototype/JOURNAL.md) — хронология evidence,
  проверок и owner observations.

GitHub Issues `#4…#14` сохранены как legacy/reference. Они не являются
источником истины для текущего локального workflow и не требуют двусторонней
синхронизации.

## Wayfinding operations

Эта секция — tracker-specific реализация локального fallback из Wayfinder.

### Map

- Карта — единственный корневой файл `MAP.md`.
- В карте фиксируются `Destination`, `Notes`, `Decisions so far`,
  `Not yet specified` и `Out of scope`.
- Карта — индекс: подробный ответ живёт только в ticket-файле.
- Открытые tickets не копируются в Decisions so far; их физический реестр —
  `docs/wayfinder/tickets/`.

### Ticket

Каждый ticket — отдельный Markdown-файл с YAML frontmatter:

```yaml
---
id: WF-001
title: Short decision name
parent: MAP.md
type: research | prototype | grilling | task
mode: AFK | HITL
status: open | claimed | resolved | out-of-scope
assignee:
blocked_by: []
---
```

Обязательные поля и смысл:

- `type` — один из Wayfinder ticket types.
- `mode` — `HITL`, если решение требует живого ответа владельца, иначе `AFK`.
- `status: open` — ticket не claim-нут.
- `status: claimed` — assignee заполнен до начала работы.
- `blocked_by` — список `id` блокирующих tickets; это fallback для нативных
  dependency edges, которых у локального Markdown tracker нет.

Тело ticket содержит `Decision / question`, `Why it matters`, `Context`,
`Work`, `Done when`, `Evidence to record` и `Resolution`.

### Claim и frontier

1. Найди открытый ticket без незакрытых `blocked_by`.
2. До чтения внешних источников и до работы заполни `assignee` и поставь
   `status: claimed`.
3. Если ticket заблокирован, не обходи блокировку и не закрывай его.
4. Frontier — tickets со статусом `open`, пустым `assignee` и только закрытыми
   блокерами.
5. За одну сессию не закрывай более одного ticket, кроме параллельного AFK
   research.

### Resolution

После работы:

1. Запиши ответ в `Resolution` самого ticket-файла.
2. Добавь точные ссылки на evidence.
3. Поставь `status: resolved` или `status: out-of-scope`.
4. Добавь краткую строку в `MAP.md` → `Decisions so far` со ссылкой на ticket.
5. Если решение породило новые вопросы, создай новые ticket-файлы и убери
   соответствующий фрагмент из `Not yet specified`.

### Разделение планов и решений

Wayfinder tickets отвечают на вопросы и фиксируют решения. Implementation
слайсы T-01…T-07 живут в PLAN и не должны дублироваться в MAP как decision
tickets. Если ручная работа нужна только для разблокировки решения, её можно
оформить ticket-ом `type: task`.

## Другие операции

`to-tickets`, `triage`, `to-spec` и `code-review` могут использовать этот
локальный tracker. Не создавать `.scratch/`-копии и не заводить параллельный
GitHub workflow.
