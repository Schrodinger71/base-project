# Публичные API менеджеров

Документ описывает внешний контракт базовых систем. Внутренние методы с префиксом `_` сюда не входят.

## Log

Единая точка логирования.

| Метод | Описание |
| --- | --- |
| `debug(message, context = "")` | Отладочное сообщение. |
| `info(message, context = "")` | Информационное сообщение. |
| `warning(message, context = "")` | Предупреждение через `push_warning`. |
| `error(message, context = "")` | Ошибка через `push_error`. |
| `is_initialized()` | Логгер готов. |
| `get_status()` | Счётчики сообщений и текущий уровень. |

## EventBus

Сигналы: `app_state_changed`, `scene_load_started`, `scene_load_progress`, `scene_changed`, `scene_load_failed`, `settings_changed`, `save_completed`, `save_failed`, `load_completed`, `load_failed`, `language_changed`, `ui_screen_opened`, `ui_screen_closed`, `custom_event`.

| Метод | Описание |
| --- | --- |
| `emit_custom(event_name, payload = null)` | Отправить событие проекта. |
| `subscribe_custom(handler)` | Подписаться на `custom_event`. |
| `unsubscribe_custom(handler)` | Отписаться от `custom_event`. |
| `is_initialized()` | Шина готова. |
| `get_status()` | Число подписчиков произвольных событий. |

Для обычных сигналов используйте стандартные `connect` и `disconnect`.

## App

Состояния: `BOOTING`, `RUNNING`, `PAUSED`, `QUITTING`.

Сигналы: `initialized`, `state_changed`.

| Метод | Описание |
| --- | --- |
| `get_config()` | Текущий `AppConfig`. |
| `get_state()` | Состояние приложения. |
| `is_ready()` | Все базовые менеджеры готовы. |
| `get_init_errors()` | Ошибки инициализации. |
| `pause()` | Поставить дерево сцены на паузу. |
| `resume()` | Снять паузу. |
| `toggle_pause()` | Переключить паузу. |
| `quit()` | Сохранить настройки и завершить работу. |
| `get_status()` | Состояние приложения и менеджеров. |
| `get_manager_status()` | Диагностика менеджеров. |

## SceneManager

| Метод | Описание |
| --- | --- |
| `change_scene(scene_path)` | Сменить сцену. Нужен `await`. |
| `change_scene_async(scene_path)` | Асинхронная загрузка с прогрессом. Нужен `await`. |
| `reload_current_scene()` | Перезагрузить текущую сцену. Нужен `await`. |
| `get_current_scene_path()` | Путь текущей сцены. |
| `get_current_scene()` | Узел текущей сцены. |
| `is_loading()` | Идёт ли загрузка. |
| `set_transition_enabled(enabled)` | Включить или выключить переход. |
| `set_transition(transition)` | Назначить узел перехода с методами `play_out`, `play_in`, `reset`. |
| `is_initialized()` | Менеджер готов. |
| `get_status()` | Текущая сцена и флаги загрузки. |

Ошибки загрузки пишутся в лог и публикуются через `EventBus.scene_load_failed`.

## SaveManager

| Метод | Описание |
| --- | --- |
| `configure(slot_count)` | Задать число слотов. |
| `get_slot_count()` | Число слотов. |
| `has_slot(slot)` | Есть ли файл слота. |
| `list_occupied_slots()` | Занятые слоты. |
| `save_slot(slot, data)` | Сохранить словарь. |
| `load_slot(slot)` | Загрузить словарь. При ошибке возвращает `{}`. |
| `delete_slot(slot)` | Удалить слот. |
| `collect_scene_data(root = null)` | Собрать данные узлов группы `saveable`. |
| `apply_scene_data(data, root = null)` | Применить собранные данные. |
| `is_initialized()` | Менеджер готов. |
| `get_status()` | Версия формата и занятые слоты. |

Контракт объекта сохранения: методы `to_save_data()` и `from_save_data(data)`. Базовый класс — `Saveable`.

## SettingsManager

Секции: `audio`, `display`, `graphics`, `input`, `localization`, `custom`.

| Метод | Описание |
| --- | --- |
| `load_settings()` | Загрузить `user://settings.cfg`. |
| `save_settings()` | Сохранить настройки. |
| `get_value(section, key, default = null)` | Прочитать значение. |
| `set_value(section, key, value, persist = true)` | Записать значение и опубликовать `settings_changed`. |
| `set_custom_value(key, value, persist = true)` | Записать пользовательский параметр. |
| `get_custom_value(key, default = null)` | Прочитать пользовательский параметр. |
| `reset_to_defaults()` | Вернуть значения по умолчанию. |
| `apply_display_settings()` | Применить окно, VSync и MSAA. |
| `is_initialized()` | Менеджер готов. |
| `get_status()` | Краткая диагностика. |

