# DEV-80348 — ТестИнтеграцииСервисДопПродуктов (deal_context)

Не для GitLab product. Канон: этот каталог обмена.

Дата: 2026-12-16

## Зачем

Стенд сервиса начал отвечать на `offerings/select` кодом `DEAL_CONTEXT_REQUIRED`
для `loan_agreement` / `credit_line_tranche`. В EPF тело select не содержало `deal_context`.

## Что изменено

- Select собирает `deal_context` из полей формы (client_ref, subdivision, requested_amount,
  term_days, operation_kind, loan_kind).
- На форме поле `subdivision` (GUID подразделения сделки).
- Для `standalone` `deal_context` не шлётся.
- Если контекст нужен, но поля неполные — select не вызывается, текст ошибки в форме.
- В list при заполненном subdivision передаётся `Подразделение` (когда conf-main это подхватит).

## Файлы

- `epf-dump/` — исходники
- `ТестИнтеграцииСервисДопПродуктов.epf` — после сборки на TB-PC

## Как проверить

1. Открыть EPF, сценарий ТраншКЛ / обычная выдача.
2. Заполнить `subdivision` GUID реального подразделения.
3. list → подставить decision_id / offer_ids → select.
4. В «Тело запроса» должен быть `deal_context`; HTTP не 409 DEAL_CONTEXT_REQUIRED.