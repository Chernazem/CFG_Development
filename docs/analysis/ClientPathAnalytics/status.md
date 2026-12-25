# ClientPathAnalytics — статус

Срез: 2026-12-25 13:37 (UTC+5)
Фаза: ci
Текущий чат: `PM · ClientPathAnalytics · status 2026-12-25`

## Сейчас
- Цель фазы: закрыть открытые правки журнала `СобытияПутиКлиента` и исторические догоны, не начиная новую постановку воронки.
- В работе: [DEV-80574](https://jira.centrofinans.ru/browse/DEV-80574) MR [!7620](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7620), агент [DEV-80574](https://cursor.com/agents/bc-ed92d34b-2247-4481-9830-946087ba727b) run `run-6d28eafb`; [DEV-80550](https://jira.centrofinans.ru/browse/DEV-80550) MR [!7622](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7622); [DEV-80549](https://jira.centrofinans.ru/browse/DEV-80549) разовая EPF; [DEV-80558](https://jira.centrofinans.ru/browse/DEV-80558) ещё без ветки.
- Следующий шаг: дождаться rebase и доработок ревью !7620; по !7622 нужен явный повтор сборки того же SHA после ABORTED #4; DEV-80558 стартовать после того, как !7620 зафиксирует версию обработчика; DEV-80549 ждёт прогон на целевой ИБ.

## Задачи и MR
| Ключ | Роль / агент | MR | SHA | Jenkins / QG | Готовность |
|------|----------------|----|-----|--------------|------------|
| DEV-80574 | TB-PC, [агент](https://cursor.com/agents/bc-ed92d34b-2247-4481-9830-946087ba727b) | [!7620](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7620) | `56187ecf65e4e67139a3b952baeed6ea5aa526e6` | #4 UNSTABLE, QG OK; unit: фон печати и два `Тест_ДеньОстановкиНачисления_*` | нет: конфликт с `main` `ca6707a0`, ревью требует доработки; Jira В работе |
| DEV-80550 | TB-PC, агент IDLE | [!7622](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7622) | `7770fe6a77a1e8cbd11f49a8bcc5650f2399a183` | #4 ABORTED на checkout: «Прервано пользователем Агент 1с Василий»; QG этого SHA нет; #3 прошлого SHA UNSTABLE | нет: mergeable, отстаёт от `main` на 6 коммитов; нужен повтор той же ревизии; Jira Ожидание |
| DEV-80558 | не запущена | нет | — | — | нет: Jira Ожидание, ветки нет; DEV-80557 влит |
| DEV-80549 | EPF, не product git | нет MR | сборка в `artifacts/exchange/tb-pc-to-main/DEV-80549/` | локальная проверка 23.12 на файловой ИБ | нет: прогон на tb_copy/проде не выполнен; Jira Ожидание |
| DEV-80551 | влито | [!7623](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7623) merged | `e81e3f1f1119c39231a22416ea93ef0fa87ecb1b` | — | Релиз подготовлен |
| DEV-80557 | влито | [!7621](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7621) merged | `ed942ef48f3f67f72adac56c3fbb4d8f42d4df0e` | — | Релиз подготовлен |
| DEV-80406 | влито | [!7503](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7503) merged | `00691b5d2e25197df83179c1ada48927fceb76fb` | — | Выполнена |
| DEV-79843 | старый хвост | tb_ext !10528 closed | `5d798b2fa3c45debb692474525536b1a116f7f4c` | — | Backlog, в текущую фазу не брать |

`origin/main` = `ca6707a0f2cd13886de74a5d527c0ba5d64022e5`, конфигурация `1.2.2138.0`. Jenkins `main` #3443 ещё building; последние завершённые #3442 и #3441 UNSTABLE.

## Блокеры
- !7620 конфликтует с `main`. Пересечения: docs feature/technical, `ОбновлениеИнформационнойБазыЗаймы`, `СобытияПутиКлиента`, тестовый `СобытияПутиКлиента.xml`, `src/tests/Configuration.xml`. Предыдущий run завис на первой фразе; его сняли и отправили новый follow-up: rebase плюс доработки ревью.
- Ревью !7620 на `56187ecf`: обработчик не берёт `РефинансированиеТраншаКредитнойЛинии` и не отбирает расхождения полей DEV-80557, если сумма выдачи и договор уже совпадают. Код запроса на tip это подтверждает.
- Обработчик DEV-80574 сейчас `1.2.2137.0`, ниже версии `main` `1.2.2138.0`. После rebase нужна следующая свободная версия, не занимать `1.2.2138.0` открытой DEV-80550.
- !7622: одна ABORTED, не серия из трёх. Empty-commit не делать. Повтор той же ревизии — только по явной команде.
- DEV-80549: клиент TB-PC `8.3.27.1936` не соединялся с сервером копии `8.3.27.2074`. Целевой прогон делает ответственный на ИБ с совпадающей платформой.
- DEV-80558 не стартовать параллельно с правкой тех же модулей в !7620. Версии обработчиков DEV-80406 / DEV-80550 / DEV-80551 / DEV-80574 не занимать.

## Решения этой фазы
- 2026-12-25: живой статус проекта вести здесь.
- 2026-12-25: !7620 сначала rebase на текущий `main` и закрытие обязательных доработок ревью в одном запуске TB-PC.
- 2026-12-22: пустой клиент в уже записанном `ЗаявкаСоздана` дозаполняет обработчик обновления DEV-80550, не отдельная EPF.
- 2026-12-23: DEV-80549 остаётся разовой внешней обработкой в `artifacts/exchange`, конфигурацию не меняет.

## Артефакты
- README: [README.md](README.md)
- Саммари: [project-summary.md](project-summary.md)
- Обсуждения: [discussions.md](discussions.md)
- Промпт DEV-80558: `artifacts/exchange/main-to-tb-pc/DEV-80558/developer.md`
- Промпт текущего запуска DEV-80574: `DEV-80574/prompts/ci-rebase-review-2026-12-25.md`
- EPF DEV-80549: `artifacts/exchange/tb-pc-to-main/DEV-80549/NOTES.md`

## Handoff
- Этот чат держит фазу ci. Новую вкладку открывать, когда !7620 и !7622 выйдут из текущего CI или пользователь снова попросит сводку после длинной сессии.
- AddProd в эту вкладку не тащить: у него свой `docs/analysis/AddProdNewService/status.md`.
