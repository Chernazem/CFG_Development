# DEV-80348 — ТестИнтеграцииСервисДопПродуктов (deal_context)

Не для GitLab product. Канон: этот каталог обмена.

Дата исходников: 2026-12-16, `b5f2bc0` (integration_mode на select) + hygiene LSP (`Возврат` в тихом helper activation_id)
Дата сборки: 2026-12-16 13:05 (TB-PC), `vrunner compileepf` OK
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
4. `integration_mode`: `dual_write` (по умолчанию) или `service_primary`.
5. select. В «Тело запроса»: `deal_context`; при `service_primary` ещё `integration_mode`, `accepted_decision_id`, `create_reservation`. HTTP не 409 DEAL_CONTEXT_REQUIRED.

## Скачать

После push в CFG_Development / main:

- Каталог: https://github.com/Chernazem/CFG_Development/tree/main/artifacts/exchange/tb-pc-to-main/DEV-80348
- EPF (Download / raw): https://github.com/Chernazem/CFG_Development/raw/main/artifacts/exchange/tb-pc-to-main/DEV-80348/%D0%A2%D0%B5%D1%81%D1%82%D0%98%D0%BD%D1%82%D0%B5%D0%B3%D1%80%D0%B0%D1%86%D0%B8%D0%B8%D0%A1%D0%B5%D1%80%D0%B2%D0%B8%D1%81%D0%94%D0%BE%D0%BF%D0%9F%D1%80%D0%BE%D0%B4%D1%83%D0%BA%D1%82%D0%BE%D0%B2.epf

## ends_at
 `yyyy-MM-dd` + clamp в будущее (иначе сервис `422 VALIDATION_ERROR`).

## Режим select (integration_mode)

- `dual_write` (по умолчанию) — как DualWrite: без `accepted_decision_id`, ответ `recalculated` / без брони.
- `service_primary` — в тело: `integration_mode`, `accepted_decision_id`, `create_reservation=true`; заголовок `X-TB-Integration-Mode`. Ожидаем `activations` / `activation_id`.

Если сервис ответит 422 на неизвестное поле — пришлите тело ошибки, подстроим контракт.
