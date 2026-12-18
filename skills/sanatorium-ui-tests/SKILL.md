---
name: sanatorium-ui-tests
description: Подготовка локального стенда Sanatorium через QuircoStands и прогон GUI-автотестов sanatorium-autotests. Использовать, когда нужно поднять стенд для автотестов, прогнать UI-тесты, разобрать падение или выполнить вход в клиент.
---

# Стенд и прогон GUI-автотестов Sanatorium

Скил ведёт от пустой машины до результата `dotnet test`: поднять стенд через QuircoStands, подготовить учётку для входа, прогнать тесты, разобрать падение.

GUI-тест занимает мышь и клавиатуру. Во время прогона не трогай мышь, клавиатуру и не переключай окна.

## 1. Стенд через QuircoStands

Утилита лежит в `C:\Work\QuircoStands\QuircoStands.exe`, рядом `config.json` и `stands.json`. Вывод CLI перехватывай через файлы: так видно результат и код возврата.

```powershell
$out = "$env:TEMP\qs.out"
$err = "$env:TEMP\qs.err"
$p = Start-Process -FilePath 'C:\Work\QuircoStands\QuircoStands.exe' -ArgumentList 'list' -WorkingDirectory 'C:\Work\QuircoStands' -RedirectStandardOutput $out -RedirectStandardError $err -PassThru -WindowStyle Hidden
$p.WaitForExit(120000) | Out-Null
Get-Content $out -Encoding UTF8
Get-Content $err -Encoding UTF8
```

Команды: `help` - справка, `list` - стенды, `doctor` - что мешает на машине, `start --stand <alias>` - запустить стенд, `stop --stand <alias>` - остановить, `password --stand <alias> --login <login> --password <pwd>` - задать пароль учётке в локальной базе.

Если `doctor` ругается на отсутствие `docker`, а SQL Server установлен локально (`MSSQLSERVER`), это не блокер: стенд работает с локальным SQL Server.

### Подготовка машины (один раз)

Если `start` пишет "Машина не подготовлена" или сервер не стартует из-за сертификата `SanatoriumCert` или URL ACL, выполни `prepare` от администратора. `Start-Process -Verb RunAs` не поддерживает редирект вывода, поэтому нужна временная обёртка `cmd`:

```powershell
$cmd = "$env:TEMP\qs-prepare.cmd"
Set-Content -Path $cmd -Encoding ASCII -Value "@echo off`r`n`"C:\Work\QuircoStands\QuircoStands.exe`" prepare > `"$env:TEMP\qs-prepare.out`" 2>&1"
Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "`"$cmd`"" -WorkingDirectory 'C:\Work\QuircoStands' -Verb RunAs
```

Пользователь подтверждает UAC. `prepare` включает .NET Framework 3.5 через DISM: это может занять 10 минут и больше. Дождись завершения процесса и строк `ok` в `%TEMP%\qs-prepare.out`.

### Запуск стенда

Псевдоним бери из `stands.json`. Для сборки из примера:

```powershell
$p = Start-Process -FilePath 'C:\Work\QuircoStands\QuircoStands.exe' -ArgumentList 'start', '--stand', 'Sanatorium_3.1.0.4364' -WorkingDirectory 'C:\Work\QuircoStands' -RedirectStandardOutput "$env:TEMP\qs-start.out" -RedirectStandardError "$env:TEMP\qs-start.err" -PassThru -WindowStyle Hidden
$p.WaitForExit(300000) | Out-Null
Get-Content "$env:TEMP\qs-start.out" -Encoding UTF8
```

Путь стенда для тестов возьми из `stands.json`, поле `stands[].path`. Это значение `SANATORIUM_PRODUCT_ROOT`. Для `Sanatorium_3.1.0.4364` это `C:\Work\QuircoStands\Sanatorium_3.1.0.4364`.

`start` может вернуть `FAIL клиент не подключился к серверу`, хотя стенд уже работает: клиент открыл окно `Login`. Проверь:

- процессы `Sanatorium.Server` и `Sanatorium.Client.App` запущены, у клиента окно `Login`;
- порты `8002` и `8003` слушаются;
- в `Server\Sanatorium.Server\Logs\log.txt` есть `Sanatorium Server started`.

Если всё это есть, переходи к тестам. Ошибка применения одного скрипта метаданных при старте сервера не всегда блокирует запуск: смотри итог по портам и строке `Sanatorium Server started`.

### Учётка для тестов

`LoginScenario` по умолчанию входит как `TestAdmin` / `pass`. Логин и пароль можно переопределить через `SANATORIUM_LOGIN` и `SANATORIUM_PASSWORD`.

В скрапе может не быть пользователя `TestAdmin`. Учётка `admin` в релизной сборке не пускает: сервер пишет `Incorrect password entered`, даже если пароль в базе задан. Не используй `admin` для тестов.

