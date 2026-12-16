# DEV-80348 — ТестИнтеграцииСервисДопПродуктов (deal_context)

Не для GitLab product. Канон: этот каталог обмена.

Дата исходников: 2026-12-16 (main ПК)
Дата сборки: 2026-12-16 (TB-PC), compileepf OK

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
- `ТестИнтеграцииСервисДопПродуктов.epf` — собрано на TB-PC (`vrunner compileepf`, платформа 8.3.27.1936)
- Копия `.epf` также в `epf-dump/`

## Как проверить

1. Открыть EPF, сценарий ТраншКЛ / обычная выдача.
2. Заполнить `subdivision` GUID реального подразделения.
3. list → подставить decision_id / offer_ids → select.
4. В «Тело запроса» должен быть `deal_context`; HTTP не 409 DEAL_CONTEXT_REQUIRED.

## Скачать

После push в CFG_Development / main:

- Каталог: https://github.com/Chernazem/CFG_Development/tree/main/artifacts/exchange/tb-pc-to-main/DEV-80348
- EPF (Download / raw): https://github.com/Chernazem/CFG_Development/raw/main/artifacts/exchange/tb-pc-to-main/DEV-80348/%D0%A2%D0%B5%D1%81%D1%82%D0%98%D0%BD%D1%82%D0%B5%D0%B3%D1%80%D0%B0%D1%86%D0%B8%D0%B8%D0%A1%D0%B5%D1%80%D0%B2%D0%B8%D1%81%D0%94%D0%BE%D0%BF%D0%9F%D1%80%D0%BE%D0%B4%D1%83%D0%BA%D1%82%D0%BE%D0%B2.epf
- Blob: https://github.com/Chernazem/CFG_Development/blob/main/artifacts/exchange/tb-pc-to-main/DEV-80348/%D0%A2%D0%B5%D1%81%D1%82%D0%98%D0%BD%D1%82%D0%B5%D0%B3%D1%80%D0%B0%D1%86%D0%B8%D0%B8%D0%A1%D0%B5%D1%80%D0%B2%D0%B8%D1%81%D0%94%D0%BE%D0%BF%D0%9F%D1%80%D0%BE%D0%B4%D1%83%D0%BA%D1%82%D0%BE%D0%B2.epf
