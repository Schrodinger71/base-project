extends Node
## Управление вводом через InputMap.
##
## Не заменяет низкоуровневую обработку Godot: только действия, переназначение и сохранение привязок.

const ACTION_PAUSE: StringName = &"pause"
const ACTION_CONFIRM: StringName = &"confirm"
const ACTION_CANCEL: StringName = &"cancel"

var _initialized: bool = false
var _default_events: Dictionary = {}


func _ready() -> void:
	_ensure_default_actions()
	_capture_default_events()
	load_bindings()
	_initialized = true
	Log.info("InputManager готов", "InputManager")


## Проверяет, что действие сейчас нажато.
func is_action_pressed(action: StringName) -> bool:
	return Input.is_action_pressed(action)


## Проверяет одиночное нажатие действия.
func is_action_just_pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(action)


## Возвращает вектор движения по четырём действиям.
func get_vector(negative_x: StringName, positive_x: StringName, negative_y: StringName, positive_y: StringName) -> Vector2:
	return Input.get_vector(negative_x, positive_x, negative_y, positive_y)


## Возвращает текущие события действия.
func get_action_events(action: StringName) -> Array[InputEvent]:
	return InputMap.action_get_events(action)


## Переназначает действие на новое событие, сохраняя тип устройства.
func rebind_action(action: StringName, event: InputEvent, replace_same_device: bool = true) -> bool:
	if not InputMap.has_action(action):
		Log.warning("Неизвестное действие: %s" % action, "InputManager")
		return false
	if event == null:
		Log.warning("Пустое событие переназначения для %s" % action, "InputManager")
		return false

	if replace_same_device:
		_erase_events_of_same_device(action, event)

	InputMap.action_add_event(action, event)
	save_bindings()
	Log.info("Действие %s переназначено" % action, "InputManager")
	return true


## Восстанавливает стандартные привязки проекта.
func reset_bindings() -> void:
	for action: StringName in _default_events.keys():
		InputMap.action_erase_events(action)
		var events: Array = _default_events[action]
		for event: InputEvent in events:
			InputMap.action_add_event(action, event.duplicate())
	save_bindings()
	Log.info("Привязки ввода сброшены", "InputManager")


## Сохраняет пользовательские привязки.
func save_bindings() -> bool:
	var config := ConfigFile.new()
	for action: StringName in InputMap.get_actions():
		if str(action).begins_with("ui_"):
			continue
		var serialized: Array = []
		for event: InputEvent in InputMap.action_get_events(action):
			serialized.append(_serialize_event(event))
		config.set_value("actions", str(action), serialized)

	var error: Error = config.save(ProjectPaths.INPUT_BINDINGS_FILE)
	if error != OK:
		Log.error("Не удалось сохранить привязки ввода: %s" % error_string(error), "InputManager")
		return false
	return true


## Загружает пользовательские привязки, если файл существует.
func load_bindings() -> bool:
	var config := ConfigFile.new()
	var error: Error = config.load(ProjectPaths.INPUT_BINDINGS_FILE)
	if error == ERR_FILE_NOT_FOUND:
		return true
	if error != OK:
		Log.error("Не удалось загрузить привязки ввода: %s" % error_string(error), "InputManager")
		return false

	if not config.has_section("actions"):
		return true

	for action_name: String in config.get_section_keys("actions"):
		var action: StringName = StringName(action_name)
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var serialized: Array = config.get_value("actions", action_name, [])
		for item: Variant in serialized:
			var event: InputEvent = _deserialize_event(item)
			if event != null:
				InputMap.action_add_event(action, event)
	return true


## Возвращает признак готовности менеджера.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние ввода для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"pause_events": InputMap.action_get_events(ACTION_PAUSE).size(),
		"bindings_file": ProjectPaths.INPUT_BINDINGS_FILE,
	}


func _ensure_default_actions() -> void:
	_add_action_if_missing(ACTION_PAUSE, KEY_ESCAPE, JOY_BUTTON_START)
	_add_action_if_missing(ACTION_CONFIRM, KEY_ENTER, JOY_BUTTON_A)
	_add_action_if_missing(ACTION_CANCEL, KEY_BACKSPACE, JOY_BUTTON_B)


func _add_action_if_missing(action: StringName, keycode: Key, joy_button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)

	if InputMap.action_get_events(action).is_empty():
		var key_event := InputEventKey.new()
		key_event.physical_keycode = keycode
		InputMap.action_add_event(action, key_event)

		var joy_event := InputEventJoypadButton.new()
		joy_event.button_index = joy_button
		InputMap.action_add_event(action, joy_event)


func _capture_default_events() -> void:
	_default_events.clear()
	for action: StringName in [ACTION_PAUSE, ACTION_CONFIRM, ACTION_CANCEL]:
		var copies: Array[InputEvent] = []
		for event: InputEvent in InputMap.action_get_events(action):
			copies.append(event.duplicate())
		_default_events[action] = copies


func _erase_events_of_same_device(action: StringName, event: InputEvent) -> void:
	var remaining: Array[InputEvent] = []
	for existing: InputEvent in InputMap.action_get_events(action):
		if not _is_same_device_type(existing, event):
			remaining.append(existing)
	InputMap.action_erase_events(action)
	for kept: InputEvent in remaining:
		InputMap.action_add_event(action, kept)


func _is_same_device_type(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return true
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return true
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return true
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		return true
	return false


func _serialize_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return {
			"type": "key",
			"physical_keycode": key_event.physical_keycode,
			"keycode": key_event.keycode,
		}
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return {
			"type": "mouse_button",
			"button_index": mouse_event.button_index,
		}
	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		return {
			"type": "joy_button",
			"button_index": joy_event.button_index,
		}
	if event is InputEventJoypadMotion:
		var motion_event := event as InputEventJoypadMotion
		return {
			"type": "joy_motion",
			"axis": motion_event.axis,
			"axis_value": motion_event.axis_value,
		}
	return {"type": "unknown"}


func _deserialize_event(data: Variant) -> InputEvent:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var dict: Dictionary = data
	match str(dict.get("type", "")):
		"key":
			var key_event := InputEventKey.new()
			key_event.physical_keycode = int(dict.get("physical_keycode", 0)) as Key
			key_event.keycode = int(dict.get("keycode", 0)) as Key
			return key_event
		"mouse_button":
			var mouse_event := InputEventMouseButton.new()
			mouse_event.button_index = int(dict.get("button_index", 0)) as MouseButton
			return mouse_event
		"joy_button":
			var joy_event := InputEventJoypadButton.new()
			joy_event.button_index = int(dict.get("button_index", 0)) as JoyButton
			return joy_event
		"joy_motion":
			var motion_event := InputEventJoypadMotion.new()
			motion_event.axis = int(dict.get("axis", 0)) as JoyAxis
			motion_event.axis_value = float(dict.get("axis_value", 0.0))
			return motion_event
		_:
			Log.warning("Пропущено неизвестное событие ввода", "InputManager")
			return null
