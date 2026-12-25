# Срез пачки MR и мониторинг Jenkins без модели

Статус открытых MR и ожидание Jenkins не требуют полного контекста PM-чата. Модель зовут, когда скрипт вернул красную строку или terminal result, который надо разобрать.

## Срез пачки

Из корня workspace:

```powershell
powershell -NoProfile -File "tools\scripts\snapshot-project-mrs.ps1" `
  -Keys "DEV-80567,DEV-80568,DEV-80641" `
  -OutFile ".local-ci\mr-snapshot.md" `
  -JsonFile ".local-ci\mr-snapshot.json"
```

Скрипт читает открытые MR в `1c/TB`, `1c/TB_ext`, `1c/tb_api`, SHA, pipeline, конфликт, последний Jenkins `MR-<iid>` и QG из description сборки, если Jenkins credentials доступны без UI. Если открытого MR нет, показывает последний MR той же ветки и его state (`merged` / `closed`). На ноутбуке без Jenkins CredMan колонка Jenkins может быть `unavailable`: красное тогда считается по pipeline GitLab и конфликту.

| Код | Смысл |
|-----|--------|
| 0 | Красных строк нет |
| 2 | Есть конфликт, FAILURE, UNSTABLE, ABORTED, failed pipeline или QG ERROR |
| 1 | Сеть или credentials |

Таблицу перенести в `docs/analysis/<Project>/status.md`. Полный JSON и логи в `status.md` не копировать. PM не снимает статус пачки руками через GitLab или Jenkins, если скрипт доступен.

## Мониторинг одного MR

После push агент, который пушил, запускает shell-цикл. Модель на тик не будить.

```powershell
powershell -NoProfile -File "tools\scripts\watch-jenkins-mr.ps1" `
  -Iid 7654 -RepoId conf-main -LogDir "DEV-80641\ci"
```

Если Jenkins credentials недоступны без UI, скрипт падает обратно на GitLab pipeline того же MR и помечает `source=gitlab`. QG в этом случае неизвестен: для вердикта Quality Gate нужен Jenkins на TB-PC.

Разовая проверка: тот же вызов с `-Once`. Sentinel:

- `JENKINS_WATCH_TICK` — сборка ещё идёт, ждать следующий тик
- `JENKINS_WATCH_DONE` — terminal result, разобрать один раз
- `JENKINS_WATCH_ERROR` — credentials или транспорт

Интервал по умолчанию 30 минут. Логи писать в `DEV-XXXXXX/ci/`, в чат — номер сборки, SHA и путь.

## Итог агента

Исполнитель пишет `DEV-XXXXXX/runs/latest.md` через `tools/scripts/write-agent-run.ps1`. Пока жив агент, рядом лежит `active-agent.json`. Второй агент на тот же ключ не стартовать, пока lock не снят или предыдущий агент не признан мёртвым (`-ForceNewAgent`).

PM читает `latest.md` и обновляет `status.md`. На вопрос «ну что там?» отвечать по `latest.md` и `active-agent.json`. Follow-up в длинный оркестратор ради фразы «агент закончил» не слать.
