---
name: rocketchat
description: Rocket.Chat (rocketchat.quirco.com): чтение сообщений, тредов, каналов и ссылок из задач через REST API. Использовать, когда пользователь даёт ссылку на rocketchat.quirco.com или просит найти/прочитать обсуждение в Rocket.Chat.
---

# Rocket.Chat через REST API

Работа идёт через REST API без браузера. Учётные данные хранятся в переменных окружения Windows (область `User`):
- `ROCKETCHAT_URL` - базовый URL (`https://rocketchat.quirco.com`)
- `ROCKETCHAT_AUTH_TOKEN` - персональный токен доступа
- `ROCKETCHAT_USER_ID` - ID пользователя

Никогда не выводи значения токена, user ID или заголовков в чат и не записывай их в файлы.

## Авторизация в PowerShell
```powershell
$rcUrl = ([Environment]::GetEnvironmentVariable('ROCKETCHAT_URL', 'User')).TrimEnd('/')
$rcTok = [Environment]::GetEnvironmentVariable('ROCKETCHAT_AUTH_TOKEN', 'User')
$rcUid = [Environment]::GetEnvironmentVariable('ROCKETCHAT_USER_ID', 'User')
$headers = @{ 'X-Auth-Token' = $rcTok; 'X-User-Id' = $rcUid }
```

## Основные запросы (чтение)
1. **Проверка авторизации:**
   `Invoke-RestMethod -Uri "$rcUrl/api/v1/me" -Headers $headers`
2. **Конкретное сообщение по ссылке (`?msg=<id>`):**
   `Invoke-RestMethod -Uri "$rcUrl/api/v1/chat.getMessage?msgId=<id>" -Headers $headers`
3. **Сообщения треда:**
   `Invoke-RestMethod -Uri "$rcUrl/api/v1/chat.getThreadMessages?tmid=<id>&count=50" -Headers $headers`
4. **Информация о канале или приватной группе и история сообщений:**
   - Публичный канал: `GET /api/v1/channels.info?roomName=<name>` и `GET /api/v1/channels.history?roomId=<rid>&count=20`
   - Приватная группа: `GET /api/v1/groups.info?roomName=<name>` и `GET /api/v1/groups.history?roomId=<rid>&count=20`
   - Личные сообщения (DM): `GET /api/v1/im.history?roomId=<rid>&count=20`
5. **Поиск сообщений в комнате:**
   `GET /api/v1/chat.search?roomId=<rid>&searchText=<query>`

## Ограничения
- По умолчанию доступ только на чтение.
- Отправка и редактирование сообщений (`chat.postMessage`, `chat.update`) - только по явному запросу и подтверждению пользователя.
