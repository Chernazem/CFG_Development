# DEV-80348 — ТестИнтеграцииСервисДопПродуктов (deal_context)

Не для GitLab product. Канон: этот каталог обмена.

Дата исходников: 2026-12-16, parties.seller + registry_data PharmIQ на confirm (e38b5f1)
Дата сборки: 2026-12-16 14:11 (TB-PC), vrunner compileepf OK, размер 30133; исходники SHA e38b5f1aa931449dcb14a192fb6a4d3b45bdfe8d
Платформа: 8.3.27.1936. ИБ: файловая `DEV-80346/local-ci`.

## Зачем

Стенд сервиса начал отвечать на `offerings/select` кодом `DEAL_CONTEXT_REQUIRED`
для `loan_agreement` / `credit_line_tranche`. В EPF тело select не содержало `deal_context`.

## Что изменено

- Select собирает `deal_context` из полей формы (client_ref, subdivision, requested_amount,
  term_days, operation_kind, loan_kind).
- На форме поле `subdivision` (GUID подразделения сделки).
- Кнопка «Подставить subdivision из ИБ» — GUID из заявки (`external_ref`) или договора/транша (`scope_id`).
  Также подставляется при «Подобрать данные из ИБ».
- Для `standalone` `deal_context` не шлётся.
- Если контекст нужен, но поля неполные — select не вызывается, текст ошибки в форме.
- В list при заполненном subdivision передаётся `Подразделение` (когда conf-main это подхватит).

## Файлы

- `epf-dump/` — исходники
- `ТестИнтеграцииСервисДопПродуктов.epf` — собрано на TB-PC (`vrunner compileepf`)
- Копия `.epf` также в `epf-dump/`

## Как проверить

1. Открыть EPF, сценарий ТраншКЛ / обычная выдача.
2. Нажать «Подставить subdivision из ИБ» (или заполнить GUID вручную).
3. list → подставить decision_id / offer_ids.
4. `2. offerings/select (пересчёт)` — в теле `deal_context`, без `accepted_decision_id`. HTTP не 409. Поле `accepted_decision_id` заполняется из ответа; `decision_id` с list не затирается.
5. `2b. offerings/select (бронь)` — шаг 1 + шаг 2: list `decision_id` + `accepted_decision_id`. Успех: `activations[].state=reserved`.
6. Для PharmIQ: `Подставить registry_data PharmIQ` (activation_id, ФИО, телефон) → `4. sales/confirm`.

## Скачать

После push в CFG_Development / main:

- Каталог: https://github.com/Chernazem/CFG_Development/tree/main/artifacts/exchange/tb-pc-to-main/DEV-80348
- EPF (Download / raw): https://github.com/Chernazem/CFG_Development/raw/main/artifacts/exchange/tb-pc-to-main/DEV-80348/%D0%A2%D0%B5%D1%81%D1%82%D0%98%D0%BD%D1%82%D0%B5%D0%B3%D1%80%D0%B0%D1%86%D0%B8%D0%B8%D0%A1%D0%B5%D1%80%D0%B2%D0%B8%D1%81%D0%94%D0%BE%D0%BF%D0%9F%D1%80%D0%BE%D0%B4%D1%83%D0%BA%D1%82%D0%BE%D0%B2.epf

## ends_at
 `yyyy-MM-dd` + clamp в будущее (иначе сервис `422 VALIDATION_ERROR`).

## Контракт select (инструкция сервиса)

1. `2. offerings/select (пересчёт)` — `deal_context`, без `accepted_decision_id` → `outcome=recalculated`, новый `decision_id` (кладётся в `accepted_decision_id`; `decision_id` с list не затирается).
2. `2b. offerings/select (бронь, 2 шага)` — автоматически шаг 1 + шаг 2: исходный `decision_id` из list + `accepted_decision_id` → бронь. Признак успеха: `activations[].state=reserved` (не `reservation_created`). Заполняются `selection_id` и `activation_id`.
3. PharmIQ / cashback: `Подставить registry_data PharmIQ` (нужны `activation_id`, `client_full_name`, `client_phone`) → затем `4. sales/confirm`.

## Confirm 422 fix (parties + registry)

Симптом: `4. sales/confirm` → HTTP 422 `VALIDATION_ERROR`, details про partner/seller;
в форме `registry_data` иногда только ФИО+телефон без `activation_id`/`schema_code`.

Исправление в EPF:
- Confirm собирает полный `parties.customer` + `parties.seller` по канону S-09 (тестовый снимок продавца).
- `registry_data` PharmIQ — массив с `activation_id`, `schema_code`, ФИО, телефоном; перед confirm дозаполняется, если поле дырявое.

## Пересборка после фикса parties/registry

- Дата: 2026-12-16 14:11 (TB-PC)
- Исходники: `e38b5f1aa931449dcb14a192fb6a4d3b45bdfe8d` (есть `СтороныПодтвержденияПродажИзФормы` / `ОбеспечитьRegistryDataPharmIQ`)
- vrunner compileepf OK, размер 30133
- Платформа 8.3.27.1936, ИБ `DEV-80346/local-ci`
- В теле confirm: `parties.customer` + `parties.seller`, `registry_data` массив PharmIQ

