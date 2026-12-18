---
name: confluence-quirco
description: Confluence (docs.sanatorium-is.ru, пространство sanatoriummanual): поиск и чтение руководства Sanatorium Desktop через REST API. Использовать перед тестированием, анализом требований и GUI-прогоном незнакомых модулей Sanatorium, а также по прямому запросу к Confluence.
---

# Confluence через REST API

MCP-сервера для Confluence нет. Работа идёт через REST API. Значения токенов никогда не выводи.

## Подключения
- **Рабочий инстанс:** `CONFLUENCE_SANATORIUM_URL` (`https://docs.sanatorium-is.ru`) + `CONFLUENCE_SANATORIUM_TOKEN` (резервная пара: `CONFLUENCE_URL` / `CONFLUENCE_PERSONAL_TOKEN`).
- **Рабочее пространство:** `sanatoriummanual` ("Санаториум: руководство", корневая страница `33357832`, ~337 страниц). Сейчас читается анонимно; при наличии `CONFLUENCE_SANATORIUM_TOKEN` передавай заголовок `Authorization: Bearer <токен>`.
- **Нерабочий инстанс:** `docs.quirco.com` (`CONFLUENCE_QUIRCO_URL`) закрыт SSO-прокси Authentik (`HTTP 302`) — не трать на него попытки; внутренние доки ищи в Outline (скилл `outline`).

Если переменной нет в процессе, прочитай пользовательскую: `[Environment]::GetEnvironmentVariable('CONFLUENCE_SANATORIUM_URL','User')`.

## Основные запросы
| Действие | Запрос |
|---|---|
| Проверка доступа | `GET $URL/rest/api/user/current` |
| Поиск в руководстве | `GET $URL/rest/api/content/search?cql=space=sanatoriummanual+and+text~"запрос"&limit=10` |
| Страница по ID | `GET $URL/rest/api/content/{id}?expand=body.storage,space,version` |
| Дочерние страницы | `GET $URL/rest/api/content/{id}/child/page?limit=50` |
| Пространства | `GET $URL/rest/api/space?limit=50` |

## Чтение в PowerShell 5.1 (UTF-8)
Сервер `docs.sanatorium-is.ru` не шлёт `charset=utf-8` в `Content-Type`, поэтому `Invoke-RestMethod` ломает кириллицу. Читай через `Invoke-WebRequest` + `StreamReader` (или `curl.exe`) и сразу очищай XHTML-теги:

```powershell
$url = [Environment]::GetEnvironmentVariable('CONFLUENCE_SANATORIUM_URL'); if (-not $url) { $url = [Environment]::GetEnvironmentVariable('CONFLUENCE_SANATORIUM_URL','User') }
$tok = [Environment]::GetEnvironmentVariable('CONFLUENCE_SANATORIUM_TOKEN'); if (-not $tok) { $tok = [Environment]::GetEnvironmentVariable('CONFLUENCE_SANATORIUM_TOKEN','User') }
$hdr = if ($tok) { @{ Authorization = "Bearer $tok" } } else { @{} }
$resp = Invoke-WebRequest -UseBasicParsing -Uri "$url/rest/api/content/33357832?expand=body.storage,version" -Headers $hdr -TimeoutSec 15
$sr = New-Object System.IO.StreamReader($resp.RawContentStream, [System.Text.Encoding]::UTF8)
$page = $sr.ReadToEnd() | ConvertFrom-Json
$plain = ($page.body.storage.value -replace '<[^>]+>', ' ' -replace '\s+', ' ').Trim()
```

Тело страницы приходит в формате storage (XHTML) в `body.storage.value`. Не вставляй сырой XHTML в ответ целиком — пересказывай маршрут и правила кратко.
