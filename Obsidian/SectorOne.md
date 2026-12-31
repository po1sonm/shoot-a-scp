# Луга · сектор 01

[[Field]] · [[SafeZoneV2]] · [[QA]]

Локальная ветка `models/sector-one` от `ea31737` с SCP-294. Проверенный origin/main на момент начала работы — `35b446d`. Открывать SCPPhoto_Cinematic.rbxl в корне Sector. Снимок Studio хранится в assets/SectorOne/Studio.jpg.

## Сцена

- В Patrol/Landscape первая полоса занимает X от −48 до 48 и Z от 0 до −216. Исходный Foundation остался на месте. Поверхность графитовых плит Y 0, верх физического основания Y −0,050003. Исходные 576 Tile и Zone1 прозрачны. Размер Tile нужен CaptureRig для расчёта плоскости контакта. Все части SectorOne/Surface исключены из физики и запросов.
- Убраны 36 Cliff, 108 Turf, 36 Terrace, 26 Canopy и 24 комплекта Stem/Cap/Dot. Вместо них стоят модули SafeZoneMonolithicPerimeter с доборами вниз на 5,96. Верх балки Y 40,96, колонн Y 41,76. Оси пяти опор каждой стороны идут от глубины 3,55 с шагом 52,225. Цоколь начинается при |X| = 48. Переход на Z −216 открыт. Существующий PhotoRail сохранён. У этой версии игры на старте Launch и шесть Step.
- У восьми Portal сохранены Gate при X ±46,65 на глубинах 27, 81, 135, 189. Номера 001–004 слева и 005–008 справа при взгляде от старта. SectorDoors визуально сдвигает створки по фактическому положению цели. В исходнике портал статичен, сервер выбирает начальный возраст до 45% пути, поэтому часть целей сразу видна внутри поля. Начало маршрута не переносили в плоскость двери. SafeZoneCamera включает новые коллайдеры в штатную проверку обычной камеры.
- В assets/SectorOne лежат build.py, SectorOne.blend, GLB, атлас Markings.png, центры, Modules.rbxm и baseline.json. Генератор Blender использует исходники SafeZoneFloor, SafeZoneWalls, маски SCPFontPreview и CameraTerminal. build.luau вызывает sector-build.luau после safe-zone-build. Клиент указан в default.project.json. Импорт Studio присвоил мешам и атласу rbxassetid. В журнале есть запрос текстуры 102735886191277 к assetdelivery. Возможна загрузка ассетов в Roblox, доступ с другого аккаунта не проверялся. Игра не публиковалась.

## Что проверено

- В корне ветки команда `lune run tests/sectorOne.luau ../CupBuffAnimated/SCPPhoto_Cinematic.rbxl` проверяет три основания, маршруты, SHA-256 Server, Wild, Evasion, Sight и Catalog, 42 балки, 10 опор и сравнивает бинарную сериализацию остальных объектов Landscape с базой. Совпало, включая вторую зону и стартовую площадку. Отдельно проверена сборка World → safe-zone-build → sector-build.
- Studio Play на отдельной копии с диагностикой. Все 5184 луча вниз попали в исходное основание. 2140 боковых лучей на пяти высотах попали в стены, продольные лучи через сектор не встретили новых коллайдеров. Проверка перехода геометрическая, пеший проход через штатный барьер не выполнялся. За 260 выборок зарегистрировано 8 направлений и открытие 8 дверей, X от −46 до 46, отрицательных Y у корневых частей не наблюдалось. Автонаведение в тестовой копии дало подтверждённый сервером снимок с Launch. Диагностика не включена в рабочую карту.
- Прошли build (58 исходников), safeZone, safeZoneCamera, chambers, drinks, evasion, captureRig, daily, anomaly, profiles, pen, quality, adminEvents, cameraShop и sectorOne. На обеих версиях не проходят locationFX (строка 74, выход числа за диапазон i32) и evasionFocus (строка 12, не найден маркер для извлечения фрагмента кода). Эти тесты и соответствующую игровую логику не меняли.

## Camera kiosk graphite palette
Visual-only palette: tint existing texture, cold-white fixture lighting, unchanged monitor screen, shopping UI, colliders and layout. Original Sector worktree retained.

Neutral props refinement: cooler kiosk tint; wheel housing/base/rotor tinted, wheel neon and IdleGlow unchanged. Source palette modules and serialized models updated; no gameplay or UI changes.
