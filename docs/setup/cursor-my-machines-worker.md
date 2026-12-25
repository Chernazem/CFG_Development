# Cursor My Machines worker на ПК контура TB

Субагенты выполняют инструменты на всегда включённом Windows-ПК контура. Цикл модели — в облаке Cursor.

Имя машины: `TB-PC`. Корень worker: **весь workspace TB** (`D:\Dev Projects\TB` на контуре) — мультирепозиторий, не один git.

Вложенные клоны из `repos/manifest.yaml`:

| id | путь | GitLab |
|----|------|--------|
| `conf-main` | `repos/conf-main` | `1c/TB` |
| `extensions` | `repos/extensions` | `1c/TB_ext` |
| `api-swagger` | `repos/api-swagger` | `1c/tb_api` |

Скрипт старта передаёт `--worker-dir` на корень workspace **и** на каждый `repos/*` с `.git`. В [cursor.com/agents](https://cursor.com/agents) машина часто видна только под **primary** remote (`1c/TB`) — так устроен dashboard. Агент при этом видит все три каталога. В `%USERPROFILE%\.cursor\tb-worker.log` для каждого dir пишется `origin=…`. Idle-release выключен (`--idle-release-timeout 0`).

## Прокси (обязательно вне разрешённого региона Cursor)

Worker и PM-скрипты ходят в `api.cursor.com` через корпоративный outbound proxy (тот же, что `http.proxy` в Cursor IDE на ноутбуке). Без него API отвечает `permission_denied` / region.

В `%USERPROFILE%\.cursor\tb-worker.env` на **ноутбуке и на TB-PC**:

```text
HTTPS_PROXY=http://USER:PASS@proxy-ext.centrofinans.ru:3128
HTTP_PROXY=http://USER:PASS@proxy-ext.centrofinans.ru:3128
ALL_PROXY=http://USER:PASS@proxy-ext.centrofinans.ru:3128
NO_PROXY=localhost,127.0.0.1,.centrofinans.ru,centrofinans.ru,jenkins.centrofinans.ru,gitlab.centrofinans.ru
```

Значение брать из `http.proxy` в `%APPDATA%\Cursor\User\settings.json` (не коммитить в git). `install-tb-cursor-worker.ps1` при отсутствии `HTTPS_PROXY` один раз копирует `http.proxy` из настроек Cursor на этой машине.

`start-tb-cursor-worker.ps1` **больше не сбрасывает** proxy: если переменные заданы в `tb-worker.env`, они остаются у процесса `agent worker`. Внутренние `*.centrofinans.ru` идут мимо proxy через `NO_PROXY` (OpenVPN). После правки env — перезапуск задачи `TB-Cursor-Worker`.

Прокси и перезапуск worker на TB-PC — скриптами из клона `CFG_Development` (`tools/scripts/fix-tb-cursor-worker-proxy.ps1`, `apply-tb-worker-proxy-from-cursor-settings.ps1`). URL прокси берётся из `http.proxy` Cursor на этой машине. Каталог Яндекс.Диска для этого не нужен.

`launch-tb-machine-agent.ps1` передаёт тот же proxy в `curl -x`.

Не использовать Cursor-hosted Cloud VM: там нет 1С, `ibcmd`, Jenkins VPN.

## GitLab без окна Credential Manager

Агенты на TB-PC не должны получать UI Git Credential Manager. PAT кладётся в Windows CredMan **пользователя автологина worker**, в `tb-worker.env` — `GCM_INTERACTIVE=never`. Канон и скрипт: [tb-pc-git-credentials.md](tb-pc-git-credentials.md).

## Один раз / смена каталога

Автологин в Windows на контуре должен быть включён.

1. Держать корень workspace клоном `CFG_Development` и на ноутбуке, и на TB-PC. Актуальность правил — `tools/scripts/update-cfg-development-shell.ps1` в старте задачи и раз в сутки (`docs/setup/shell-sync.md`). Исходники 1С на контуре — `git pull` в `repos/*`. Расположение Яндекс.Диска, если понадобится большой файл или явная передача через диск: [yandex-disk.md](yandex-disk.md).

2. Personal API key: [cursor.com/dashboard/api](https://cursor.com/dashboard/api).
3. От пользователя автологина, **остановить** старый `agent worker`, затем:

```powershell
cd "D:\Dev Projects\TB"
powershell -NoProfile -File .\tools\scripts\install-tb-cursor-worker.ps1 `
  -WorkspaceRoot "D:\Dev Projects\TB" `
  -WorkerDir "D:\Dev Projects\TB" `
  -WorkerName "TB-PC"
```

Либо только перезапуск, если CLI и задача уже есть:

```powershell
# Soft restart (без кнопки питания и без Stop-ScheduledTask — Stop может зависнуть на --wait):
powershell -NoProfile -File "D:\Dev Projects\TB\tools\scripts\restart-tb-cursor-worker.ps1"
```

Если задачи ещё нет — тот же `install-tb-cursor-worker.ps1` (ставит и `TB-Cursor-Worker`, и watchdog `TB-Cursor-Worker-Watchdog`).

4. Проверка: [cursor.com/agents](https://cursor.com/agents) → **TB-PC**, workspace `D:\Dev Projects\TB`. Лог: `%USERPROFILE%\.cursor\tb-worker.log`. Agent stdout: `tb-worker-agent-out.log` (при рестарте ротируется в `tb-worker-agent-out.yyyyMMdd-HHmmss.log`).

## Offline при включённом ПК (bridge zombie)

Симптом: с ноутбука `POST /v1/agents/.../runs` → `startup_failed` / «machine is offline and may be asleep», Windows на TB-PC включена, интернет есть.

Причина обычно не sleep и не «упала» задача: процесс `agent worker` жив (watchdog по PID зелёный), а long-lived bridge к `api2.cursor.sh` через `proxy-ext` мёртв. Жёсткая перезагрузка кнопкой питания поднимает worker заново, но это следствие, не фикс.

Что делать:

1. Soft restart: `tools/scripts/restart-tb-cursor-worker.ps1` (не power button).
2. Диагностика: `tools/scripts/diag-tb-cursor-worker.ps1` → Desktop `tb-worker-diag.txt`.
3. Смотреть хвост `%USERPROFILE%\.cursor\tb-worker-agent-out.log`: `Starting bridge… retryCount`, `Iterator was closed`, `authentication is invalid`.

Автовосстановление: задача `TB-Cursor-Worker-Watchdog` каждые 5 минут (`%LOCALAPPDATA%\TB-autostart\watch-tb-cursor-worker.ps1`, канон в `tools/scripts/`; `install-tb-cursor-worker.ps1` копирует и регистрирует). Если PID нет — `Start-ScheduledTask`. Если PID есть, но в agent-out виден bridge-zombie (`retryCount` ≥ 3 без `Received frame` / `Private worker started` после, или auth invalid) — soft-kill worker-процессов + start (**не** `Stop-ScheduledTask`, cooldown 12 мин). Лог: `tb-worker-watchdog.log`.

`start-tb-cursor-worker.ps1`:

- **preflight** до 90 мин (`curl` api2 через `HTTPS_PROXY`);
- **вечный retry-loop** внутри задачи (лаунчер остаётся Running): после `auth-invalid` / proxy fail / любом exit — backoff 30–60 с и новый запуск;
- лог каждого запуска в **уникальный** `tb-worker-agent-out.run.*.log` (не общий файл с exclusive lock). Иначе после `Your authentication is invalid` хвост держит handle → rotate/start падают 1+ час (`WARN rotate agent-out failed` / `ReadAllBytes` locked), как 2026-12-02 08:00–09:35 MSK.

## Постановка задач

- [cursor.com/agents](https://cursor.com/agents), среда `TB-PC` (весь workspace, не только TB.git).
- Slack/GitHub: `worker=TB-PC`. Для `TB_ext` / `tb_api` не требовать совпадения с primary `1c/TB`: worker уже в корне TB. Если Cursor отвергнет «другой репозиторий» — перезапустить worker скриптом `start-tb-cursor-worker.ps1` (лишние `--worker-dir` с git origin).
- С чата PM: `tools/scripts/launch-tb-machine-agent.ps1` (`TB_WORKER_NAME=TB-PC` в `%USERPROFILE%\.cursor\tb-worker.env` на ноутбуке). По умолчанию в API **не** передаётся `repos[]` (цель — машина). `-RepoId` / `-StartingRef` попадают в префикс промпта. Для ключа `DEV-*` нужен `-PromptPath` с готовым промптом. Существующая ветка не обязательна: её создаёт агент-разработчик. Живой lock в `DEV-XXXXXX/runs/active-agent.json` второй запуск блокирует. `-BindRepo` — старое поведение: один GitLab URL.
