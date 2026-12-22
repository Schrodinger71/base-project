extends Node
## Центральная точка жизненного цикла приложения.
##
## Менеджер хранит состояние приложения и проверяет готовность систем.
## Игровая логика сюда не помещается.

enum State {
	BOOTING,
	RUNNING,
	PAUSED,
	QUITTING,
}

## Приложение завершило базовую инициализацию.
signal initialized
## Состояние приложения изменилось.
signal state_changed(previous_state: State, current_state: State)

var _state: State = State.BOOTING
var _initialized: bool = false
var _config: AppConfig
var _init_errors: PackedStringArray = PackedStringArray()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	_load_config()
	_verify_managers()
	if _init_errors.is_empty():
		_initialized = true
		_set_state(State.RUNNING)
		initialized.emit()
		Log.info("Приложение инициализировано", "App")
	else:
		Log.error("Инициализация приложения завершилась с ошибками", "App")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			quit()
		NOTIFICATION_APPLICATION_PAUSED:
			if _state == State.RUNNING:
				pause()
		NOTIFICATION_APPLICATION_RESUMED:
			if _state == State.PAUSED:
				resume()


## Возвращает конфигурацию запуска.
func get_config() -> AppConfig:
	return _config


## Возвращает текущее состояние приложения.
func get_state() -> State:
	return _state


## Проверяет, что базовые системы готовы.
func is_ready() -> bool:
	return _initialized and _init_errors.is_empty()


## Возвращает список ошибок инициализации.
func get_init_errors() -> PackedStringArray:
	return _init_errors.duplicate()


## Ставит приложение на паузу.
func pause() -> void:
	if _state != State.RUNNING:
		return
	get_tree().paused = true
	_set_state(State.PAUSED)
	Log.info("Приложение на паузе", "App")


## Снимает паузу.
func resume() -> void:
	if _state != State.PAUSED:
		return
	get_tree().paused = false
	_set_state(State.RUNNING)
	Log.info("Приложение продолжено", "App")


## Переключает паузу.
func toggle_pause() -> void:
	if _state == State.PAUSED:
		resume()
	elif _state == State.RUNNING:
		pause()


## Корректно завершает работу: сохраняет настройки и закрывает приложение.
func quit() -> void:
	if _state == State.QUITTING:
		return
	_set_state(State.QUITTING)
	SettingsManager.save_settings()
	InputManager.save_bindings()
	Log.info("Завершение работы приложения", "App")
	get_tree().quit()


## Возвращает сводное состояние приложения и менеджеров.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"state": State.keys()[_state],
		"errors": Array(_init_errors),
		"managers": get_manager_status(),
	}


## Возвращает диагностику всех базовых менеджеров.
func get_manager_status() -> Dictionary:
	return {
		"log": Log.get_status(),
		"event_bus": EventBus.get_status(),
		"settings": SettingsManager.get_status(),
		"localization": LocalizationManager.get_status(),
		"input": InputManager.get_status(),
		"audio": AudioManager.get_status(),
		"save": SaveManager.get_status(),
		"scene": SceneManager.get_status(),
		"ui": UIManager.get_status(),
	}


func _load_config() -> void:
	if ResourceLoader.exists(ProjectPaths.APP_CONFIG):
		_config = load(ProjectPaths.APP_CONFIG) as AppConfig
	if _config == null:
		Log.warning("Конфигурация приложения не найдена, создана конфигурация по умолчанию", "App")
		_config = AppConfig.new()
	SaveManager.configure(_config.save_slot_count)
	SceneManager.set_transition_enabled(_config.use_scene_transitions)


func _verify_managers() -> void:
	_init_errors.clear()
	_require_ready("Log", Log.is_initialized())
	_require_ready("EventBus", EventBus.is_initialized())
	_require_ready("SettingsManager", SettingsManager.is_initialized())
	_require_ready("LocalizationManager", LocalizationManager.is_initialized())
	_require_ready("InputManager", InputManager.is_initialized())
	_require_ready("AudioManager", AudioManager.is_initialized())
	_require_ready("SaveManager", SaveManager.is_initialized())
	_require_ready("SceneManager", SceneManager.is_initialized())
	_require_ready("UIManager", UIManager.is_initialized())


func _require_ready(manager_name: String, ready: bool) -> void:
	if ready:
		return
	var message: String = "Менеджер не инициализирован: %s" % manager_name
	_init_errors.append(message)
	Log.error(message, "App")


func _set_state(next_state: State) -> void:
	if _state == next_state:
		return
	var previous: State = _state
	_state = next_state
	state_changed.emit(previous, next_state)
	EventBus.app_state_changed.emit(previous, next_state)
