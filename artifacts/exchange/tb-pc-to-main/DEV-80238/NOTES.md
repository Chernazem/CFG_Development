# DEV-80238 — CFE на прод: DualWrite GUID + ЖР list/select

- **Дата:** 2026-12-14
- **Файл:** `DEV_80238.cfe` (Patch, имя расширения `DEV_80238`)
- **Задача:** [DEV-80238](https://jira.centrofinans.ru/browse/DEV-80238)
- **Источник:** conf-main [MR !7398](https://gitlab.centrofinans.ru/1c/TB/-/merge_requests/7398) (+ follow-up ЖР)
- **MR tb_ext:** https://gitlab.centrofinans.ru/1c/tb_ext/-/merge_requests/10628
- **Для какой ИБ:** прод (или прод-подобная) **до** релиза основной конфигурации с !7398

## Что внутри

1. Канон GUID заявки/клиента/scope (`XMLСтрока`) для DualWrite list→select.
2. Запись ошибок/пропусков list / select / release / observations (`not_called`) в **Журнал регистрации** (Предупреждение, fail-open).
3. Текст ЖР: метод; исход; деталь; `application_guid` / `client_guid` / `channel` если есть без тяжёлых запросов.

## Как подключить

1. Конфигуратор → Расширения → Добавить из файла `DEV_80238.cfe`.
2. Назначение: исправление (Patch). Безопасный режим выключить при необходимости HTTP DualWrite.
3. DualWrite на ИБ уже включён.
4. **Не** подключать, если !7398 уже влит в конфигурацию этой ИБ.

## Как проверить ЖР на проде

1. Операция ЛК/МП с доппродуктами (где OData показывал `not_called`).
2. ЖР → событие `ИнтеграцияСервисДополнительныхПродуктовСлужебный` / `ВыбратьОферты`, уровень Предупреждение.
3. Есть select+`not_called` → select звался и скипнулся; нет select в ЖР → вызов не дошёл.

## Когда снимать

После merge !7398 в conf-main main и обновления ИБ. Авто на **1.2.2129.0** или вручную.

Сборка: TB-PC, `vrunner compileexttocfe`, tip tb_ext (после Sonar smells ЖР).
Пересборка: rename ЗаписатьПредупреждениеБезДубляОтвета (Sonar LatinAndCyrillic). tip 88493f1df71e
