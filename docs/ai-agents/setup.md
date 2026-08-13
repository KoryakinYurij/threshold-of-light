# setup.md — команды MiniMax для создания 4 профилей

> **Сейчас профили спроектированы, но не созданы.** Создание требует
> явного одобрения владельца и предварительной проверки независимым
> агентом (см. секцию «Для независимого ревьюера» в `README.md`).

## Предусловия

1. **CLI MiniMax установлен** и доступен команде `mavis`. Проверить:
   ```
   mavis agent list
   ```
   В списке должны быть как минимум `general`, `coder`, `verifier`,
   `mavis`. Если нет — починить окружение.
2. **Все 4 черновика профилей** прочитаны и одобрены:
   - `profiles/godot-architect.md`
   - `profiles/godot-game-dev.md`
   - `profiles/godot-tester.md`
   - `profiles/godot-build-engineer.md`
3. **Решения, зафиксированные** в `decisions.md`, не изменились.
4. **Пользователь дал согласие** на создание.

## Что создаём

Каждый профиль — папка в `C:\Users\Fixed\.minimax\agents\<slug>\` с
тремя файлами (формат, который MiniMax ожидает):

- `persona.md` — короткий «характер» (3–7 строк).
- `system_prompt.md` — длинный «что делать / что не делать» (10–30 строк).
- `description.md` — однострочное описание для роутинга.

В нашей документации профили представлены одним файлом с тремя
секциями — при создании нужно разнести.

## Команды

> ⚠️ **Не запускай вслепую.** Сначала прогон через `mavis agent get`,
> чтобы убедиться, что такого профиля ещё нет. Потом создание.

### 1. godot-architect

```powershell
# Предпроверка
mavis agent get --agent_name godot-architect
# Ожидаем: ошибка "agent not found"

# Создание (persona и system_prompt из profiles\godot-architect.md,
# description — однострочная сводка)
mavis agent create `
  --name "godot-architect" `
  --display_name "Godot Architect" `
  --description "Планирует, исследует, пишет ADR и ответы на дизайн-вопросы. В прод-код не лезет." `
  --persona @profiles\godot-architect.md `
  --system_prompt @profiles\godot-architect.md `
  --default_workspace_dir "D:\Code AI\Games\Godot v1"

# ⚠️ Содержимое profiles\godot-architect.md нужно разнести на
# persona.md и system_prompt.md вручную или скриптом. CLI не парсит
# секции автоматически.
```

### 2. godot-game-dev

```powershell
mavis agent get --agent_name godot-game-dev
mavis agent create `
  --name "godot-game-dev" `
  --display_name "Godot Game Dev" `
  --description "Имплементирует фичи по тикету. ADR-чек в начале, headless smoke в конце. Один тикет = один коммит." `
  --persona @profiles\godot-game-dev.md `
  --system_prompt @profiles\godot-game-dev.md `
  --default_workspace_dir "D:\Code AI\Games\Godot v1"
```

### 3. godot-tester

```powershell
mavis agent get --agent_name godot-tester
mavis agent create `
  --name "godot-tester" `
  --display_name "Godot Tester" `
  --description "Гоняет GUT, headless smoke, ищет пробелы в покрытии. В прод-код не лезет." `
  --persona @profiles\godot-tester.md `
  --system_prompt @profiles\godot-tester.md `
  --default_workspace_dir "D:\Code AI\Games\Godot v1"
```

### 4. godot-build-engineer

```powershell
mavis agent get --agent_name godot-build-engineer
mavis agent create `
  --name "godot-build-engineer" `
  --display_name "Godot Build Engineer" `
  --description "Сборка под Windows. export_presets.cfg, build.cmd, headless-импорт. Не пушит то, что не билдится." `
  --persona @profiles\godot-build-engineer.md `
  --system_prompt @profiles\godot-build-engineer.md `
  --default_workspace_dir "D:\Code AI\Games\Godot v1"
```

## Пост-проверка

После создания всех 4:

```powershell
mavis agent list
```

Ожидаем 8 агентов:

```
coder
general
godot-architect          ← новый
godot-build-engineer     ← новый
godot-game-dev           ← новый
godot-tester             ← новый
mavis
verifier
```

Затем точечная проверка одного из новых:

```powershell
mavis agent get --agent_name godot-architect
```

Должно вернуть описание и путь к `agentConfigDir`. Сверить с
`profiles/godot-architect.md` — содержимое должно совпадать по
смыслу (формат MiniMax может слегка отличаться).

## Откат

Если что-то пошло не так:

```powershell
mavis agent delete --agent_name godot-architect
# повторить для других
```

Затем — правки в `profiles/*.md` → `mavis agent create` заново.

## Что делать, если CLI MiniMax не поддерживает нужные флаги

`mavis agent create` может не принимать `--persona` / `--system_prompt`
как `@file` ссылки. В этом случае:

1. Создать профиль с минимальным набором флагов.
2. Вручную положить `persona.md` и `system_prompt.md` в
   `C:\Users\Fixed\.minimax\agents\<name>\`.
3. Сверить через `mavis agent get`, что содержимое подхвачено.

Если и ручная правка не работает — зафиксировать в `JOURNAL.md`
и вернуться к этому позже. Профили в `docs/ai-agents/profiles/`
остаются как **спецификация** и работают как reference даже без
регистрации в MiniMax.
