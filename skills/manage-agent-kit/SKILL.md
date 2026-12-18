---
name: manage-agent-kit
description: >-
  Use whenever the user asks to add, edit, or remove global instructions,
  rules, skills, overlays, or orchestration settings. Guides proposing and
  applying changes in C:/Work/Repos/agent-kit, regenerating dist, reinstalling
  for consumer tools (antigravity, opencode, claude, codex), and syncing with
  GitHub.
---

# Обновление глобальных правил и скиллов через `agent-kit`

Единый источник правды: `C:\Work\Repos\agent-kit` (`https://github.com/veronikakomarova/agent-kit`).

Никогда не редактируй напрямую установленные файлы в `~/.gemini/`, `~/.config/opencode/`, `~/.claude/`, `~/.codex/` — все изменения вносятся в `agent-kit` и раскатываются на потребителей.

## Порядок работы

### 1. Предложить правку через `agent-kit`
Если пользователь просит добавить или изменить правило, скилл или оркестрацию (и ещё не попросил сразу применить):
- сразу предложи сделать изменение в `C:\Work\Repos\agent-kit` и обновить потребителей;
- назови конкретные файлы в `agent-kit`, которые изменятся;
- назови потребителей для обновления (по умолчанию `antigravity` и `opencode`; `claude` и `codex` — по запросу);
- уточни, нужно ли сразу сделать `git commit` и `git push` в GitHub.

### 2. Куда вносить изменения в `C:\Work\Repos\agent-kit`
- **Общие правила для всех провайдеров:** `AGENTS.md`.
- **Оркестрация и делегирование (главный агент):** `adapters/overlays/antigravity.md`, `adapters/overlays/claude.md`, `adapters/overlays/codex.md`.
- **Правила воркера OpenCode (`opencode_deepseek`):** `adapters/overlays/opencode.md` (не добавлять туда правило делегирования в DeepSeek).
- **Скиллы:** `skills/<name>/SKILL.md` (+ `references/`, `scripts/` при необходимости). Если скилл нужен только оркестратору и не нужен OpenCode, добавь его имя в `SkipSkills` для `opencode` в `adapters/generate.ps1`.
- **Кодировка и стиль:** UTF-8 без BOM, прямые кавычки (`"` и `'`), без секретов и токенов.

### 3. Пересборка и обновление потребителей
```powershell
cd C:\Work\Repos\agent-kit
.\adapters\generate.ps1
.\install.ps1 -Tool antigravity -DryRun
.\install.ps1 -Tool opencode -DryRun
.\install.ps1 -Tool antigravity
.\install.ps1 -Tool opencode
```
- Проверь вывод `generate.ps1`: `GEMINI.md` для Antigravity обязан быть меньше `24 000 B` (желательно `< 20 000 B`).
- Если `install.ps1` сообщает `CONFLICT` (файл у потребителя правили руками), покажи пользователю разницу и только после согласия запускай с `-Force` (старая версия уйдёт в `backups/`).
- Повторный запуск `.\install.ps1 -Tool antigravity` и `-Tool opencode` должен показать только `SAME=...`.

### 4. Проверка
- После существенных правок правил или скиллов проверь загрузку в новом треде (или короткой read-only проверкой `delegate_task` в T3 Code), что правила попали в `RULE[user_global]`, а новые скиллы видны без битой кодировки.

### 5. Синхронизация с GitHub (по запросу или подтверждению)
```powershell
cd C:\Work\Repos\agent-kit
git status
git diff --cached
git add -A; git commit -m "<краткое описание изменений>"; git push
```
- Перед коммитом убедись, что в диффе нет токенов/паролей, а `dist/`, `backups/`, `.state/` не попали в индекс.
