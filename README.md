# BaseProject

Универсальная базовая архитектура проекта на Godot Engine 4.x.

Проект не является игрой и не содержит конкретной игровой механики. Это фундамент, который можно расширять под разные жанры без переписывания ядра.

## Назначение

- Дать чистую стартовую структуру для новых проектов.
- Разделить ответственность между независимыми системами.
- Обеспечить слабую связанность через сигналы и EventBus.
- Сохранить нативные подходы Godot: сцены, ресурсы, Autoload, InputMap, TranslationServer, Audio Bus.

## Требования

- Godot Engine 4.8 или совместимая ветка 4.x.
- GDScript 2.0.

Сторонние плагины не используются.

## Запуск

1. Откройте каталог проекта в Godot Engine.
2. Запустите проект. Главная сцена: `res://scenes/bootstrap/bootstrap.tscn`.
3. Bootstrap проверяет менеджеры и загружает демонстрационную сцену `res://scenes/development/demo_main.tscn`.

Проверки систем без редактора:

```bash
godot --headless --path . --scene res://tests/test_runner.tscn
```

Успешный прогон завершается строкой `TEST_SUMMARY passed=N failed=0`.

На GitHub те же проверки запускает workflow `.github/workflows/tests.yml` при push и pull request в `main`.

## Архитектура

Порядок инициализации Autoload:

1. `Log` — единое логирование.
2. `EventBus` — события между независимыми модулями.
3. `SettingsManager` — настройки и применение параметров окна.
4. `LocalizationManager` — язык через TranslationServer.
5. `InputManager` — действия InputMap и переназначение.
6. `AudioManager` — музыка, эффекты, громкость шин.
7. `SaveManager` — слоты сохранений в JSON.
8. `SceneManager` — смена сцен, переходы, экран загрузки.
9. `UIManager` — экраны и модальные окна.
10. `App` — жизненный цикл приложения и проверка готовности систем.

`App` не хранит игровую логику. Он проверяет менеджеры, управляет паузой и корректным выходом.

Взаимодействие систем:

- локальные события остаются сигналами конкретных узлов;
- события уровня приложения идут через `EventBus`;
- настройки публикуют `EventBus.settings_changed`, а Audio, Localization и другие менеджеры применяют изменения сами.

## Структура каталогов

```text
res://
├── core/
│   ├── autoload/          # Log, EventBus, App
│   ├── interfaces/        # контракт Saveable
│   ├── resources/         # AppConfig
│   └── utilities/         # JSON, генерация тестового тона
├── systems/
│   ├── audio/
│   ├── input/
│   ├── localization/
│   ├── save/
│   ├── settings/
│   └── scene_management/
├── gameplay/
│   ├── entities/          # пример сущности из компонентов
│   ├── components/        # Component и HealthComponent
│   └── resources/         # EntityConfig
├── ui/
│   ├── components/        # UIScreen
│   └── screens/           # UIManager и демо-модал
├── scenes/
│   ├── bootstrap/
│   └── development/       # минимальные демо-сцены
├── scripts/shared/        # общие пути проекта
├── tests/                 # проверки систем
└── docs/API.md            # публичные API менеджеров
```

Каталоги `assets/` (`audio`, `fonts`, `materials`, `models`, `shaders`, `textures`, `ui`) добавляйте по мере появления реальных ресурсов. Пустые папки в репозиторий не входят.

## Системы

| Система | Autoload | Назначение |
| --- | --- | --- |
| Логирование | `Log` | info / warning / error и диагностика |
| События | `EventBus` | слабосвязанный обмен сообщениями |
| Приложение | `App` | состояние, пауза, выход, проверка готовности |
| Сцены | `SceneManager` | загрузка, перезагрузка, переходы, ошибки |
| Сохранения | `SaveManager` | слоты, версии, повреждённые файлы |
| Настройки | `SettingsManager` | ConfigFile, окно, графика, пользовательские ключи |
| Звук | `AudioManager` | музыка, SFX, громкость шин |
| Ввод | `InputManager` | InputMap, клавиатура, мышь, геймпад |
| Локализация | `LocalizationManager` | смена языка во время работы |
| Интерфейс | `UIManager` | открытие экранов и модальные окна |

