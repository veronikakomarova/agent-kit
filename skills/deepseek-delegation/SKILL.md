---
name: deepseek-delegation
description: >-
  Use when delegating search, data gathering, routine analysis, or autotest
  implementation in T3 Code to DeepSeek V4.1 Flash 1214 (providerInstanceId
  "opencode_deepseek", model "deepseek/deepseek-flash"). Provides self-contained
  delegate_task brief templates, variant/isolation selection, and the autotest
  plan-code-review checklist.
---

# Делегирование в DeepSeek V4.1 Flash (T3 Code)

Таргет для `delegate_task`:
- `providerInstanceId`: `"opencode_deepseek"`
- `model`: `"deepseek/deepseek-flash"`
- `options.variant`: `"low"` (поиск, сбор данных, рутина; `"none"` для элементарного извлечения), `"high"` (написание и рефакторинг кода автотестов).
- `isolation`: `"shared"` по умолчанию; `"worktree"` только при параллельном запуске нескольких независимых задач на запись.
- `runtimeMode`: не задавать, если пользователь не запросил контролируемый режим.

Перед первым `delegate_task` в треде вызови `orchestrator_capabilities` один раз. Если `opencode_deepseek` недоступен — остановись и сообщи пользователю.

## Правила составления `task` (дочерний агент не видит историю родителя)

Каждый `task` обязан содержать:
1. Чёткую цель и режим доступа ("Строго только чтение" для `research` или список разрешённых файлов для `implementation`).
2. Точные пути к папкам/файлам, ветку или контекст проекта.
3. Ограничения (например, не трогать продовый код, не выводить секреты, использовать UTF-8 и прямые кавычки).
4. Ожидаемый формат и лимит объёма ответа (таблица, список путей со строками, команда и вывод тестов).
5. Запрет на передачу секретов: передавай только имена переменных окружения (`ALLURE_TOKEN`, `YOUTRACK_TOKEN` и т.д.) или указание брать пароль через Git Credential Manager.

## Шаблон 1: Поиск, сбор данных, рутина (`role: "research"`)

```json
{
  "title": "Research: <краткая тема>",
  "role": "research",
  "isolation": "shared",
  "mode": "wait",
  "timeoutMs": 45000,
  "target": {
    "providerInstanceId": "opencode_deepseek",
    "model": "deepseek/deepseek-flash",
    "options": { "variant": "low" }
  },
  "task": "Строго только чтение. Не изменяй файлы. Цель: <что найти/собрать>. Область поиска: <пути/команды>. Формат ответа: краткая выжимка до 30 строк с точными путями, строками, символами и фактами без воды."
}
```

Для долгих задач используй `mode: "async"` и жди завершения без опроса `task_status`.

## Шаблон 2: Разведка автотестов перед планом (`role: "research"`)

```json
{
  "title": "Autotest recon: <модуль/фича>",
  "role": "research",
  "isolation": "shared",
  "mode": "async",
  "target": {
    "providerInstanceId": "opencode_deepseek",
    "model": "deepseek/deepseek-flash",
    "options": { "variant": "low" }
  },
  "task": "Строго только чтение. Исследуй автотесты в <путь к тестам> для <модуль/фича>. Верни компактную сводку: 1) фреймворк и структуру каталогов; 2) базовые классы, фикстуры, Page Objects и API-клиенты, которые стоит переиспользовать; 3) 1-2 ближайших эталонных теста (пути и паттерны); 4) точную команду запуска одного теста и всей группы; 5) конвенции именования и очистки данных."
}
```

## Шаблон 3: Написание кода автотестов по плану (`role: "implementation"`)

```json
{
  "title": "Autotests: <фича/задача>",
  "role": "implementation",
  "isolation": "shared",
  "mode": "async",
  "target": {
    "providerInstanceId": "opencode_deepseek",
    "model": "deepseek/deepseek-flash",
    "options": { "variant": "high" }
  },
  "task": "Реализуй автотесты строго по плану ниже. Не меняй продовый код без явного указания.\n\nПлан:\n- Сценарии: <список кейсов, предусловия, шаги, проверки>\n- Файлы: <точные пути для создания/правки>\n- Переиспользовать: <базовые классы, фикстуры, Page Objects, хелперы>\n- Ограничения: без фиксированных sleep, изолированные тестовые данные и очистка, прямые кавычки, UTF-8, без секретов в коде\n- Проверка: выполни команду `<точная команда запуска тестов>`\n\nВерни краткий отчёт: 1) список изменённых файлов; 2) команда и фактический вывод прогона; 3) отклонения от плана или блокеры."
}
```

