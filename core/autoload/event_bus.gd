extends Node
## Глобальная шина событий для слабосвязанного взаимодействия модулей.
##
## Используйте сигналы этой шины для событий уровня приложения.
## Локальные сигналы узлов Godot не дублируйте: соединяйте их напрямую.
## Для событий конкретного проекта вызывайте [method emit_custom] и подписывайтесь на [signal custom_event].
## Отписка выполняется стандартным [method Object.disconnect].

## Состояние приложения изменилось.
signal app_state_changed(previous_state: int, current_state: int)
## Началась загрузка сцены.
signal scene_load_started(scene_path: String)
## Прогресс асинхронной загрузки сцены в диапазоне 0..1.
signal scene_load_progress(scene_path: String, progress: float)
## Сцена успешно сменена.
signal scene_changed(scene_path: String)
## Загрузка сцены завершилась ошибкой.
signal scene_load_failed(scene_path: String, reason: String)
## Изменилось значение настройки.
signal settings_changed(section: String, key: String, value: Variant)
## Сохранение слота выполнено.
signal save_completed(slot: int)
## Сохранение слота не удалось.
signal save_failed(slot: int, reason: String)
## Загрузка слота выполнена.
signal load_completed(slot: int)
## Загрузка слота не удалась.
signal load_failed(slot: int, reason: String)
## Язык интерфейса изменён.
signal language_changed(locale: String)
## Экран интерфейса открыт.
signal ui_screen_opened(screen_id: StringName)
## Экран интерфейса закрыт.
signal ui_screen_closed(screen_id: StringName)
## Произвольное событие проекта. Имя задаёт отправитель.
signal custom_event(event_name: StringName, payload: Variant)

var _initialized: bool = false


func _ready() -> void:
	_initialized = true
	Log.info("EventBus готов", "EventBus")


## Отправляет произвольное событие без прямых ссылок между модулями.
func emit_custom(event_name: StringName, payload: Variant = null) -> void:
	custom_event.emit(event_name, payload)


## Подписывает обработчик на произвольные события.
func subscribe_custom(handler: Callable) -> void:
	if not custom_event.is_connected(handler):
		custom_event.connect(handler)


## Отписывает обработчик произвольных событий.
func unsubscribe_custom(handler: Callable) -> void:
	if custom_event.is_connected(handler):
		custom_event.disconnect(handler)


## Возвращает признак готовности шины.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние шины для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"custom_subscribers": custom_event.get_connections().size(),
	}