`QuircoStands.exe password --stand <alias>` без `--login` ищет системного администратора и в таком скрапе может не найти его. Порядок для локального стенда:

1. Задай базе `admin` пароль `pass` (сам `admin` в клиент не войдёт, пароль нужен для копирования):

```powershell
Start-Process -FilePath 'C:\Work\QuircoStands\QuircoStands.exe' -ArgumentList 'password', '--stand', 'Sanatorium_3.1.0.4364', '--login', 'admin', '--password', 'pass' -WorkingDirectory 'C:\Work\QuircoStands' -Wait
```

2. Создай `TestAdmin` копией `admin` с теми же ролями и правами. Выполняй только на локальной базе стенда:

```powershell
$sql = "SET NOCOUNT ON; IF NOT EXISTS (SELECT 1 FROM dbo.[User] WHERE Login='TestAdmin') BEGIN INSERT INTO dbo.[User] (Login, Password, CreatedDate, FirstName, LastName, MiddleName, IsActive, IsGroup, MotivationRatio, IsSellerMotivationBonusEnabled, ModifiedDate) SELECT 'TestAdmin', Password, GETDATE(), FirstName, LastName, MiddleName, 1, IsGroup, MotivationRatio, IsSellerMotivationBonusEnabled, GETDATE() FROM dbo.[User] WHERE Login='admin'; DECLARE @id bigint = SCOPE_IDENTITY(); INSERT INTO dbo.UserRole (UserId, SystemRoleId, CreatedDate) SELECT @id, SystemRoleId, GETDATE() FROM dbo.UserRole WHERE UserId=(SELECT UserId FROM dbo.[User] WHERE Login='admin'); INSERT INTO dbo.UserPermission (UserId, PermissionCode, IsDenied) SELECT @id, PermissionCode, IsDenied FROM dbo.UserPermission WHERE UserId=(SELECT UserId FROM dbo.[User] WHERE Login='admin'); END"
& 'C:\Program Files\Microsoft SQL Server\Client SDK\ODBC\180\Tools\Binn\SQLCMD.EXE' -S localhost -E -C -d 'Sanatorium_3.1.0.4364' -W -s '|' -Q $sql
```

После этого вход `TestAdmin` / `pass` проверен на стенде `Sanatorium_3.1.0.4364`.

## 2. Прогон тестов

Модульные тесты без окна (GUI-тесты пропускаются):

```powershell
dotnet test Sanatorium.Autotests.slnx --nologo
```

GUI-тесты:

```powershell
$env:DOTNET_CLI_UI_LANGUAGE = 'en'
$env:SANATORIUM_RUN_UI_TESTS = '1'
$env:SANATORIUM_PRODUCT_ROOT = 'C:\Work\QuircoStands\Sanatorium_3.1.0.4364'
$env:SANATORIUM_LOGIN = 'TestAdmin'
$env:SANATORIUM_PASSWORD = 'pass'
dotnet test tests/Sanatorium.UiTests --nologo --logger "console;verbosity=detailed"
```

Один сценарий: добавь `--filter "FullyQualifiedName~LoginTests"`.

По умолчанию при сбое входа тест перезапускает клиент 3 раза, каждый раз ждёт до 3 минут: прогон может занять около 9 минут. Для быстрой проверки стенда задай `$env:SANATORIUM_LOGIN_ATTEMPTS = '1'`.

`SANATORIUM_UI_ATTACH=1` нужен только для отладки на уже открытом клиенте: тогда тест не закрывает клиент и не запускает его заново.

## 3. Разбор падения

Артефакты последнего падения лежат в `artifacts/ui-tests`:

- `*.png` - скриншот окна в момент ошибки;
- `*.tree.txt` - дерево элементов UIA. Читай с `-Encoding UTF8` и ищи `Name='...'`.

Логи:

- сервер: `<SANATORIUM_PRODUCT_ROOT>\Server\Sanatorium.Server\Logs\log.txt`;
- клиент: `<SANATORIUM_PRODUCT_ROOT>\Client\Sanatorium.Client.App\Logs\log.txt`.

Типичные причины:

- `Элемент не скрылся: окно входа` - неверный логин или пароль либо пользователя нет. В дереве окна входа ищи текст ошибки, в логе сервера - `Attempt to authenticate failed` или `Incorrect password entered`.
- В логе клиента `DirectoryNotFoundException` про `Starter\AForge.Controls.dll` - известная безвредная ошибка копирования стартера. Тест запускает клиент через `Starter.bak`.
- Сервер не стартует - смотри `Server\Sanatorium.Server\Logs\log.txt`. Если там `Не удаётся найти сертификат X.509 ... SanatoriumCert`, выполни `QuircoStands.exe prepare` от администратора.
