# DEV-80380 local xunit modal (2026-12-17 TB-PC)

## Verdict
Модалка ВОСПРОИЗВЕДЕНА. Jenkins «xunit без generic.xml / ABORTED» объясняется блокирующим диалогом платформы при старте Vanessa/xdd, не «медленными тестами».

## Timeline
- 17:59:33 monitor start
- 18:00:02 1cv8c pid=11692, главное окно disabled: `[КОПИЯ] «ПО Дистанционный помощник» /`
- 18:00:14 modal title=`1С:Предприятие`
- xddlog остановился на баннере Vanessa-ADD (1472 bytes), genericExecution.xml нет
- После OK клиент жив, но xunit не прогрессирует → прогон остановлен

## Exact modal text
К сожалению, возникла непредвиденная ошибка

Попробуйте повторить операцию.
Если ошибка повторится, попробуйте перезапустить приложение или обратитесь к администратору приложения или техническому специалисту.

Кнопка: OK
Ссылка: Сформировать отчет об ошибке

## Evidence
- DEV-80380/local-ci/modal-180014-pid11692.png
- DEV-80380/local-ci/modal-text-180014-pid11692.txt
- DEV-80380/local-ci/modal-monitor.log
- DEV-80380/local-ci/xddlog.log (stuck technical banner)
- artifacts/exchange/.../DEV-80380-modal.png

## Diff correlation
Ветка меняет DualWrite AddProd tracing (6 files). Сама модалка — generic platform «непредвиденная ошибка», без имени модуля в UI.
Тот же текст модалки был у чужих зависших 1cv8c DEV-80042/DEV-80044 до прогона → скорее общий локальный/инфра паттерн (xddTestRunner / ИБ / платформа), не уникальный BSL этой ветки. Empty-commit ретрай не делать.

## Command
invoke-conf-main-local-unit.ps1 -Phase RunUnit -RepoRoot "repos/DEV-80380 conf-main" -ArtifactsRoot "DEV-80380/local-ci"