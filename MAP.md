# Threshold of Light — Wayfinder map

> Локальная карта решений проекта. Канонический tracker — файлы в
> `docs/wayfinder/tickets/`, а не GitHub Issues.
>
> `MAP.md` — индекс, не хранилище подробных решений. Каждое решение живёт
> ровно в одном ticket-файле; закрытые решения кратко попадают в раздел
> «Decisions so far».

## Destination

Подготовить Phase 1 Greybox к следующему автономному execution-циклу:
решения и оставшиеся проверки для полного owner-playable цикла
**hub → expedition → combat → extraction/death → hub** ясны, зафиксированы и
переданы в `docs/prototype/PLAN-v0.1-deepseek.md` без скрытых блокеров.

## Notes

- Это **строгая локальная адаптация Wayfinder**. Оригинальный скилл описывает
  карту как tracker issue; здесь tracker-specific операция выражена файлами.
- Wayfinder tickets — decision tickets (`research`, `prototype`, `grilling`,
  `task`), а не копии implementation-задач.
- Execution roadmap остаётся в
  [`docs/prototype/PLAN-v0.1-deepseek.md`](docs/prototype/PLAN-v0.1-deepseek.md).
  Его T-01…T-07 не нужно дублировать как Wayfinder tickets.
- GitHub Issues `#4…#14` — legacy/reference и не являются источником истины
  для локального workflow.
- Для локального fallback native blocking relationship заменяется полем
  `blocked_by` во frontmatter ticket-файла.
- Claim выполняется до работы: заполнить `assignee` и поставить
  `status: claimed`. Открытый ticket без assignee считается unclaimed.
- Одновременно разрешается закрывать не более одного ticket за сессию,
  кроме параллельного AFK research.

### Frontier query

Сначала перечисли физические tickets и проверь frontmatter. В frontier попадают
только файлы со `status: open`, пустым `assignee` и `blocked_by: []` либо только
закрытыми/out-of-scope блокерами:

```powershell
Get-ChildItem docs/wayfinder/tickets/*.md |
  Select-Object -ExpandProperty FullName
```

Локальный tracker намеренно оставляет проверку `blocked_by` читаемой человеком:
после resolution обновляются frontmatter dependent tickets. Каталог
`docs/wayfinder/tickets/` является физическим tracker-реестром.

## Decisions so far

<!-- Закрытые tickets добавляются сюда только после resolution и закрытия. -->

- **[WF-001](docs/wayfinder/tickets/001-phase1-scope-and-status.md) (resolved 2026-08-14):** канонический статус Phase 1 восстановлен — T-03b/T-04/T-05 реализованы, автотесты на Windows зелёные, owner playtest полного цикла не выполнен. По решению владельца папка `docs/ai-agents/` удалена (идея AI-профилей отменена).
- **[WF-002](docs/wayfinder/tickets/002-owner-combat-gate.md) (resolved 2026-08-15):** владелец подтвердил, что повторный combat mini-gate после T-03b уже был пройден и открыл T-04; в JOURNAL отсутствовал результат, а не сам gate. Неизвестные исходные дата/build/дословный ответ не выдумываются. Текущий frontier — WF-003.

## Not yet specified

- Какие дополнительные Phase 1 вопросы проявятся после owner playtest полного
  цикла, если текущие implementation gaps окажутся закрыты.
- Какие значения баланса стоит калибровать после получения playtest evidence,
  а не до него; известные расхождение экономики Кузницы и невидимые placeholders
  пустых сокетов уже адресованы в [WF-004](docs/wayfinder/tickets/004-phase1-handoff-gaps.md),
  но не классифицируются до [WF-003](docs/wayfinder/tickets/003-full-loop-playtest.md).

## Out of scope

- GitHub Issues как рабочий tracker.
- Дублирование implementation-задач T-01…T-07 в Wayfinder map.
- Файлы `.scratch/` и некоммитируемые ticket-реестры.

## Local tracker layout

```text
MAP.md
└── docs/wayfinder/tickets/
    ├── 001-phase1-scope-and-status.md
    ├── 002-owner-combat-gate.md
    ├── 003-full-loop-playtest.md
    └── 004-phase1-handoff-gaps.md
```

Каждый ticket — child этого map по полю `parent: MAP.md`. Подробности формата
и операций: [`docs/agents/issue-tracker.md`](docs/agents/issue-tracker.md).
