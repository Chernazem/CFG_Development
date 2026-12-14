# DEV-80268 — ТестИнтеграцииСервисДопПродуктов (волна 3)

Не для GitLab product `conf-main` / `extensions`. Канон: этот каталог обмена.

Дата: 2026-12-14 (TB-PC)

## Файлы

- `ТестИнтеграцииСервисДопПродуктов.epf` — собранная обработка
- `epf-dump/` — исходники выгрузки (XML/BSL) для пересборки
- База: копия `artifacts/exchange/tb-pc-to-main/DEV-79192/` плюс сценарии волны 3

## Для какой ИБ / стенда

- Тестовая ИБ ТБ, где есть `ИнтеграцияСервисДополнительныхПродуктов` и
  `ИнтеграцияСервисДополнительныхПродуктовСлужебный` (токен/HTTP).
- Настройка `ОсновнаяНастройкаСервисаДополнительныхПродуктов` указывает на стенд AddProd
  (`http://n8n1-main.centrozaim.local:8000`, учётка `.env.addproduct`, не копировать сюда).
- DualWrite в ИБ **не обязателен**: confirm/payment/list/blacklist идут прямым HTTP, как select.
- Методы волны 3 в conf-main (`ПодтвердитьПродажи` и т.п.) **не требуются**.

## Как пользоваться

1. Файл → Открыть → `ТестИнтеграцииСервисДопПродуктов.epf`.
2. Сценарий (ТраншКЛ / ОбычнаяВыдача / …) → «Подобрать данные из ИБ» или «Сгенерировать GUID».
3. Волна 1–2: `1. offerings/list` → подставить decision_id / offer_id → `2. offerings/select`.
   `3. offerings/release` — отказ до confirm (после confirm сервис даст 409).
4. Волна 3:
   - `4. sales/confirm` — `external_ref` + `parties.customer.client_ref` + `loan_context`.
     `signed_at` не шлём. Для guarantee `registry_data` пустой; для sberhealth/cashback вставьте JSON.
   - «Подставить activation_id из ответа» или «из журнала» → `5. sales/payment`
     (`activation_id`, `payment_ref`, `amount`; `paid_at` не шлём).
   - `6. sales/list + сверка` — состояние продаж и срез РС `СостоянияДополнительныхПродуктов` по клиенту.
5. Черный список по текущему `client_ref`: upsert / remove / list.

Ошибки пишутся в «Предупреждение / ошибка» и лог, без модальных окон.

Подробный how-to: `epf-dump/how-to.md`.

## Скачать

После push в CFG_Development / main:

- Каталог: https://github.com/Chernazem/CFG_Development/tree/main/artifacts/exchange/tb-pc-to-main/DEV-80268
- EPF (Download / raw): https://github.com/Chernazem/CFG_Development/raw/main/artifacts/exchange/tb-pc-to-main/DEV-80268/%D0%A2%D0%B5%D1%81%D1%82%D0%98%D0%BD%D1%82%D0%B5%D0%B3%D1%80%D0%B0%D1%86%D0%B8%D0%B8%D0%A1%D0%B5%D1%80%D0%B2%D0%B8%D1%81%D0%94%D0%BE%D0%BF%D0%9F%D1%80%D0%BE%D0%B4%D1%83%D0%BA%D1%82%D0%BE%D0%B2.epf
- Blob: https://github.com/Chernazem/CFG_Development/blob/main/artifacts/exchange/tb-pc-to-main/DEV-80268/%D0%A2%D0%B5%D1%81%D1%82%D0%98%D0%BD%D1%82%D0%B5%D0%B3%D1%80%D0%B0%D1%86%D0%B8%D0%B8%D0%A1%D0%B5%D1%80%D0%B2%D0%B8%D1%81%D0%94%D0%BE%D0%BF%D0%9F%D1%80%D0%BE%D0%B4%D1%83%D0%BA%D1%82%D0%BE%D0%B2.epf
