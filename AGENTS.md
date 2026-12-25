# CFG_Development — оболочка агентской разработки

Корень workspace — git-репозиторий [Chernazem/CFG_Development](https://github.com/Chernazem/CFG_Development), ветка `main`. Здесь канон флоу, skills, скриптов и правил. Продуктовый код 1С живёт в репозиториях из [repos/manifest.yaml](repos/manifest.yaml) и в эту оболочку не коммитится.

| Что меняем | Куда | Какой флоу |
|------------|------|------------|
| `.cursor/rules/`, `.cursor/skills/`, `tools/scripts/`, `docs/setup/`, этот файл | корень, `CFG_Development` | `.cursor/rules/workspace.mdc`. Без ключа `DEV-*`, LSP, Unit, Jenkins, Sonar. Правила и skills — сразу commit и push в `origin/main` |
| BSL, метаданные, тесты TB | `repos/conf-main` или его worktree | `.cursor/rules/critical-flow.mdc` и `repos/conf-main/AGENTS.md` |
| Расширения | `repos/extensions` или его worktree | `critical-flow.mdc` и `AGENTS.md` этого репо |
| OpenAPI | `repos/api-swagger` | `critical-flow.mdc` и `AGENTS.md` этого репо |

Always-apply держит только индекс. Полные чеклисты critical-flow, Jenkins, Jira, DWH, MR и ревью читать по списку в `.cursor/rules/workspace.mdc` до соответствующего действия.

«Обновись с основного репозитория» про оболочку — `tools/scripts/update-cfg-development-shell.ps1`. Эталон GitLab подтягивать отдельно, когда задача в продуктовом репо. Runbook'и — [`docs/setup/`](docs/setup/). В ответ их не копировать. EDT сейчас не используем.

## Роли

| Роль | Skill | Когда |
|------|-------|--------|
| Проджект-менеджер | `1c-project-manager` | План и постановка; исполнителей слать на `TB-PC` |
| Аналитик | `1c-analyst`, `requirements-writer` | ТЗ, user stories; FNC/ARC — canvas |
| Архитектор | `1c-architect` | Метаданные, интеграции, ADR |
| Разработчик | `1c-developer` | BSL и формы в `repos/<id>/` |
| Ревьюер | `task-implementation-review`, `1c-reviewer` | Перед передачей MR пользователю — полный skill `task-implementation-review` |
| Тестировщик | `1c-tester` | `repos/<id>/tests/` |

Каталог `cf-*` / `db-*` / `form-*` вызывать по имени. Большой проект вести короткими чатами: статус в `docs/analysis/<Project>/status.md`, смена вкладки — `.cursor/rules/chat-sessions.mdc`. Срез пачки MR — `tools/scripts/snapshot-project-mrs.ps1`. На «ну что там?» PM читает `DEV-XXXXXX/runs/latest.md`. Продуктовую ветку создаёт агент-разработчик на `TB-PC`.

## Границы

- Один change set — один репозиторий, если нет явного кросс-репо плана.
- Реализация, ревью, LSP и локальный Unit по контуру 1С — на `TB-PC`.
- Секреты только в `.env`, `.env.*`, `secrets/`, `credentials.*` корня workspace.
- Продуктовый MR пользователю на ревью — только после `task-implementation-review` на актуальном SHA.

## Приоритет правил

1. `.cursor/rules/` репозитория, в котором лежит файл
2. `repos/<id>/AGENTS.md`
3. `.cursor/rules/` этой оболочки
4. Skills ролей
