# SonarQube Quality Gate (MR TB)

Обязательный контроль готовности Merge Request для `conf-main` (`1c/TB`) и других репо контура, где pipeline содержит Sonar.

## Где в pipeline

В `repos/conf-main/build/build.jenkinsfile`:

1. Stage `Анализ SonarQube с результатами тестов` — `stepSonarScanner`.
2. Stage `SonarQube Quality gate` — `waitForQualityGate abortPipeline: true` (ошибка stage ловится в `catchError` → часто `UNSTABLE` сборки).

Сервер: корпоративный SonarQube (см. ссылки в UI Jenkins / GitLab check; для смежных проектов встречается `sonar2.centrofinans.ru`).

## Правило для агента / разработчика

| Условие | Действие |
| --- | --- |
| QG **OK** (зелёный) | Можно считать Sonar-gate пройденным |
| QG **ERROR** / красный / stage FAILURE | Блокер merge: разобрать new code issues, исправить, push, новый мониторинг |
| Сборка `UNSTABLE` из‑за QG при зелёных тестах | Тот же блокер — не закрывать задачу «потому что unit зелёный» |
| Сборка ещё без stage Sonar | Продолжать heartbeat 30m, не объявлять готовность |

Готовность CI (critical-flow): локальные проверки + актуальный MR + Jenkins без падений/MR-only UNSTABLE **и** зелёный SonarQube Quality Gate. Передача MR пользователю на ревью — следующим шагом, после skill `task-implementation-review` на том же SHA (`.cursor/rules/task-implementation-review-gate.mdc`).

## Evidence в статусе / MR

После терминальной сборки зафиксировать:

```text
SonarQube Quality Gate: OK | ERROR
- Jenkins build: <url>
- Sonar project / dashboard: <url if available>
- Blocking findings: none | list (rule, file, message)
```

В описании MR — краткий итог QG; при ERROR — список блокеров и что исправлено в следующем push.

## Локальный предконтроль (TB-PC)

Перед push обязателен [LSP всех уровней](lsp-task-clones.md) на проекте task-клона. `ERROR=0` не гарантирует зелёный QG: `TooManyReturns` может прийти как Information, `Typo` как Hint. Серверные метрики и состав правил могут отличаться.

При красном QG раздели:

- Замечания кода: сопоставь с сохранённым JSON этого SHA. Если замечание было видно — выясни, почему его пропустили, проверь остальные места того же класса. Если нет — сравни версии, профиль, порог, область анализа.
- Дубли и покрытие: проверь затронутые блоки и исполняемые ветви. При неожиданном нуле проверь файл покрытия, объём, соответствие путей и лог импорта, сравни с соседними сборками. Отсутствующие данные — не доказательство отсутствия тестов.
- Нет ответа Sonar или сорван импорт: готовность не подтверждена. Не создавать фиктивный коммит; действовать по правилу повторов `.cursor/rules/jenkins-mr-monitor.mdc`.