# SCP Photo • Sector 03 / Biological Research

Сборка ветки models/sector-three от 79db2eb. Готовая карта в корне Bio. В Studio открывать SCPPhoto_Cinematic.rbxl. Модуль SectorThree.rbxm сохранён отдельно для просмотра. Повторно вставлять его в карту не нужно. Перенос конечного ограничителя и подключение скриптов выполняет сборка.

## Воспроизведение

В чистой рабочей копии этой ветки с Lune 0.11 используйте исходный RBXL из 79db2eb. Команда обновляет карту и модуль в рабочей папке. Отдельная локальная копия исходника сохранена в ../BioQA/base.rbxl.

```
lune run bio-local.luau ../BioQA/base.rbxl
lune run tests/sectorThree.luau ../BioQA/base.rbxl
lune run tests/build.luau
```

Исходная SHA-256 равна 4B34110202A28F15AFD26B8C87AFB7739B8F9FFA1E039717F4279CFE326B59D5. Итоговая SHA-256 равна 3EA15C4053F3B7540B4FA5D20B94E30B649617F722D59C30C1BB9717EA1625E0.

## Геометрия и прогресс

Модуль sector-three-build.luau формирует лабораторию из деталей Roblox с лабораторными дверями из lab-doors.luau, общим шрифтом и отдельными точками Gate. Геометрия продолжает проход шириной 96 на глубинах 432–648. Прежняя торцевая облицовка и End перенесены на 216 studs. Копии боковых ограничителей и Foundation образуют три физических детали. Центр пола Y −1, верх коллизии −0,05, облицовка 0. Верх стены 40,96, колонн 41,76. Парные переходные опоры неколлизионные.

В Catalog физические секторы отделены от коллекций. На уровне 10 при 80 000 XP дальность остаётся 432. На 121 000, 162 000, 203 000 и 244 000 открываются пары выходов на 459, 513, 567 и 621 м. Дополнительных уровней, цен или выплат нет. Максимальная дальность выбрана по последнему ряду. Виды, веса, ставки и записи альбома общие с Sector 02. Задание каньона учитывает место съёмки. Плановые события используют фактический сектор. Административный список зон оставлен прежним.

## Проверка

В двух отдельных запусках Play использованы локальный профиль с максимальной дальностью и автоматическое наведение на цель. Проверки сервера и время фокуса штатные. В первом запуске подтверждены кадры на 81 и 243 м, попытка на 621 м истекла. В повторном запуске после ожидания загрузки персонажа подтверждены 459 и 621 м. В чистовую карту пробы и тестовый XP не включены. В Play.txt сохранены строки проверок. BIO_PASS содержит тип рига при последнем замере, минимум и максимум открытия, число промежуточных кадров, число кадров у края маршрута, неполные открытия у края и диапазон X. У восьми дверей пропусков нет. 20 736 попаданий в пол, 3456 в границы, ноль промахов и препятствий. В Studio отмечен отказ доступа 403 к прежнему аудио CaptureAudio 96677688205197.

В Tests.txt сведены результаты отдельных запусков Lune. 36 из 37 прошли. progression.luau:168 сообщает выход за целевое время развития также на неизменённом main. В тестах интерфейса Lune дробные смещения приведены к целым через tests/support/offsets.luau. Игровой интерфейс этим адаптером не пользуется. Проверка Sector Three сравнивает Workspace с исходной картой после применения одного модуля и проверяет пороги доступа, изоляцию событий, отсутствие повторной выплаты, расположение и физику.

## Final integration: doors and spawning

Base: main 79db2eb. This revision adds the final lab doors and shared gate transit lifecycle in all three sectors. Routed models enter Transit behind the door, then Targets during the existing catchable window, then Transit until fully hidden. Independent server deadlines wait 1–3 seconds before the next release. Reptile geometry and capture odds are preserved. The final map SHA-256 above is the exact tested snapshot. For a reproducible build, use the canonical map from base commit 79db2eb as the input to bio-local.luau; local QA maps, raw logs, and transient QA screenshots are intentionally not included. The original source reports and full visual captures remain local.

Final verification: gateRoutes (480 cases), labDoors (eight apertures), sectorThree, build (59 embedded sources), safeZone, photoRamp, admin (179), adminEvents (58), drinks, sectorOne, sectorTwo, transition, stationExit, reptile, evasion, evasionFocus, anomaly, locationFX, print passed. progression.luau:168 fails the active-play pace assertion on both base 79db2eb and this build; no economic changes to the first two sectors were made to mask it.