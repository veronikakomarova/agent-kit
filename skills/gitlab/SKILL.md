---
name: gitlab
description: GitLab (mcpgit.quirco.com): репозитории, merge request, issues через MCP. Использовать, когда пользователь просит работу с GitLab Quirco.
---

# GitLab Quirco

Доступ идёт через MCP-сервер `gitlab` (https://mcpgit.quirco.com/mcp). Авторизация: Bearer-токен из переменной окружения `GITLAB_TOKEN` (bearerTokenEnvVar в манифесте). Значение токена никогда не выводи.

## Как работать
- Используй инструменты MCP-сервера `gitlab`: проекты, ветки, коммиты, merge request, issues, поиск по коду.
- Если MCP-инструмента не хватает, используй REST API: хост из переменной `GITLAB_HOST` (git.quirco.com), заголовок `Authorization: Bearer $GITLAB_TOKEN` или `PRIVATE-TOKEN`.
- Не выдумывай ID проектов и пути — сначала найди проект поиском.

## Проверка подключения
```bash
curl -s -o /dev/null -w "%{http_code}" -X POST "https://mcpgit.quirco.com/mcp" \
  -H "Authorization: Bearer $GITLAB_TOKEN" \
  -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"check","version":"1.0"}}}'
```
Ожидается HTTP 200. REST-проверка: `curl -s -o /dev/null -w "%{http_code}" -H "PRIVATE-TOKEN: $GITLAB_TOKEN" "https://$GITLAB_HOST/api/v4/user"`.
