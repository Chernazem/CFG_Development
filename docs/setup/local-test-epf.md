# Локальные тестовые EPF (не product git)

Ручные обработки предприятия для стенда/e2e (пример: `ТестИнтеграцииСервисДопПродуктов`) — **не** часть основной конфигурации и **не** коммитятся в GitLab `1c/TB` / `tb_ext` как каталог `epf/` в корне репо.

Правило: `.cursor/rules/no-local-epf-in-product-repos.mdc`.

## Где хранить

| Нужда | Место |
|-------|--------|
| Handoff TB-PC ↔ основной ПК, архив исходников | `artifacts/exchange/<направление>/DEV-XXXXXX/` (+ `NOTES.md`); Git LFS для `.epf` |
| Постоянный доступ команде в тестовой ИБ | Тестовое расширение (CFE), отдельный MR; не `src/cf` основной конфигурации |
| Unit YaxUnit | Только `src/tests` + XML-фикстуры — это **не** EPF |

Пример уже в обмене: `artifacts/exchange/tb-pc-to-main/DEV-79192/` (`ТестИнтеграцииСервисДопПродуктов.epf`, при необходимости `epf-dump/`).

## Авторство

Skill `1c-external-epf-authoring`: `EPF_ROOT` = путь **вне** product clone (например `artifacts/exchange/.../epf-dump` или `tools/epf` оболочки). Не создавать `repos/conf-main/epf`.

## Уборка ошибочного коммита

1. Перенести актуальные исходники/`.epf` в `artifacts/exchange` (или в test CFE).
2. В ветке той же `DEV-XXXXXX`: удалить `epf/` из product repo целиком. **Не** править `.gitignore` и не оставлять в docs/AGENTS конфигурации указателей «куда класть epf» — канон только в оболочке.
3. MR → `main` / `prerelease` по critical-flow; описание — по `gitlab-mr-description.md`. Diff MR = только удаление ошибочных файлов.
