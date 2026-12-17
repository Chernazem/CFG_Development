# jira-create-issue — справочник

Namespace: `plugin-ai-rules-jira`.
URL: `https://jira.centrofinans.ru/browse/<KEY>`.

Навык только для проекта **`DEV`**.

## Мэппинг полей

| Имя | ID |
|-----|-----|
| Подразделение | `customfield_10501` |
| Команда / Team | `customfield_10902` |
| Результат задачи | `customfield_11616` |
| Изменения метаданных | `customfield_13600` |

Команда для навыка не обязательна; значение — строка id (пример: `"63"`).
Не путать с полями «Команда» `14703` / `13614`.

## Пример jira_create_issue

```json
{
  "project_key": "DEV",
  "summary": "Краткий заголовок",
  "issue_type": "Ошибка",
  "description": "h2. Проблема\n...\n\nh2. Как проверить\n# ...",
  "assignee": "y.goncharuk",
  "additional_fields": {
    "customfield_10501": { "value": "ИТ" },
    "customfield_11616": "Текст «Что сделано»",
    "customfield_13600": "Документ.ЗаявкаНаАСП.Форма.РабочееМесто"
  }
}
```

Если поле недоступно на create-экране — создать без него, затем `jira_update_issue`.

## Связанные вызовы

| Цель | Инструмент |
|------|------------|
| Профиль / «на меня» | `jira_get_user_profile` |
| Найти поле | `jira_search_fields` |
| Связать задачи | `jira_create_issue_links` (`Relates`, `Blocks`, …) |
| Вложение | `jira_upload_attachment` |
| Дописать поля | `jira_update_issue` |
| Комментарий | `jira_add_comment` |

`Blocks`: **issue_key блокирует linked**. Вложения: `file_url` или `content_base64`, ~10 МБ.

## Типичные ошибки

| Симптом | Что сделать |
|---------|-------------|
| Подразделение required | `customfield_10501` = `{"value": "ИТ"}` |
| Team / operation must be string | Значение — строка id (пример: `"63"`); иначе update после create |
| Issue type invalid | Уточнить точное имя типа в DEV |
| User does not exist | `jira_get_user_profile` |
| 401 | OAuth MCP Jira |

## Анти-сценарии

- Создание вне `DEV` — навык не применять.
- Постановки FNC/ARC — `requirements-writer`.
- Удаление задачи — только по явной отдельной просьбе.
