---
name: outline
description: Outline wiki (outline.quirco.com): руководства пользователей, документация, аналитика и QA-материалы. Использовать перед тестированием, разбором требований и GUI-прогоном Sanatorium/Logus (MCP outline или REST API), а также по прямому запросу к Outline.
---

# Outline Quirco

Доступ работает через MCP-сервер `outline` (`https://outline.quirco.com/mcp`) и через REST API (`OUTLINE_URL`, `https://outline.quirco.com`). Авторизация: Bearer-токен из переменной `OUTLINE_API_KEY`. Значение токена никогда не выводи.

## Ключевые коллекции
| Коллекция | ID | Что внутри |
|---|---|---|
| `Руководства пользователей` | `e5f1d226-b5d1-4ba4-a189-e561bd3738b1` | `Санаториум v3.0`, `Logus HMS v3.49`, модули и сценарии |
| `Документация` | `500cd1be-0912-44cc-a19c-b36ea073f04f` | Проектная и техническая документация |
| `Тестирование` | `e238dade-55ac-4644-80ca-dd1969e30a92` | QA-регламенты, чеклисты, методики |
| `Аналитика` | `58584389-1c92-421b-8109-da07a78fbc6b` | Спецификации и требования |

## Как работать
1. Если в текущей сессии подключён MCP `outline` — используй его инструменты (`documents.search`, `documents.info`, `collections.*`).
2. Если MCP `outline` недоступен — используй REST API: `POST $OUTLINE_URL/api/<метод>` с заголовком `Authorization: Bearer $OUTLINE_API_KEY`.
3. Не выдумывай ID документов и коллекций — сначала найди поиском или запроси список документов коллекции.

## REST API в PowerShell 5.1 (UTF-8)
Передавай кириллицу байтами UTF-8 и читай ответ через `StreamReader`:

```powershell
$url = [Environment]::GetEnvironmentVariable('OUTLINE_URL'); if (-not $url) { $url = [Environment]::GetEnvironmentVariable('OUTLINE_URL','User') }
$key = [Environment]::GetEnvironmentVariable('OUTLINE_API_KEY'); if (-not $key) { $key = [Environment]::GetEnvironmentVariable('OUTLINE_API_KEY','User') }
$body = [System.Text.Encoding]::UTF8.GetBytes('{"query":"Санаториум","limit":10}')
$resp = Invoke-WebRequest -UseBasicParsing -Method Post -Uri "$url/api/documents.search" -Headers @{ Authorization = "Bearer $key"; "Content-Type" = "application/json; charset=utf-8" } -Body $body -TimeoutSec 15
$sr = New-Object System.IO.StreamReader($resp.RawContentStream, [System.Text.Encoding]::UTF8)
$result = $sr.ReadToEnd() | ConvertFrom-Json
```

## Проверка подключения
```bash
curl -s -X POST -H "Authorization: Bearer $OUTLINE_API_KEY" "$OUTLINE_URL/api/auth.info"
```
Ожидается HTTP 200 и `"ok":true`.
