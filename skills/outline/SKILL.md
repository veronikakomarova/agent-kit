---
name: outline
description: Outline wiki (outline.quirco.com): документы, коллекции, поиск через MCP. Использовать, когда пользователь просит найти/создать документ в Outline.
---

# Outline Quirco

Доступ идёт через MCP-сервер `outline` (https://outline.quirco.com/mcp). Авторизация: Bearer-токен из переменной окружения `OUTLINE_API_KEY` (bearerTokenEnvVar в манифесте). Значение токена никогда не выводи.

## Как работать
- Используй инструменты MCP-сервера `outline`: поиск документов, чтение, создание, правка, коллекции.
- Если MCP-инструментов не хватает, используй REST API: базовый URL из `OUTLINE_URL` (https://outline.quirco.com), POST-запросы на `/api/<метод>`, заголовок `Authorization: Bearer $OUTLINE_API_KEY`. Пример: `POST /api/documents.search` с телом `{"query":"..."}`.
- Не выдумывай ID документов и коллекций — сначала найди поиском.

## Проверка подключения
```bash
curl -s -o /dev/null -w "%{http_code}" -X POST "https://outline.quirco.com/mcp" \
  -H "Authorization: Bearer $OUTLINE_API_KEY" \
  -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"check","version":"1.0"}}}'
```
Ожидается HTTP 200. REST-проверка: `curl -s -X POST -H "Authorization: Bearer $OUTLINE_API_KEY" "$OUTLINE_URL/api/auth.info"`.
