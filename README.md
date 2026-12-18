# agent-kit

Централизованное хранилище глобальных правил и скиллов для провайдеров в T3 Code: Antigravity, OpenCode (DeepSeek), Claude Code и Codex (`https://github.com/veronikakomarova/agent-kit`). Источник правды лежит здесь; в системные каталоги провайдеров файлы попадают через `adapters\generate.ps1` и `install.ps1`.

Процедура внесения правок и обновления потребителей описана в скилле `manage-agent-kit` (`skills/manage-agent-kit/SKILL.md`).

## Безопасность

- Репозиторий должен быть **приватным**: в инструкциях есть внутренние адреса сервисов Quirco.
- Никогда не сохраняй в репозиторий токены, пароли, заголовки авторизации и файлы с учётными данными — секреты берутся из переменных окружения Windows (уровень User) и Git Credential Manager.

## Структура

| Путь | Назначение |
|---|---|
| `AGENTS.md` | Общие глобальные правила (язык, стиль "Пиши, сокращай", кавычки, TestOps, Quirco-подключения) |
| `adapters/overlays/` | Правила для конкретных провайдеров (`antigravity.md`, `opencode.md`, `claude.md`, `codex.md`) |
| `skills/` | Скиллы в формате `skills/<name>/SKILL.md` |
| `adapters/generate.ps1` | Генератор `dist/<tool>/` на чистом PowerShell 5.1 (UTF-8 без BOM) |
| `install.ps1` | Установщик в каталоги инструментов с `-DryRun`, `-Force`, бэкапом и `.state/<tool>.json` |

## Особенности сборки для T3 Code

- **Antigravity (`-Tool antigravity`)**: ставит `GEMINI.md` в `~/.gemini/GEMINI.md` (до 24 KB) и все скиллы в `~/.gemini/config/skills/`. Именно эти пути T3 Code подхватывает в изолированный `GEMINI_HOME`.
- **OpenCode (`-Tool opencode`)**: ставит `AGENTS.md` с воркер-оверлеем в `~/.config/opencode/AGENTS.md` и скиллы в `~/.config/opencode/skills/`, исключая оркестраторский скилл `deepseek-delegation` (чтобы воркер не делегировал сам себе).
- **Claude Code (`-Tool claude`)** и **Codex (`-Tool codex`)**: ставят `CLAUDE.md` / `AGENTS.md` и все скиллы в `~/.claude/` и `~/.codex/`.

## Генерация и установка

```powershell
cd C:\Work\Repos\agent-kit

# 1. Собрать dist/ для всех инструментов (или указать -Tool antigravity)
.\adapters\generate.ps1

# 2. Предпросмотр установки
.\install.ps1 -Tool antigravity -DryRun
.\install.ps1 -Tool opencode -DryRun

# 3. Установка (добавить -Force, если уже есть старые файлы — они сохранятся в backups/)
.\install.ps1 -Tool antigravity
.\install.ps1 -Tool opencode
```

## Обновление

Правишь `AGENTS.md`, `adapters/overlays/` или `skills/`, затем:

```powershell
cd C:\Work\Repos\agent-kit
.\adapters\generate.ps1
.\install.ps1 -Tool antigravity
.\install.ps1 -Tool opencode
git add -A; git commit -m "<что изменил>"; git push
```