## Шаблон 4: Крупная доработка после ревью

Не отправляй замечания через `t3_thread_send`. Запускай новый `delegate_task` (`role: "implementation"`, `variant": "high"`, `isolation: "shared"`) со списком конкретных файлов, строк, замечаний и командой повторного прогона. Мелкие правки (опечатка, 1-2 ассерта, импорт) исправляй самостоятельно на основном агенте.

## Чеклист ревью автотестов (выполняет основной агент)

1. `git diff`: изменены только запланированные файлы, нет лишних правок и мусорных артефактов.
2. Покрытие: каждый сценарий и проверка из плана реализованы, ассерты проверяют реальный результат (не тавтологии и не пропуск ошибок).
3. Стабильность: нет `Thread.Sleep` / `time.sleep` / `waitForTimeout`, устойчивые локаторы, нет зависимости от порядка тестов, тестовые данные создаются и очищаются чисто.
4. Конвенции: переиспользованы проектные фикстуры, Page Objects и хелперы; нет дублирования.
5. Прогон: есть фактический вывод команды запуска тестов (прошло / упало / что не удалось запустить).

## Шаблон 5: UI-разведка маршрута перед GUI-сценарием (`role: "research"`)

```json
{
  "title": "UI recon: <сценарий>",
  "role": "research",
  "isolation": "shared",
  "mode": "wait",
  "timeoutMs": 60000,
  "target": {
    "providerInstanceId": "opencode_deepseek",
    "model": "deepseek/deepseek-flash",
    "options": { "variant": "low" }
  },
  "task": "Строго только чтение. Не меняй файлы и не проси/не выводи токены и пароли. Цель: собрать пошаговый маршрут в Sanatorium Desktop для сценария '<сценарий>'. Источники: 1) C:/Work/ui-runs/notes/ (прошлые поправки UIA, если есть); 2) C:/Work/Repos/sanatorium-dev/sources/Sanatorium.Client и Sanatorium.Common (*Module.cs, *ScreenView.xaml, *.style.xaml, подписи {lex:Loc ...}, x:Name, AutomationProperties.AutomationId, ViewModeController.EditCheck, диалоги); 3) Confluence CONFLUENCE_SANATORIUM_URL (docs.sanatorium-is.ru, пространство sanatoriummanual; читай в PowerShell 5.1 через Invoke-WebRequest + StreamReader UTF-8, без Invoke-RestMethod); 4) Outline (коллекция 'Руководства пользователей' e5f1d226-b5d1-4ba4-a189-e561bd3738b1 через MCP outline или REST OUTLINE_URL + OUTLINE_API_KEY). Формат ответа (до 35 строк): 1) модуль -> вкладка -> экран; 2) шаги маршрута с точными подписями {lex:Loc}, x:Name/AutomationId, правами EditCheck и диалогами; 3) ссылки на прочитанные страницы Confluence/Outline; 4) неочевидные места."
}
```

## Шаблон 6: Точечный доресерч при стопе на шаге N (`role: "research"`)

```json
{
  "title": "UI step debug: шаг <N>",
  "role": "research",
  "isolation": "shared",
  "mode": "wait",
  "timeoutMs": 45000,
  "target": {
    "providerInstanceId": "opencode_deepseek",
    "model": "deepseek/deepseek-flash",
    "options": { "variant": "low" }
  },
  "task": "Строго только чтение. Не меняй файлы и не пересматривай пройденные шаги 1..<N-1>. Цель сценария: <цель>. Пройденные шаги: <кратко 1..N-1>. Застряли на шаге <N>: <что пытались сделать>. Сейчас на экране: окно '<заголовок>', ошибка/факт '<текст>', фрагмент UIA '<фрагмент>'. Найди в C:/Work/Repos/sanatorium-dev/sources/Sanatorium.Client, Sanatorium.Common, C:/Work/ui-runs/notes/ и Confluence sanatoriummanual / Outline, почему шаг <N> не сработал и какой точный контрол, команда, право EditCheck или условие нужны. Ответ до 20 строк."
}
```
