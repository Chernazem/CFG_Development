# AI rules и дополнительные навыки

Источник отдела: [1c/ai_rules](https://gitlab.centrofinans.ru/1c/ai_rules), ветка `main`.
Локальный клон для сверки: `.tools/ai_rules` (не править как рабочую копию задачи).
Последняя сверка оболочки с `main`: `0e2ff780c423b4bcfa8dac3b21cf270caa064a04`.

Дополнительный каталог XML/ИБ-операций: [`cc-1c-skills`](cc-1c-skills.md).

Always-apply оболочки — короткий индекс в `.cursor/rules/workspace.mdc`. Чеклисты critical-flow, Jenkins, Jira, DWH, описания MR и ревью подключаются по делу, их полные тексты не должны попадать в каждый шаг чата.

## Навыки из `1c/ai_rules`

| Skill | Когда использовать |
|-------|--------------------|
| `1c-project-manager` | План и постановка задач; исполнители на My Machines worker, не локальные субагенты этого ПК. Сессии чатов и `status.md` — `docs/setup/chat-sessions.md`. |
| `1c-queries` | Запросы к ИБ: MCP `execute_1c_query` или fallback `tools/scripts/query-1c-llm-requests.ps1`. |
| `1c-external-epf-authoring` | Внешние обработки `epf`, структура выгрузки, `vrunner compileepf`. |
| `1c-test-first-development` | Test-first доработки с YaxUnit; на TB-PC проверка кода — LSP, прогон — `invoke-conf-main-local-unit.ps1`. |
| `requirements-writer` | Постановка FNC/ARC в стиле Confluence, результат — Cursor Canvas. |
| `confluence-wiki-search` | Семантический поиск по wiki через n8n webhook. |
| `1c-bsp-check` | Проверка значения параметра только `ОбщегоНазначенияКлиентСервер.Проверить`. |
| `1c-bsp-check-parameter` | Проверка типа только `ОбщегоНазначенияКлиентСервер.ПроверитьПараметр`. |
| `1c-public-api-param-types` | Где в публичном API тип обязателен, значение желательно. |
| `1c-form-secret-edit` | Секрет на форме не уходит на клиент (GUID-маска + флаг `…Изменен`). |
| `1c-sql-translate` | SQL из ТЖ DBMSSQL → имена метаданных по снимку `*_dbschema`. |
| `1c-graylog-find-query` | Найти исходный запрос 1С по сообщению Graylog (Sql + Context). |
| `web-test-tb` | Нюансы web-test TB: одна browser-сессия, файловые `.mjs`, логин и открытие EPF. |
| `task-implementation-review` | Доказательное ревью реализации задачи/MR перед передачей MR пользователю. Обязательность — `.cursor/rules/task-implementation-review-gate.mdc`. |
| `1c-query-execution-analysis` | Замер строк и времени по временным таблицам запроса 1С, поиск узких мест, сравнение результата до и после оптимизации. Его вызывает раздел 5 `task-implementation-review`. |
| `jira-create-issue` | Заведение задачи в проекте DEV через MCP после подтверждения черновика. Статусы при создании не двигать; дальше — `.cursor/rules/jira-no-status-transitions.mdc`. |
| `copy-tb-contract` | Перенос одного договора займа из `tb_copy` в `tb_demo` через OData: ссылки, проведение, сверка движений. `tb_copy` только читать. |

Отдельский plugin также описывает OAuth MCP: GitLab, Jira, Confluence, Graylog (`plugin/mcp.json`). В этот workspace в `.cursor/mcp.json` добавлены Confluence и Graylog; GitLab/Jira обычно уже подключены как user MCP.

## Как обновлять

1. `git -C .tools/ai_rules pull` (VPN, `http.sslbackend=openssl`).
2. Сравнить `.tools/ai_rules/.cursor/skills/` и `.tools/ai_rules/plugin/skills/` с `.cursor/skills/`.
3. Переносить осознанно, не затирая локальные адаптации TB (пути workspace, fallback 1c-queries, canvas FNC/ARC).
4. После обновления сверить этот файл, `AGENTS.md` и `.cursor/rules/workspace.mdc`. Для `task-implementation-review` обновить commit в `.cursor/skills/task-implementation-review/SOURCE.md` и в `.cursor/rules/task-implementation-review-gate.mdc`; текст skill не разбавлять правилами TB.
