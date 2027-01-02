# Дэн · модели SCP и исходные ассеты

## SCP-049 · передача результата

Идентификатор SCP-049 взят из каталога. До назначения номера в TASKS.md это локальная ссылка на работу Дэна.

| Поле | Состояние |
| --- | --- |
| Владелец | Дэн. Модели, геометрия, риг, UV, текстуры и исходные файлы. Walk для 049 согласован отдельно. |
| Ветки | `models/scp-049` ([PR 1](https://github.com/po1sonm/shoot-a-scp/pull/1)), `integration/scp-049-zone1` ([PR 2](https://github.com/po1sonm/shoot-a-scp/pull/2)) |
| База интеграции после синхронизации | `b0b5988a93e9e2e90a18ce7bed1314e864679678` |
| Последний push модели | `475e0a9e9091040d5185abd7718ded1cc5895872` |
| Последний push интеграции Дэна | `36ac4f3e2c53f7e2b23a84c289441c39364de7ed` |
| Ветка отчёта | `status/dan-scp-049` от `scp-photo-prototype` на `dcab8eedf7c41ddaaa4936a1ecc5d3eb7ba322f8` |
| Сейчас | Меняется только этот отчёт. Резервов на игровой код нет. В исходной рабочей копии есть непроверенное локальное сохранение BLEND и .blend1 вне поставки. |

**Готово.** [Модель и Walk](../../assets/SCP-049/README.md) входят в историю прототипа. Слот 6, первая зона, редкость «Редкий». В локальном Play проверены движение цели, шаг, пауза и поворот в загоне. Повторно вливать ветку модели поверх прототипа не требуется.

**Передача.** [Сборка](../../build.luau) использует ReplicatedStorage.Specimens/SCP-049 либо извлекает шаблон из assets/SCP-049/SCPPhoto-049-local.rbxl. Нужны Model, центральный MeshPart Core как PrimaryPart и 16 костей. [Models.creature](../../src/Models.luau) принимает индекс вида и мутацию, возвращает клон. [Walk049](../../src/Walk049.luau) привязывается к модели и получает пройденное расстояние в студах. Новых сетевых событий нет. Изменения каталога, сборки, движения и интерфейсов согласовывать с координатором до работы. Эффекты и анимации и постановка съёмки принадлежат Максону.

**Зависимости и следующий шаг.** Проверить права на меш и текстуру в целевой игре с другого аккаунта перед релизом. Локальный тест не подтверждает доступность на чужой машине. При следующей поставке сверить [Integration](../../Obsidian/Integration.md) с актуальным build.luau. Изменение общих заметок передать их владельцу.

## 2026-12-30 · SCP-529 и SCP-131 · тест локации 1

Владелец Дэн. Готово к ревью. Идентификаторы взяты из каталога SCP. [Черновик PR №8](https://github.com/po1sonm/shoot-a-scp/pull/8) в `scp-photo-prototype` на базе `28fecbffb10a415747133532f35a2f6956c5b15f`.

- Интеграция `integration/scp-529-131` отправлена до `dca52cf858dbeac758e56aafe0ae821fc7c5d904`. [Исходники и журналы в PR №5](https://github.com/po1sonm/shoot-a-scp/pull/5) в ветке `models/scp-529-131` до `ca19c9bb736c515122174d1ca81e94c6e69fc0ba`.
- Проверены три захвата, перенос и установка в Pen1. По 420 замеров на модель, включая повороты. [Кадр и порядок проверки](https://github.com/po1sonm/shoot-a-scp/blob/dca52cf/Obsidian/Trio-Zone1.md).
- Изменения закончены. На ревью затронуты assets/SCP-529, assets/SCP-131, сборщик, SmallRig, Catalog, Server, Wild, Sight, CaptureRig и тесты. Новых сетевых событий нет. Временный состав включается только командой `lune run build trio` в отдельной сцене Studio.
- Максону проверить подключение Walk к клону в CaptureRig. Перед выпуском согласовать постоянные места с командой и проверить права на меши и текстуры в целевом проекте. Слияние и публикация не выполнялись.

## 2026-12-31 · SCP-682 · № 11

Дэн · [models/scp-682](https://github.com/po1sonm/shoot-a-scp/tree/models/scp-682) от main `ada7508beb0cbac4366cbb01d60b426482f3d46d`. Последний push `121d9c054acfa6223861e922a6b1021be2c7a729`.

- В [assets/SCP-682](https://github.com/po1sonm/shoot-a-scp/tree/models/scp-682/assets/SCP-682) готовы рисунок в пяти ракурсах и шесть нейтральных материалов. Библиотека проверена повторной загрузкой в Blender 5.3.1.
- [Журнал](https://github.com/po1sonm/shoot-a-scp/blob/models/scp-682/Obsidian/SCP%20Project/Models/SCP-682.md). Другие файлы в модельной ветке не менялись. Игровые системы свободны.
- Для продолжения нужен предоставленный пользователем исходник персонажа. Модель, Walk и проверка в Studio остаются открытыми задачами. К переносу в main пока не готово.

## 2026-12-31 · SCP-682 · № 11 · Ревью модели

Дэн · [models/scp-682](https://github.com/po1sonm/shoot-a-scp/tree/models/scp-682) от main `ada7508beb0cbac4366cbb01d60b426482f3d46d`. Последний push модели [28570ff60af1f2eb2b0941181f8360a8a51fcbac](https://github.com/po1sonm/shoot-a-scp/commit/28570ff60af1f2eb2b0941181f8360a8a51fcbac).

- Получен эталон Рафика. Предыдущий лист отклонён. Готовы [новая модель, атлас, риг, единственный Walk и видео](https://github.com/po1sonm/shoot-a-scp/tree/models/scp-682/assets/SCP-682). Временный блокер по исходнику снят.
- В [журнале](https://github.com/po1sonm/shoot-a-scp/blob/models/scp-682/Obsidian/SCP%20Project/Models/SCP-682.md) сохранены результаты импорта и проверки в Animator. При масштабе 1 проход составляет 1,58 студа за 1,6 с. Нужна синхронизация фазы с пройденным расстоянием.
- Затронуты только assets/SCP-682 и соответствующая заметка. Игровые системы свободны. Ждём утверждения Дэном до переноса модельных файлов в main. В игру или облако Roblox модель не публиковалась.

## 2026-12-31 · SCP-682 · № 11 · Передано в main

Дэн · [models/scp-682](https://github.com/po1sonm/shoot-a-scp/tree/models/scp-682) от main ada7508beb0cbac4366cbb01d60b426482f3d46d. Последний push с журналом [e3822a87a740e17158ae94a16ded43b49fd8dd4d](https://github.com/po1sonm/shoot-a-scp/commit/e3822a87a740e17158ae94a16ded43b49fd8dd4d).

Дэн утвердил модель и Walk. В [main, 1efcde7](https://github.com/po1sonm/shoot-a-scp/commit/1efcde77b52746d4baba7e59c6f1b205a221595c) добавлены только 18 файлов assets/SCP-682. Содержимое модели и движения совпадает с проверенной сборкой 28570ff. Работа по передаче завершена, занятых файлов и блокеров нет. Если потребуется подключение в игре, использовать 1,58 студа на цикл 1,6 с при масштабе 1. Каталог, логика и игровая публикация за пределами задачи.

## 2026-12-31 · DAN-682-Z1 · Интеграция проверена в Studio

Дэн · [integration/scp-682-framing](https://github.com/po1sonm/shoot-a-scp/tree/integration/scp-682-framing) от main `d3a9c8fc040efe955066986e5f44774c294fb1d9`. [Код 74d2ea9](https://github.com/po1sonm/shoot-a-scp/commit/74d2ea91ebcf7c2308eb5c7a8558eed170696c07). Последний push задачи [a7172f6aa9a90c7209c11fcaa2c7bade4929338a](https://github.com/po1sonm/shoot-a-scp/commit/a7172f6aa9a90c7209c11fcaa2c7bade4929338a).

- Готово к ревью. Проверены появление, поимка, фотография и загон на ПК и в горизонтальном эмуляторе Studio. [Журнал, кадры и видео](https://github.com/po1sonm/shoot-a-scp/blob/integration/scp-682-framing/Obsidian/SCP%20Project/Models/SCP-682.md).
- Изменены Specimen, preview682, Reptile, интеграция в Catalog, Server, Wild, Sight, Pen, PenService, CaptureRig, Kit и тесты. Активных правок нет. Временный вид только для отдельной Studio-сборки Preview682. Слоты SCP-999 и SCP-2295 сохранены.
- Блокеров для проверки нет. Перед публикацией координатору согласовать постоянный слот, права на ассеты и включение в общую сборку. Не переносить тестовый каталог в основную игру автоматически.

## 2026-12-31 · DAN-682-11 · Каньон, слот 11 · В main

Дэн · рабочая ветка `integration/scp-682-slot11` от main `18de836f4e63782e96a22c4dd0e4dfcfd9e51bdb`. [Игровая сборка 171feb2](https://github.com/po1sonm/shoot-a-scp/commit/171feb2f7101416ad54c56e065f8d15c1fd51c2c) · последний push в main [a2de6ca911b37392cf649eb43260f92e1501d455](https://github.com/po1sonm/shoot-a-scp/commit/a2de6ca911b37392cf649eb43260f92e1501d455) · [проверки и снимки](https://github.com/po1sonm/shoot-a-scp/blob/main/Obsidian/SCP%20Project/Models/SCP-682.md).

По запросу Дэна вид 11 теперь SCP-682, раньше «Флюс». Тестового спавна на лугу нет. Сохранены «Редкий», 17 и 1450/10000. Перенесены Specimen, Reptile, Walk, кадрирование и маршрут загона поверх SilverPrint. Проверены Studio, 24 набора тестов и сборка. Работа с файлами завершена. Для публикации в Roblox требуется проверка прав игры на ассеты. Блокеров для GitHub нет.

## 2027-01-02 · DAN-1762-650 · Концепты на согласовании

Дэн · [models/scp-1762-650](https://github.com/po1sonm/shoot-a-scp/tree/models/scp-1762-650) от main `f5ed2f618ba91fa7a891bf6fd47621d0ab45f633`. Последний push [f872653de1eb1480fb4d3949f151e9f332e51a73](https://github.com/po1sonm/shoot-a-scp/commit/f872653de1eb1480fb4d3949f151e9f332e51a73).

- Подготовлены листы и журналы в Obsidian/SCP Project/Models для SCP-1762 (№35) и SCP-650 (№34). Дэн работает только с assets/SCP-1762, assets/SCP-650 и их заметками. Номера обозначают места в тирлисте.
- Ожидается согласование дизайнов. Следом — геометрия, текстуры, индивидуальные риги, Flight для драконов и Walk для статуи. Проверка в отдельной копии Studio на базе актуальной main. Игровые слоты не назначены, общие системы свободны. Перенос в main только после финальной приёмки.
