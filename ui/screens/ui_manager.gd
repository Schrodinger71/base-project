extends CanvasLayer
## Управление экранами, переключением и модальными окнами.
##
## Экраны регистрируются по идентификатору и не зависят от конкретной сцены меню.

var _initialized: bool = false
var _screens: Dictionary = {}
var _open_order: Array[StringName] = []
var _modal_stack: Array[StringName] = []


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.scene_load_started.connect(_on_scene_load_started)
	_initialized = true
	Log.info("UIManager готов", "UIManager")


## Регистрирует экран. Повторная регистрация заменяет предыдущий экземпляр.
func register_screen(screen: UIScreen) -> void:
	if screen == null:
		Log.warning("Попытка зарегистрировать пустой экран", "UIManager")
		return
	if screen.screen_id == &"":
		Log.warning("Экран без screen_id не зарегистрирован: %s" % screen.name, "UIManager")
		return
	if _screens.has(screen.screen_id):
		var previous: UIScreen = _screens[screen.screen_id]
		if previous != screen:
			if previous.is_open():
				close_screen(screen.screen_id)
			_screens.erase(screen.screen_id)
			_free_screen(previous)
	_screens[screen.screen_id] = screen
	if screen.get_parent() != self:
		if screen.get_parent() != null:
			screen.get_parent().remove_child(screen)
		add_child(screen)


## Снимает экран с регистрации и освобождает его узел.
func unregister_screen(screen_id: StringName) -> void:
	if not _screens.has(screen_id):
		return
	var screen: UIScreen = _screens[screen_id]
	if screen.is_open():
		close_screen(screen_id)
	_screens.erase(screen_id)
	_free_screen(screen)


## Открывает экран. При exclusive закрывает остальные обычные экраны.
func open_screen(screen_id: StringName, exclusive: bool = true) -> bool:
	var screen: UIScreen = _get_screen(screen_id)
	if screen == null:
		return false

	if exclusive and not screen.is_modal:
		for open_id: StringName in _open_order.duplicate():
			if open_id != screen_id:
				close_screen(open_id)

	screen.open()
	if not _open_order.has(screen_id):
		_open_order.append(screen_id)
	EventBus.ui_screen_opened.emit(screen_id)
	return true


## Закрывает экран.
func close_screen(screen_id: StringName) -> bool:
	var screen: UIScreen = _get_screen(screen_id)
	if screen == null:
		return false
	screen.close()
	_open_order.erase(screen_id)
	_modal_stack.erase(screen_id)
	EventBus.ui_screen_closed.emit(screen_id)
	return true


## Переключает два экрана: закрывает текущий и открывает следующий.
func switch_screen(from_id: StringName, to_id: StringName) -> bool:
	close_screen(from_id)
	return open_screen(to_id, true)


## Показывает модальный экран поверх остальных.
func push_modal(screen_id: StringName) -> bool:
	var screen: UIScreen = _get_screen(screen_id)
	if screen == null:
		return false
	screen.is_modal = true
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	if not open_screen(screen_id, false):
		return false
	_modal_stack.append(screen_id)
	return true


## Закрывает верхнее модальное окно.
func pop_modal() -> bool:
	if _modal_stack.is_empty():
		return false
	var screen_id: StringName = _modal_stack.pop_back()
	return close_screen(screen_id)


## Закрывает все открытые экраны.
func close_all() -> void:
	for screen_id: StringName in _open_order.duplicate():
		close_screen(screen_id)
	_modal_stack.clear()


## Возвращает идентификаторы открытых экранов.
func get_open_screens() -> Array[StringName]:
	return _open_order.duplicate()


## Возвращает признак готовности менеджера.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние интерфейса для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"registered": _screens.keys(),
		"open": _open_order.duplicate(),
		"modal_stack": _modal_stack.duplicate(),
	}


func _get_screen(screen_id: StringName) -> UIScreen:
	if not _screens.has(screen_id):
		Log.warning("Экран не зарегистрирован: %s" % screen_id, "UIManager")
		return null
	return _screens[screen_id]


func _on_scene_load_started(_scene_path: String) -> void:
	# Новая сцена регистрирует свои экраны в _ready, поэтому старые нужно снять до смены сцены.
	close_all()
	for screen_id: StringName in _screens.keys():
		_free_screen(_screens[screen_id])
	_screens.clear()
	_open_order.clear()
	_modal_stack.clear()


func _free_screen(screen: UIScreen) -> void:
	if screen != null and is_instance_valid(screen):
		screen.queue_free()
