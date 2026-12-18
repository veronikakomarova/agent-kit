---
name: youtrack
description: YouTrack (youtrack.quirco.com): задачи, баги, проекты через MCP. Использовать, когда пользователь просит найти/создать/изменить задачу или баг в YouTrack.
---

# YouTrack Quirco

Доступ идёт через MCP-сервер `youtrack` (https://youtrack.quirco.com/mcp). Авторизация: Bearer-токен из переменной окружения `YOUTRACK_TOKEN` (прописана в манифесте как bearerTokenEnvVar). Значение токена никогда не выводи.

## Как работать
- Используй инструменты MCP-сервера `youtrack` напрямую: поиск задач, чтение, создание, правка, комментарии.
- Поиск — на языке запросов YouTrack: `project: SAN #Unresolved`, `for: me`, `State: Open`.
- Не знаешь ID проекта или поля — сначала запроси список проектов/полей через MCP, не выдумывай.

## Баги
- Шкала приоритетов: Show-stopper, Critical, Major, Normal, Minor.
- Шаги и предусловия пиши в инфинитиве ("Открыть ИБ", "Нажать 'Сохранить'").
- Структуру баг-репорта бери из скилла `bug-report`, если он установлен.

## Проверка подключения
Если MCP-инструменты недоступны, проверь руками:
```bash
curl -s -o /dev/null -w "%{http_code}" -X POST "https://youtrack.quirco.com/mcp" \
  -H "Authorization: Bearer $YOUTRACK_TOKEN" \
  -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"check","version":"1.0"}}}'
```
Ожидается HTTP 200. Если переменной нет в процессе, прочитай пользовательскую: `[Environment]::GetEnvironmentVariable('YOUTRACK_TOKEN','User')`.
