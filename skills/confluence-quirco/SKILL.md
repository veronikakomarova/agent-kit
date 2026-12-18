---
name: confluence-quirco
description: Confluence (docs.quirco.com, docs.sanatorium-is.ru): поиск и чтение страниц через REST API. MCP-сервера нет. Использовать, когда пользователь просит найти/прочитать страницу в Confluence.
---

# Confluence через REST API

MCP-сервера для Confluence нет. Работа идёт через REST API с Bearer-токеном из переменных окружения. Значения токенов никогда не выводи.

## Подключения
Пары переменных (URL + токен), используй те, что присутствуют:
- `CONFLUENCE_QUIRCO_URL` + `CONFLUENCE_QUIRCO_TOKEN` — docs.quirco.com
- `CONFLUENCE_SANATORIUM_URL` + `CONFLUENCE_SANATORIUM_TOKEN` — docs.sanatorium-is.ru
- `CONFLUENCE_URL` + `CONFLUENCE_PERSONAL_TOKEN` — личный инстанс

Если переменной нет в процессе, прочитай пользовательскую: `[Environment]::GetEnvironmentVariable('CONFLUENCE_QUIRCO_URL','User')`.

## Авторизация
Заголовок `Authorization: Bearer <токен>` на каждый запрос.

## Основные запросы
| Действие | Запрос |
|---|---|
| Проверка доступа | `GET $URL/rest/api/user/current` |
| Поиск страниц (CQL) | `GET $URL/rest/api/content/search?cql=text~"запрос"&limit=10` |
| Страница по ID | `GET $URL/rest/api/content/{id}?expand=body.storage,space,version` |
| Дочерние страницы | `GET $URL/rest/api/content/{id}/child/page?limit=50` |
| Пространства | `GET $URL/rest/api/space?limit=50` |

Тело страницы приходит в формате storage (XHTML) в `body.storage.value`. Длинные страницы пересказывай кратко, не вставляй целиком.

В Git Bash JSON с кириллицей отправляй через файл: тело в heredoc, затем `--data-binary @file`.

## Проверка подключения
```bash
curl -s -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $CONFLUENCE_QUIRCO_TOKEN" \
  "$CONFLUENCE_QUIRCO_URL/rest/api/user/current"
```
Ожидается HTTP 200. 401/403 — токен протух или нет прав; 404 — неверный URL инстанса.
