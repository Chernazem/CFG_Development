# CFG_Development — оболочка агентской разработки

Корень workspace — git-репозиторий [Chernazem/CFG_Development](https://github.com/Chernazem/CFG_Development), ветка `main`. Здесь канон флоу, skills, скриптов и правил. Продуктовый код 1С живёт в репозиториях из [repos/manifest.yaml](repos/manifest.yaml) и в эту оболочку не коммитится.

| Что меняем | Куда | Какой флоу |
|------------|------|------------|
| `.cursor/rules/`, `.cursor/skills/`, `tools/scripts/`, `docs/setup/`, этот файл | корень, `CFG_Development` | `.cursor/rules/workspace.mdc`. Без ключа `DEV-*`, LSP, Unit, Jenkins, Sonar. Правила и skills — сразу commit и push в `origin/main` (`.cursor/rules/shell-rules-skills-push.mdc`) |
| BSL, метаданные, тесты TB | `repos/conf-main` или его worktree | `.cursor/rules/critical-flow.mdc` и `repos/conf-main/AGENTS.md` |
| Расширения | `repos/extensions` или его worktree | `critical-flow.mdc` и `AGENTS.md` этого репо |
| OpenAPI | `repos/api-swagger` | `critical-flow.mdc` и `AGENTS.md` этого репо |

«Обновись с основного репозитория» про оболочку — `tools/scripts/update-cfg-development-shell.ps1` (`docs/setup/shell-sync.md`): в старте задачи и раз в сутки, отдельно на ноутбуке и на `TB-PC`. Эталон GitLab подтягивать отдельно, когда задача в продуктовом репо.

Runbook'и LSP, Unit, Jenkins и сети — в [`docs/setup/`](docs/setup/). В ответ их не копировать. EDT сейчас не используем.

## Роли

| Роль | Skill | Когда |
|------|-------|--------|
| Проджект-менеджер | `1c-project-manager` | План и постановка; исполнителей слать на `TB-PC` |
| Аналитик | `1c-analyst`, `requirements-writer` | ТЗ, user stories; FNC/ARC — canvas |
| Архитектор | `1c-architect` | Метаданные, интеграции, ADR |
| Разработчик | `1c-developer` | BSL и формы в `repos/<id>/` |
| Ревьюер | `task-implementation-review`, `1c-reviewer` | Перед передачей MR пользователю — полный skill `task-implementation-review` (`.cursor/rules/task-implementation-review-gate.mdc`). `1c-reviewer` — короткий чеклист по ходу работы |
| Тестировщик | `1c-tester` | `repos/<id>/tests/` |

Маршрутизация ролей и места артефактов — `.cursor/rules/multi-agent.mdc`. Состав навыков — [`docs/setup/ai-rules.md`](docs/setup/ai-rules.md) и [`docs/setup/cc-1c-skills.md`](docs/setup/cc-1c-skills.md). Каталог `cf-*` / `db-*` / `form-*` вызывать по имени.

Большой проект (волна, несколько DEV, каталог анализа) вести короткими чатами. Живой статус — `docs/analysis/<Project>/status.md`. Когда открывать новую вкладку и какой стартовый промпт дать пользователю — [`docs/setup/chat-sessions.md`](docs/setup/chat-sessions.md) и `.cursor/rules/chat-sessions.mdc`.

Перед push продуктовой ветки заполни [`docs/setup/pre-push-gate.md`](docs/setup/pre-push-gate.md). Описание продуктового MR — [`docs/setup/gitlab-mr-description.md`](docs/setup/gitlab-mr-description.md) (для читателя, который знает процесс только в общих чертах).

## Границы

- Один change set — один репозиторий, если нет явного кросс-репо плана.
- Реализация, ревью, LSP и локальный Unit по контуру 1С — на `TB-PC` (`.cursor/rules/pm-orchestration.mdc`). EDT не используем.
- Статусы Jira: при взятии задачи — «В работе», после кода / MR / Jenkins / `task-implementation-review` — «Проверка». При переводе в «В работе» срок исполнения — следующий будний день, первоначальная оценка — `1d`. «Релиз подготовлен», «Выполнена» и «Отменена» не менять (`.cursor/rules/jira-no-status-transitions.mdc`).
- При создании задачи в проекте Jira DEV исполнитель по умолчанию — Кузнецов Артем Данилович (`a.kuznecov@ftech.io`), если в постановке не назван другой (`.cursor/rules/jira-dev-default-assignee.mdc`).
- При создании задачи в проекте Jira DEV команда по умолчанию — «Команда последней надежды», если в постановке не названа другая (`.cursor/rules/jira-dev-default-team.mdc`).
- Ключ `DEV-XXXXXX` обязателен в продуктовых ветках, коммитах и MR (`.cursor/rules/dev-task-key-required.mdc`).
- Версию конфигурации (`Configuration.xml` → `<Version>`) в DEV-коммитах не поднимать: только релиз-менеджер при сборке релиза (`.cursor/rules/no-configuration-version-bump.mdc`).
- Секреты только в `.env`, `.env.*`, `secrets/`, `credentials.*` корня workspace. В правила, логи и MR их не копировать.
- Локальные тестовые EPF не коммитить в product git (`conf-main` / `extensions`): только `artifacts/exchange` или тестовое расширение — `.cursor/rules/no-local-epf-in-product-repos.mdc`, `docs/setup/local-test-epf.md`.
- Продуктовый MR передавать пользователю на ревью только после skill `task-implementation-review` на актуальном SHA (`.cursor/rules/task-implementation-review-gate.mdc`).
- Отставание tip MR от `main` не более 3 суток не блокирует передачу на ревью, если упавшие тесты есть в падениях сборок `main`, завершённых до начала отставания (`.cursor/rules/mr-review-handoff-lag.mdc`).
- Большой проект не продолжать месяцами в одном PM-чате: статус в `docs/analysis/<Project>/status.md`, смена вкладки — `.cursor/rules/chat-sessions.mdc`.

## Приоритет правил

1. `.cursor/rules/` репозитория, в котором лежит файл
2. `repos/<id>/AGENTS.md`
3. `.cursor/rules/` этой оболочки
4. Skills ролей
