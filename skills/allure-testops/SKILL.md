---
name: allure-testops
description: Работа с Allure TestOps (kvirko.qatools.cloud, «тест-опс», «testops», «тестопс», «qatools», тест-кейсы, прогоны, лаунчи). Использовать ВСЕГДА, когда пользователь упоминает TestOps, даёт ссылку на kvirko.qatools.cloud или просит создать/найти/изменить тест-кейс. Работать через REST API с токеном из переменных окружения, а НЕ через браузер.
---

# Allure TestOps через API

## Работа на Windows (PowerShell)
Этот раздел заменяет предположения исходного навыка о Git Bash и недоступности JSON-инструментов.
- Используй PowerShell: Invoke-RestMethod, ConvertFrom-Json и ConvertTo-Json. Не устанавливай дополнительные инструменты для простых запросов.
- Бери ALLURE_ENDPOINT и ALLURE_TOKEN из окружения процесса; при отсутствии читай пользовательское окружение через [Environment]::GetEnvironmentVariable(name, 'User').
- Обменяй API-токен на JWT через POST /api/uaa/oauth/token, Content-Type application/x-www-form-urlencoded, поля grant_type=apitoken, scope=openid, token.
- JWT держи в памяти одного вызова. Не сохраняй токен в файлы и не выводи ответ авторизации.
- JSON отправляй как [Text.Encoding]::UTF8.GetBytes($json), Content-Type application/json; charset=utf-8.
- Примеры Bash ниже описывают логику запросов. Выполняй их эквивалент на PowerShell.
- Временные файлы клади в $env:TEMP и удаляй после работы.
- Тест-кейсы пиши кратко, с минимальными необходимыми предусловиями и однострочными ожидаемыми результатами.


## Главное
- **Не открывай браузер.** Весь доступ идёт через REST API.
- Учётные данные уже лежат в переменных окружения:
  - `ALLURE_ENDPOINT` — базовый URL (https://kvirko.qatools.cloud)
  - `ALLURE_TOKEN` — API-токен пользователя
- **Никогда не выводи токен или JWT** в чат и в вывод команд. Проверяй только длину (`${#JWT}`).

## Авторизация
API-токен сначала обменивается на JWT:

```bash
JWT=$(curl -s -X POST "$ALLURE_ENDPOINT/api/uaa/oauth/token" \
  --data-urlencode grant_type=apitoken --data-urlencode scope=openid \
  --data-urlencode "token=$ALLURE_TOKEN" \
  | sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p')
echo "jwt len ${#JWT}"   # должно быть > 0
```

Дальше во всех запросах: `-H "Authorization: Bearer $JWT"`. Переменные между вызовами Bash не сохраняются, поэтому либо делай всё одной командой, держи JWT в памяти одного вызова.

## Оформление текста

- Не использовать длинное тире (U+2014) в тест-кейсах и ответах пользователю. Вместо него использовать обычный дефис (-), двоеточие или перестроить предложение.

## Шаги тест-кейсов
Шаги и предусловия пиши в инфинитиве: "Открыть ИБ", "Нажать 'Сохранить'". Не в повелительном наклонении ("Откройте", "Нажмите").

## Разбор ссылок из UI
`https://kvirko.qatools.cloud/project/<projectId>/test-cases/<testCaseId>?treeId=<treeId>`

- `projectId` — проект (например, 3)
- `testCaseId` — тест-кейс
- `treeId` — дерево. **Папки в деревьях строятся по значениям кастомных полей**, это не настоящие папки. «Положить кейс на тот же уровень» = проставить ему те же значения кастомных полей, что у соседа.

## Полезные эндпоинты
| Действие | Запрос |
|---|---|
| Кейс (основные поля) | `GET /api/rs/testcase/{id}` |
| Кейс + кастомные поля | `GET /api/rs/testcase/{id}/overview` |
| Какие поля образуют дерево | `GET /api/rs/tree/{treeId}` (массив `fields`) |
| Создать кейс | `POST /api/rs/testcase` |
| Изменить кейс | `PATCH /api/rs/testcase/{id}` |
| Сценарий (шаги) | `GET/POST /api/rs/testcase/{id}/scenario` |

Если эндпоинт не отвечает или формат непонятен, смотри Swagger: `$ALLURE_ENDPOINT/swagger-ui.html`.

## Рецепт: создать пустой кейс рядом с существующим
1. `GET /api/rs/testcase/{id}/overview` → из `customFields` возьми пары: `id` значения и `customField.id`.
2. Создай кейс. **Имя обязательно**: если пользователь его не дал, ставь «Новый тест-кейс» и скажи, что его нужно переименовать.

```bash
cat > "$TEMP/tc.json" <<'EOF'
{"projectId":3,"name":"Новый тест-кейс","automated":false,
 "customFields":[{"id":<valueId>,"customField":{"id":<fieldId>}}, ...]}
EOF
curl -s -X POST -H "Authorization: Bearer $JWT" \
  -H "Content-Type: application/json; charset=utf-8" \
  --data-binary @"$TEMP/tc.json" "$ALLURE_ENDPOINT/api/rs/testcase"
```

3. Проверь через `/overview` нового кейса, что кастомные поля совпали.
4. Дай пользователю ссылку `$ALLURE_ENDPOINT/project/<projectId>/test-cases/<newId>?treeId=<treeId>`.

Пример из проекта 3, дерево 165: API → Accounting → «API для получения прайс-листов на услуги» — это значения 15740/15741/15742 полей 106 «Модуль» / 107 «Уровень 1» / 108 «Уровень 2».
