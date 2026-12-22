extends Node
## Единая точка логирования проекта.
##
## Информационные сообщения идут в стандартный вывод.
## Предупреждения и ошибки передаются встроенным механизмам Godot и не подавляются.

enum Level {
	DEBUG,
	INFO,
	WARNING,
	ERROR,
}

## Минимальный уровень сообщений, попадающих в лог.
var min_level: Level = Level.DEBUG

var _initialized: bool = false
var _message_counts: Dictionary = {
	Level.DEBUG: 0,
	Level.INFO: 0,
	Level.WARNING: 0,
	Level.ERROR: 0,
}


func _ready() -> void:
	if not OS.is_debug_build():
		min_level = Level.INFO
	_initialized = true
	info("Логгер готов", "Log")


## Пишет отладочное сообщение.
func debug(message: String, context: String = "") -> void:
	_write(Level.DEBUG, message, context)


## Пишет информационное сообщение.
func info(message: String, context: String = "") -> void:
	_write(Level.INFO, message, context)


## Пишет предупреждение через push_warning.
func warning(message: String, context: String = "") -> void:
	_write(Level.WARNING, message, context)


## Пишет ошибку через push_error.
func error(message: String, context: String = "") -> void:
	_write(Level.ERROR, message, context)


## Возвращает признак готовности логгера.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние логгера для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"min_level": Level.keys()[min_level],
		"counts": {
			"debug": _message_counts[Level.DEBUG],
			"info": _message_counts[Level.INFO],
			"warning": _message_counts[Level.WARNING],
			"error": _message_counts[Level.ERROR],
		},
	}


func _write(level: Level, message: String, context: String) -> void:
	if level < min_level:
		return

	_message_counts[level] = int(_message_counts[level]) + 1
	var prefix: String = "[%s]" % Level.keys()[level]
	if not context.is_empty():
		prefix += "[%s]" % context
	var line: String = "%s %s" % [prefix, message]

	match level:
		Level.WARNING:
			push_warning(line)
			print(line)
		Level.ERROR:
			push_error(line)
			printerr(line)
		_:
			print(line)