Подробные сигнатуры собраны в [docs/API.md](docs/API.md).

## Как добавить новый модуль

1. Создайте каталог в `systems/<имя>/`.
2. Реализуйте менеджер как обычный скрипт узла.
3. Если нужен глобальный доступ, добавьте один Autoload. Не делайте Autoload для каждого класса.
4. Подпишитесь на сигналы `EventBus` или на сигналы соседней системы.
5. Не обращайтесь к конкретной игровой сцене из ядра.
6. Добавьте проверку в `tests/test_runner.gd`, если модуль входит в базовый контур.

## Как создать игровой компонент

1. Унаследуйте класс от `Component`.
2. Не привязывайте компонент к конкретному типу сущности: работайте через родителя `get_owner_entity()`.
3. Сообщайте об изменениях собственными сигналами.
4. При необходимости сохранять состояние реализуйте `to_save_data()` и `from_save_data()` и добавьте узел в группу `saveable`.
5. Подключите компонент дочерним узлом сущности.

Пример уже есть: `HealthComponent` на `DemoEntity`.

## EventBus

Для событий приложения используйте готовые сигналы шины:

```gdscript
EventBus.scene_changed.connect(_on_scene_changed)
EventBus.settings_changed.connect(_on_settings_changed)
```

Для событий конкретного проекта:

```gdscript
EventBus.subscribe_custom(_on_custom_event)
EventBus.emit_custom(&"inventory_opened", {"owner": "player"})
EventBus.unsubscribe_custom(_on_custom_event)
```

Не дублируйте в EventBus сигналы кнопки, здоровья или других локальных узлов.

## Настройки

Чтение и запись:

```gdscript
SettingsManager.set_value(
	SettingsManager.SECTION_AUDIO,
	SettingsManager.KEY_MASTER_VOLUME,
	0.8
)
var volume := float(SettingsManager.get_value(
	SettingsManager.SECTION_AUDIO,
	SettingsManager.KEY_MASTER_VOLUME
))
```

Пользовательский параметр:

```gdscript
SettingsManager.set_custom_value("show_fps", true)
```

Файл хранится в `user://settings.cfg`. Чтобы добавить новую встроенную настройку, расширьте значения по умолчанию в `SettingsManager` и примените её в нужной системе через `EventBus.settings_changed`.

## Сохранения

```gdscript
SaveManager.save_slot(0, {"progress": 1})
var data := SaveManager.load_slot(0)
```

Сбор состояния сцены:

```gdscript
var payload := SaveManager.collect_scene_data()
SaveManager.save_slot(0, payload)
SaveManager.apply_scene_data(SaveManager.load_slot(0))
```

Формат файла:

```json
{
  "version": 1,
  "slot": 0,
  "timestamp_unix": 0,
  "data": {}
}
```

При появлении новой версии увеличьте `SaveManager.SAVE_VERSION` и добавьте шаг в `_migrate()`.

## Расширение проекта

- Новую стартовую сцену укажите в `res://core/resources/default_app_config.tres`.
- Свой переход между сценами передайте в `SceneManager.set_transition()`. Узел должен реализовать `play_out()`, `play_in()` и `reset()`.
- Новый язык добавьте столбцом в `res://systems/localization/translations.csv`.
- Новые действия ввода регистрируйте в InputMap; `InputManager` умеет их переназначать и сохранять.
- Игровые данные храните в пользовательских `Resource`, не в Autoload.
- Не складывайте несвязанную логику в `App`.

Демонстрационные сцены нужны только для проверки каркаса. Их можно заменить стартовой сценой вашей игры.
