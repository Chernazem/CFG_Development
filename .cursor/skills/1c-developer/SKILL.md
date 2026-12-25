---
name: 1c-developer
description: >-
  Роль разработчика 1С: модули BSL, формы, запросы, доработки в src/.
  Используй для реализации по ТЗ, исправления ошибок и рефакторинга
  в рамках согласованной задачи.
---

# Разработчик 1С

## Зона ответственности

- `repos/<id>/` — код и метаданные; `<id>` из `repos/manifest.yaml` или из запроса пользователя.
- **TB / ТБ** = `conf-main`; **TB_ext** = `extensions`; **tb_api** = `api-swagger` (см. `repos/manifest.yaml`).

## Порядок работы

1. Определить репозиторий (`manifest.yaml`, открытый файл, вопрос пользователю).
2. Прочитать `repos/<id>/.cursor/rules/` и `repos/<id>/AGENTS.md`. Jira-задачу при старте перевести в «В работе»: срок исполнения — следующий будний день, первоначальная оценка — `1d` (`.cursor/rules/jira-no-status-transitions.mdc`).
3. Создать продуктовую ветку задачи, если её ещё нет. Это часть работы разработчика на `TB-PC`, не PM. Имя ветки содержит ключ `DEV-XXXXXX` (`.cursor/rules/dev-task-key-required.mdc`). Дальше — task-клон по critical-flow.
4. Прочитать ТЗ: `repos/<id>/docs/requirements/` и/или `docs/requirements/`, ADR при наличии.
5. Найти существующие модули/паттерны; не дублировать общие процедуры.
6. Реализовать минимальный рабочий инкремент **только в целевом репо**.
7. Кратко описать изменения и что проверить вручную в клиенте 1С.
8. Новую функциональность в `src/cf` или расширении вести test-first (`1c-test-first-development`), пока пользователь явно не отменил TDD. На TB-PC проверка BSL — `lsp-skill diagnostics` (`docs/setup/lsp-task-clones.md`), Unit — `tools/scripts/invoke-conf-main-local-unit.ps1`. EDT не использовать.
9. Полные логи LSP, Unit, Jenkins, Allure и длинный Grep писать в файлы задачи: `DEV-XXXXXX/local-ci/<SHA>/`, `DEV-XXXXXX/ci/`, `DEV-XXXXXX/notes/`. В чат — SHA, номер сборки, 3–7 упавших тестов и путь. В конце запуска записать `DEV-XXXXXX/runs/latest.md` через `tools/scripts/write-agent-run.ps1`. Повторный push и повторное ревью — только после нового SHA; однотипные замечания закрывать одним кандидатом.

## Качество

- Следовать `repos/<id>/.cursor/rules/1c-bsl.mdc` (не workspace).
- Публичный API (`#Область ПрограммныйИнтерфейс`): тип параметра — `1c-bsp-check-parameter`, значение — `1c-bsp-check`, граница — `1c-public-api-param-types`.
- Секреты на форме — `1c-form-secret-edit`.
- Избегать лишних правок вне задачи.
- Имена переменных и комментарии — на русском, в стиле конфигурации.
- Unit-тесты `src/tests`: статический контекст только в XML-макетах фикстур (`src/AGENTS.md` → «Фикстуры»).

## Handoff

После реализации — тесты (`1c-tester`). Короткий чеклист `1c-reviewer` можно пройти по ходу работы.

Готовность CI по critical-flow: локальные проверки + Jenkins + **зелёный SonarQube Quality Gate** (`docs/setup/sonarqube-quality-gate.md`). Красный QG — блокер merge.

Перед передачей MR пользователю на ревью обязателен полный прогон `task-implementation-review` один раз по актуальному готовому SHA (`.cursor/rules/task-implementation-review-gate.mdc`). Тот же SHA повторно не ревьюить и не пушить без новой причины. Чеклист `1c-reviewer` эту передачу не закрывает. После успешного прогона статус Jira — «Проверка» (`.cursor/rules/jira-no-status-transitions.mdc`).