Встроенные ключи: громкость Master/Music/SFX, fullscreen, width, height, vsync, msaa_2d, msaa_3d, locale.

## AudioManager

Шины: `Master`, `Music`, `SFX`.

| Метод | Описание |
| --- | --- |
| `play_music(stream, fade_sec = 0.25)` | Запустить музыку. Нужен `await`, если есть затухание. |
| `stop_music(fade_sec = 0.25)` | Остановить музыку. Нужен `await`, если есть затухание. |
| `play_sfx(stream)` | Воспроизвести эффект. |
| `set_bus_volume(bus_name, linear_volume)` | Громкость шины в диапазоне 0..1. |
| `get_bus_volume(bus_name)` | Текущая линейная громкость. |
| `is_music_playing()` | Играет ли музыка. |
| `is_initialized()` | Менеджер готов. |
| `get_status()` | Громкости и состояние музыки. |

Система принимает готовый `AudioStream` и не зависит от конкретных файлов.

## InputManager

Действия по умолчанию: `pause`, `confirm`, `cancel`. Клавиатура, мышь и геймпад обрабатываются через стандартный `InputMap`.

| Метод | Описание |
| --- | --- |
| `is_action_pressed(action)` | Действие удерживается. |
| `is_action_just_pressed(action)` | Действие только что нажато. |
| `get_vector(...)` | Вектор по четырём действиям. |
| `get_action_events(action)` | Текущие события действия. |
| `rebind_action(action, event, replace_same_device = true)` | Переназначить действие. |
| `reset_bindings()` | Вернуть стандартные привязки. |
| `save_bindings()` | Сохранить `user://input_bindings.cfg`. |
| `load_bindings()` | Загрузить пользовательские привязки. |
| `is_initialized()` | Менеджер готов. |
| `get_status()` | Краткая диагностика. |

## LocalizationManager

| Метод | Описание |
| --- | --- |
| `get_locale()` | Текущая локаль TranslationServer. |
| `get_available_locales()` | Доступные локали. |
| `set_locale(locale, persist = true)` | Сменить язык во время работы. |
| `translate(message, context = &"")` | Перевести ключ. |
| `is_initialized()` | Менеджер готов. |
| `get_status()` | Текущий язык и список локалей. |

Новые языки добавляются в `res://systems/localization/translations.csv`.

## UIManager

| Метод | Описание |
| --- | --- |
| `register_screen(screen)` | Зарегистрировать `UIScreen`. Повторная регистрация освобождает предыдущий экземпляр. |
| `unregister_screen(screen_id)` | Снять экран с регистрации и освободить его узел. |
| `open_screen(screen_id, exclusive = true)` | Открыть экран. |
| `close_screen(screen_id)` | Закрыть экран. |
| `switch_screen(from_id, to_id)` | Переключить экраны. |
| `push_modal(screen_id)` | Открыть модальный экран. |
| `pop_modal()` | Закрыть верхнее модальное окно. |
| `close_all()` | Закрыть все экраны. |
| `get_open_screens()` | Открытые идентификаторы. |
| `is_initialized()` | Менеджер готов. |
| `get_status()` | Зарегистрированные и открытые экраны. |

## UIScreen

Сигналы: `opened`, `closed`.

| Метод | Описание |
| --- | --- |
| `open()` | Показать экран. |
| `close()` | Скрыть экран. |
| `is_open()` | Экран открыт. |
| `on_opened()` | Хук наследника после открытия. |
| `on_closed()` | Хук наследника после закрытия. |

## Component и HealthComponent

`Component.get_owner_entity()` возвращает родителя. Компонент не требует конкретного класса сущности.

`HealthComponent`:

| Метод / сигнал | Описание |
| --- | --- |
| `apply_damage(amount)` | Нанести урон. |
| `heal(amount)` | Восстановить здоровье. |
| `is_dead()` | Здоровье равно нулю. |
| `to_save_data()` / `from_save_data()` | Сериализация. |
| `health_changed` | Здоровье изменилось. |
| `died` | Здоровье достигло нуля. |

## AppConfig

Ресурс запуска: `start_scene_path`, `save_slot_count`, `default_locale`, `use_scene_transitions`.
`default_locale` используется, если в настройках ещё нет сохранённого языка.
Загрузка: `AppConfig.load_project_config()`.

Файл по умолчанию: `res://core/resources/default_app_config.tres`.
