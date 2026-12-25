# Pre-push gate

Заполнять перед push продуктовой ветки (`conf-main`, `extensions`, `api-swagger` и их task-клоны). Для правок оболочки `CFG_Development` шаблон не нужен.

## Когда разрешён push

1. Сначала проверь зависимости и целевую ветку. Если соседний MR меняет те же методы или тесты и скоро вливается, согласуй очередь и собери итоговый кандидат после зависимости. Не обновляй ветку только из-за счётчика behind. При конфликте, обязательном требовании проекта или изменении зависимого контракта — обнови базу и перепроверь результат.
2. Заверши локальные правки и self-review всего diff. Зафиксируй кандидат локальным коммитом. До финальных проверок сохрани HEAD и merge-base; после каждого изменения кандидата повтори проверки. Публикация Draft тоже запускает CI.
3. На TB-PC собери в `DEV-XXXX/local-ci/<SHA>/` отчёты LSP всех уровней, время и параметры Unit, итог runner, копию XML, список обязательных тестов, разбор отклонений. Не сохраняй секреты. Прогоны разработки с фильтром не заменяют финальный полный Unit `conf-main`.
4. Проверь описание. Новый MR: подготовь **отправляемый** текст с блоком из `.gitlab/merge_request_templates/Default.md`. Открытый MR: возьми актуальное `description` из GitLab, сохрани флажки, при необходимости исправь до push и перечитай. При каждой последующей правке проверяй и отправляемый, и перечитанный текст. Между push и созданием MR повторно сверь HEAD и текст.
5. Для `conf-main` выполни скрипт ниже. Ошибка, неполные данные, другой SHA или неразобранное замечание — **BLOCKED**. Исправь причину локально. Не подменяй проверку комментарием «проверит Jenkins». В чат дай причину и следующий шаг. Полные отчёты остаются в `DEV-XXXX/local-ci/<SHA>/`. Повторный push того же SHA без новой причины не делать.

## Проверка conf-main (PowerShell, из корня workspace)

```powershell
$repo = 'repos\DEV-123 conf-main'
$candidate = git -C $repo rev-parse HEAD
$lsp = "DEV-123\local-ci\$candidate\lsp"
$lspStart = [datetime]::UtcNow
# В отдельный каталог $lsp запиши по одному полному JSON lsp-skill diagnostics на каждый изменённый BSL.
# До запуска Unit составь список точных имён из плана проверки, не из списка прошедших.
$required = @('Тест_ПримерУспех', 'Тест_ПримерОтказ')
$started = [datetime]::UtcNow
# Здесь выполни полный Unit по local-unit-ci.md, проверь exit code и лог, укажи реальный путь к XML.
.\tools\scripts\test-conf-main-prepush.ps1 -RepoRoot $repo -CheckedHead $candidate `
    -LspDirectory $lsp -LspStartedUtc $lspStart `
    -DescriptionPath 'DEV-123\mr.md' -UnitReport "$repo\.temp\tests-results\xunit\generic.xml" `
    -UnitStartedUtc $started -ExpectedTests $required -TargetRef origin/main
```

В `-TargetRef` передай фактическую целевую ветку. `-ExpectedTests` — новые/изменённые и смежные сценарии, даже если тесты в diff не менялись. `-ReviewedBackground` допускает только точные имена **доказанных** посторонних падений с разбором в отчёте, не исключает обязательные тесты. Не задавай список из самих падений автоматически.

Скрипт проверяет HEAD, отсутствие незакоммиченных изменений в `src`, `build` и `.gitlab`, шаблон CI, повторные объявления методов в изменённых BSL, время и содержимое GenericExecution. Это обязательная команда флоу, не установленный Git hook.

Для изменённых BSL передай каталог только с JSON текущего прогона (`uri` файла task-клона, `diagnostics` — массив, включая `[]`). Каждый Error в файле и любая диагностика, начинающаяся в изменённой строке или затронутом методе, блокируют проверку. Скрипт выводит ключи `путь:строка:позиция:код` (строка с 1, позиция с 0). Только для подтверждённого фона или ложного срабатывания допустим `-ReviewedDiagnostics` — хеш-таблица из точного ключа и обоснования со ссылкой на сравнение. Не генерируй исключения автоматически и не переноси их между SHA.

Границы: определение методов текстовое, без разбора веток препроцессора. Новые замечания за пределами изменённых методов (в том числе в комментариях и вызывающем коде) выявляй сравнением полных отчётов. Сверь отдельно профиль, актуальность ИБ, завершение runner, отсутствие фильтра, связь XML с SHA и происхождение фона. Пустой отчёт после ошибки CLI не засчитывай.

## Отчёт

```text
Pre-push gate:
- Repo AGENTS read: <path>
- Task clone: <path>
- Candidate: HEAD / target / merge-base / reason for this push / dependencies
- conf-main preflight: command result / report paths / description source (draft or GitLab GET)
- DEV key in branch/commits/MR title: DEV-XXXXXX present / BLOCKED (missing)
- Shell sync: this machine not behind origin/main; stamp within 24h — yes/no
- EDT: not used
- Code check: LSP full MR diff — changed files / counts by severity / fixes or evidence for exceptions
- LSP: project running for task-clone; all diagnostic rules enabled in LSP service — yes/no/evidence
- Unit: invoke-conf-main-local-unit.ps1 + DEV-*/local-ci report
- Unit: DT build / settings and filter / start UTC / exit / total vs expected / failed / skipped / mandatory cases passed
- Unit/external failures caused by task: none / list with reasoning
- Unit-test quality self-review: business cases + XML fixtures for static data (no BSL constructors in Given) + strict expected equality checked
- External unstable analysis: not needed / checked failed tests for fixture/test/data impact
- Main baseline comparison for MR unstable: not needed / compared with last 5 completed main builds, running main ignored, MR-only failures analyzed and recorded in MR
- MR description sync after push: planned/done; matches actual branch diff/checks/failure analysis; written for a reader who knows the process only at a high level (`docs/setup/gitlab-mr-description.md`)
- Jenkins heartbeat plan: recurring every 30 minutes while build is running or not started; terminal build analyzed once, result reported, heartbeat stopped
- Jenkins 3× ABORTED stop: not triggered / armed (no auto-retrigger; wait for explicit command)
- SonarQube Quality Gate: planned after MR build / OK / ERROR (blocking findings…)
- Repo rules self-review: passed / issues fixed
- Configuration Version bump absent: yes (no `<Version>` change in Configuration.xml) / BLOCKED (revert; release manager only)
- MR encoding check planned/done: yes/no
```
