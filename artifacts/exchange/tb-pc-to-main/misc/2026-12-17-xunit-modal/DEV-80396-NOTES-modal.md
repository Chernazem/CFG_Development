# DEV-80396 local xunit modal (2026-12-17 TB-PC)

## Verdict
Модалка ВОСПРОИЗВЕДЕНА. Тот же паттерн, что DEV-80380 / Jenkins ABORTED без generic.xml.

## Timeline
- 18:01:46 monitor start
- 18:02:16 1cv8c pid=16964, главное окно disabled title=`ТБ`
- 18:02:26 modal title=`1С:Предприятие`
- xddlog=1472 bytes (technical banner only), genericExecution.xml нет
- Прогон остановлен после фиксации скрина/текста

## Exact modal text
К сожалению, возникла непредвиденная ошибка

Попробуйте повторить операцию.
Если ошибка повторится, попробуйте перезапустить приложение или обратитесь к администратору приложения или техническому специалисту.

## Evidence
- DEV-80396/local-ci/modal-180226-pid16964.png
- DEV-80396/local-ci/modal-text-180227-pid16964.txt
- DEV-80396/local-ci/modal-monitor.log
- artifacts/exchange/.../DEV-80396-modal.png

## Diff correlation
Ветка: срок/каналы Flutter/Оплата в list/select офиса — другой scope, чем DEV-80380.
Одинаковая модалка на разных diff → не «баг конкретного MR-кода» в первую очередь; общий сбой открытия xddTestRunner/ТестированиеТБ на TB-PC (и вероятно Jenkins SCREEN). Empty-commit не пушить.

## Command
invoke-conf-main-local-unit.ps1 -Phase RunUnit -RepoRoot "repos/DEV-80396 conf-main" -ArtifactsRoot "DEV-80396/local-ci"