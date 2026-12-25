# AddProdNewService — статус

Срез: 2026-12-25 13:34 (UTC+5)
Фаза: ci
Текущий чат: `PM · AddProdNewService · status 2026-12-25`

## Сейчас
- Цель фазы: довести открытые MR DualWrite до закрытого CI и явных блокеров контракта, без новой волны.
- В работе: [DEV-80567](https://jira.centrofinans.ru/browse/DEV-80567) MR [!7624](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7624); [DEV-80568](https://jira.centrofinans.ru/browse/DEV-80568) MR [!7628](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7628); [DEV-80641](https://jira.centrofinans.ru/browse/DEV-80641) MR [!7654](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7654).
- Следующий шаг: агент TB-PC [DEV-80641 DualWrite сумма ППТ](https://cursor.com/agents/bc-44e16520-a7a6-4c7f-a101-0e16a0ab4877) снимает терминальный итог [MR-7654 #1](https://jenkins.centrofinans.ru/job/TB/job/TB/job/MR-7654/1/); по !7624 повтор CI того же SHA — только после явной команды; код обычного `Переоформление` и `РефинансированиеСобственногоДоговора` не расширять, пока нет ответов из [service-questions-2026-12-25.md](service-questions-2026-12-25.md).

## Задачи и MR
| Ключ | Роль / агент | MR | SHA | Jenkins / QG | Готовность |
|------|----------------|----|-----|--------------|------------|
| DEV-80567 | TB-PC, conf-main | [!7624](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7624) | `19f83d36dd83e618d8f4c2c04b53572a6ab79ac5` | [#2](https://jenkins.centrofinans.ru/job/TB/job/TB/job/MR-7624/2/) FAILURE: юнит дошёл до `generic.xml`, сбор покрытия упал (`background debugger poll failed`), `genericCoverage.xml` нет, QG не запускался; новой сборки нет | нет: CI SHA не закрыт; Jira Ожидание; tip отстаёт от `main` на 40 коммитов с 24.12 06:32 МСК |
| DEV-80568 | TB-PC, conf-main | [!7628](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7628) | `fbda69617b21c28c4ecfd6fb86214f1f74903bfb` | [#3](https://jenkins.centrofinans.ru/job/TB/job/TB/job/MR-7628/3/) UNSTABLE, QG OK; Allure: один broken `Тест_Печать_ДобавленыПодписьИПечать`; тот же тест broken на main [#3442](https://jenkins.centrofinans.ru/job/TB/job/TB/job/main/3442/) и [#3441](https://jenkins.centrofinans.ru/job/TB/job/TB/job/main/3441/) | почти: CI SHA разобран как фон main; `task-implementation-review` этого SHA в описании MR нет; Jira Ожидание; отставание от `main` 10 коммитов с 25.12 09:03 МСК |
| DEV-80641 | [TB-PC агент](https://cursor.com/agents/bc-44e16520-a7a6-4c7f-a101-0e16a0ab4877), conf-main | [!7654](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7654) | `66d3450b0fa152d7640cacce6832e238322e2a23` | [MR-7654 #1](https://jenkins.centrofinans.ru/job/TB/job/TB/job/MR-7654/1/) `building`, стадия «Первый запуск»; GitLab pipeline [239163](https://gitlab.centrofinans.ru/1c/TB/-/pipelines/239163) running с 25.12 10:54 МСК; QG ещё нет; tip совпадает с `main` | нет: сборка не разобрана; Jira Backlog команды |
| DEV-80639 | агент [DEV-80639 DualWrite confirm](https://cursor.com/agents/bc-40ddcc0e-c3a8-4fe6-b742-45d2875bf346) в Cursor `ACTIVE`, ветки и MR нет | нет | — | — | нет: Backlog команды; ждёт контракт `activation_id` / confirm |
| DEV-80640 | агент [DEV-80640 DualWrite tb_facts](https://cursor.com/agents/bc-5ded36a0-2b4d-4489-a820-9f4a4d96887f) в Cursor `ACTIVE`, ветки и MR нет | нет | — | — | нет: Backlog команды; сверка регистра ждёт снимок каталога |
| DEV-80267 | волна 3, tb_ext | [tb_ext !10627](https://gitlab.centrofinans.ru/1c/tb_ext/-/merge_requests/10627) | `4fd2992b72e79bf84050968d7eb446fc5552d17d` | GitLab pipeline success 14.12 | нет: Jira Backlog, MR открыт с 14.12 |
| DEV-80268 | волна 3, EPF | нет | — | — | нет: Backlog, ветки нет |
| DEV-80566 | влито | [!7611](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7611) merged | `5ae84f5d75ba502e7eb4aa2fd6cbe46dc9c5e7c7` | — | Релиз подготовлен |
| DEV-80044 | влито | [!7270](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7270) merged | `0451883c432f392d33c19768d0a8e5583a2dcbf4` | — | Релиз подготовлен |
| DEV-80042 | влито | [!7271](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7271) merged | `44158da502192e1f7d24d830d85de9227f1e162d` | — | Релиз подготовлен |

Jenkins API открыт в этой сессии 25.12 ~13:34 UTC+5. `main` tip `ca6707a0f2cd13886de74a5d527c0ba5d64022e5`; последняя завершённая main [#3442](https://jenkins.centrofinans.ru/job/TB/job/TB/job/main/3442/) UNSTABLE; [#3443](https://jenkins.centrofinans.ru/job/TB/job/TB/job/main/3443/) ещё building.

## Блокеры
- Владелец пилота не подтвердил обычное офисное `Переоформление` и `РефинансированиеСобственногоДоговора`. До ответа ТБ эти ветки в сервис не отправляет.
- Нет ответа, какой `coverage_scope.scope_id` считать идентификатором транша. До ответа другой `scope_id` не подставлять.
- !7624: FAILURE инфраструктуры покрытия на SHA `19f83d36`. Повтор того же SHA — только после явной команды, не empty-commit. Empty commit без команды запрещён.
- !7654: мониторинг ведёт агент `bc-44e16520-a7a6-4c7f-a101-0e16a0ab4877` (последний heartbeat 25.12 13:30 UTC+5: сборка ещё на «Первый запуск»). Новый агент на тот же MR не запускать.
- DEV-80641 в Jira остаётся «Backlog команды», хотя MR уже открыт и сборка идёт.
- Старый CFE [tb_ext !10628](https://gitlab.centrofinans.ru/1c/tb_ext/-/merge_requests/10628) (DEV-80238) всё ещё открыт; Jira DEV-80238 уже Выполнена.

## Решения этой фазы
- 2026-12-25: живой статус проекта вести здесь, не в длинном чате постановки.
- 2026-12-25: ответы сервиса 24.12 не закрыли вопросы 1–8 файла `service-questions-2026-12-25.md`.
- Обычное `Переоформление` и рефинансирование собственного договора не кодировать по предложению сервиса без подтверждения владельца.
- 2026-12-25 13:34: CI !7628 #3 сверен с Allure main #3442/#3441: единственное падение фоновое. К ревью пользователя этот SHA ещё не передавать: нет строки `task-implementation-review` в описании MR.
- 2026-12-25 13:34: повтор !7624 того же SHA не запускать без явной команды.

## Артефакты
- README: [README.md](README.md)
- План: [implementation-plan.md](implementation-plan.md)
- Открытые вопросы: [service-questions-2026-12-25.md](service-questions-2026-12-25.md)
- Задачи сервису 23.12: [service-tasks-2026-12-23.md](service-tasks-2026-12-23.md)

## Handoff
- Этот чат держит только фазу ci открытых DualWrite MR.
- Новую вкладку открывать, когда !7654 получит терминальный Jenkins/QG или когда пользователь даст команду на повтор !7624 / переход к ревью !7628.
- Какую вкладку открыть следующей: `CI · DEV-80641 · MR-7654` после терминальной сборки, либо `Review · DEV-80568` когда фаза ci закроет !7628.
- Первым сообщением: прочитать этот файл и `docs/setup/chat-sessions.md`; продолжить только текущую фазу; историю старого чата не поднимать.
