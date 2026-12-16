# ТестИнтеграцииСервисДопПродуктов — how-to (волна 3)

Ручной e2e AddProd на стенде: list → select → confirm → payment → sales/list,
плюс release и blacklist. Вызовы идут через штатный транспорт
`ИнтеграцияСервисДополнительныхПродуктовСлужебный` и настройки ИБ.

## Пути

- Исходники: `artifacts/exchange/tb-pc-to-main/DEV-80268/epf-dump/ТестИнтеграцииСервисДопПродуктов/`
- Сборка: `vrunner compileepf <каталог обработки> <epf-dump>` (EPF_ROOT вне product git)

## Подготовка

1. Тестовая ИБ с модулями интеграции доп. продуктов и заполненной основной настройкой сервиса.
2. Файл → Открыть → `ТестИнтеграцииСервисДопПродуктов.epf`.
3. «Заполнять только пустые поля» оставьте включённым. «Подобрать данные из ИБ» или GUID.

## Волна 1–2 (как раньше)

| Кнопка | API | Что смотреть |
| --- | --- | --- |
| 1. offerings/list | POST /api/v1/offerings/list | `decision_id`, `offers[]` |
| Подставить decision_id / offer_id | — | поля select |
| 2. offerings/select | POST /api/v1/offerings/select | `activations[]`, `selection_id` |
| 3. offerings/release | POST /api/v1/offerings/release | до confirm; причина `client_refused` / `payment_missing` |

select по-прежнему шлёт `ends_at` с `+03:00` локально (обход форматтера без DEV-79166).

## Волна 3

Порядок после успешного select (не вызывайте release, если собираетесь confirm):

1. **4. sales/confirm** — обязателен `external_ref`. В тело уходят `parties.customer.client_ref`
   и `loan_context.scope_kind` / `scope_id` с формы. `signed_at` не передаём.
   Поле `registry_data JSON`: пусто для `guarantee`; для продуктов с реестром — массив объектов
   (`schema_code` + поля схемы). После успеха `activation_id` подставится сам, если есть в ответе.
2. **Подставить activation_id из ответа** — из confirm / select / sales/list.
   **Из журнала** — `РС ЖурналИнтеграцииСервисДополнительныхПродуктов` по GUID заявки.
3. **Сгенерировать payment_ref** — UUID факта оплаты (в 1С это GUID ППИ).
4. **5. sales/payment** — `activation_id` + `payment_ref` + `amount`. `paid_at` не шлём.
5. **6. sales/list + сверка** — `external_ref`. В блоке сверки: активации сервиса
   (`money_state` / `payment_state` / `service_state`) и срез РС состояний ДП по клиенту.
   В main нет `activation_id` в РС — итог количественный, цены сверяйте глазами.

## Черный список

`client_ref` = GUID контрагента с формы.

| Кнопка | API |
| --- | --- |
| 7. blacklist/upsert | POST /api/v1/blacklist/upsert `{items:[{client_ref, reason}]}` |
| 8. blacklist/remove | POST /api/v1/blacklist/remove `{items:[{client_ref}]}` |
| 9. blacklist/list | POST /api/v1/blacklist/list; если client_ref заполнен — фильтр `client_refs` |

После upsert повторный list/select того же клиента должен учитывать отсев витрины сервиса.

## Замечания

- Ошибки не поднимаются диалогом.
- Confirm после release или payment без confirm дадут 4xx от сервиса — это ожидаемо.
- Пересборка: `vrunner compileepf` каталога обработки в `DEV-80268\epf-dump` с `--ibconnection` к ИБ TB-PC.


## DEV-80348 — deal_context на select

Для `loan_agreement` и `credit_line_tranche` перед `2. offerings/select` заполните
`subdivision` (GUID подразделения) и поля list: client_ref, requested_amount, term_days,
operation_kind, loan_kind. Они уходят в `deal_context`. Без subdivision select не уйдёт
на сервис (локальная проверка). `standalone` — без `deal_context`.

## sales/confirm (PharmIQ)

422 VALIDATION_ERROR / ERP_SNAPSHOT_INCOMPLETE по partner/seller — в теле не было полного `parties`.

Обработка на confirm всегда шлёт:
- `parties.customer`: client_ref, guid, full_name, inn, legal_or_physical, birth_date, gender
- `parties.seller`: guid, full_name, inn, kpp, bank_*, subdivision_* (тестовый снимок; subdivision_guid из поля формы)
- `registry_data`: массив `[{activation_id, schema_code=pharmiq, client_full_name, client_phone}]`

Перед confirm, если registry пустой/без activation_id — дозаполняется из полей формы автоматически.
Кнопка «Подставить registry_data PharmIQ» делает то же явно.

В «Тело запроса» после вызова должны быть `external_ref`, `parties.customer`, `parties.seller`, `registry_data` — не один плоский объект PharmIQ.