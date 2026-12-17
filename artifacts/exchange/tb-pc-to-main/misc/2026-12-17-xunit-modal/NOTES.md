# xunit hang = modal (2026-12-17)

Локальный разбор на TB-PC для DEV-80380 (MR !7480) и DEV-80396 (MR !7497).

## Вердикт
На обеих ветках сразу после старта Vanessa/xdd всплывает модалка платформы:

«К сожалению, возникла непредвиденная ошибка …»

Пока диалог открыт, xunit не пишет genericExecution.xml → Jenkins висит часами и уходит в ABORTED.

До прогона на машине уже висели те же модалки от DEV-80042/DEV-80044 (с утра) — паттерн не уникален этим двум MR.

## Файлы
- DEV-80380-modal.png / DEV-80380-modal-text.txt / DEV-80380-modal-monitor.log
- DEV-80396-modal.png / DEV-80396-modal-text.txt / DEV-80396-modal-monitor.log

## Не делать
Empty-commit ретрай Jenkins без устранения причины модалки.