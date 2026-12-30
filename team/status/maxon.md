# Максон · эффекты и звук событий

## Аномалии локаций · совместно с GR-ANOM-01

Компонент Максона — локальные анимации, свет и звук. Гриша владеет механиками и интерфейсами. Исходные ассеты и риги Дэна не меняются. Задачи четвёртого разработчика пока не назначены.

- Рабочая ветка `vfx/location-anomalies`. [Туман](https://github.com/po1sonm/shoot-a-scp/commit/b3dd385baadeeb23eabab1527fcb6e801cffcf2e), [магнитная буря](https://github.com/po1sonm/shoot-a-scp/commit/85479b64da0b7b990d84ce6151c4c959b3d6ff75) и [всплеск](https://github.com/po1sonm/shoot-a-scp/commit/e685efa58443c9a8c8b44b0534f15ea7c07c54ce) интегрированы в карту `SCPPhoto_Cinematic.rbxl` на ветке `integration/maxon-anomalies`. Целевая ветка — main.
- Сверены README и основа main `326277a`, [отчёт Гриши](https://github.com/po1sonm/shoot-a-scp/blob/status/grisha-coordination/team/status/grisha.md) и [отчёт Дэна](https://github.com/po1sonm/shoot-a-scp/blob/status/dan-scp-049/team/status/dan.md). В этой базе подключены 049 и 096. Для 529 и 131 хранятся исходники, отдельная интеграция на ревью.
- [Описание и границы](../../Obsidian/LocationFX.md). В сборке добавлен один LocalScript LocationFX и три общих модуля. Используется существующий AnomalyFeed. Подключать дополнительные обработчики или выдавать права администратора не требуется.
- Проверены компиляция Luau, Rojo/Lune, тесты build, anomaly (132 проверки), locationFX, quality и exposure. При сборке сохранён каждый из 38 исходных текстов скриптов без изменения байтов. Повторная сериализация Workspace, Specimens и ServerScriptService совпадает с базой. Lune сообщает о неизвестном поле Terrain в исходном месте 049, проверка самого префаба проходит.
- В игре нужно оценить читаемость по краям кадра, уровень звука и доступность локальных текстур. Применяется программный микс встроенных звуков Roblox. Экспорт отдельной дорожки Sound не удался. Studio, Player, замеры FPS и мультиклиенты не запускались.

## Кинематограф · [монтаж](../../Obsidian/Cinematic.md) · feature/maxon-exposure-pass

- **Normal**. После main 0284d30 обновил траекторию, броски, луч, контакт и переход к отпечатку. Сохранил качество, серверные шансы и срок переноса. Проверки Luau, exposure, cinematic и print офлайн.

- **Super Rare**. Двойной контур, взвод, выброс, поворот титра, короткий толчок и spring. Офлайн прошли проверки всех ступеней и пропуска.
