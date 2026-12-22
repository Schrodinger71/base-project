class_name UIScreen
extends Control
## Базовый экран интерфейса.
##
## Наследники переопределяют [method on_opened] и [method on_closed] при необходимости.

## Локальный сигнал открытия экрана.
signal opened
## Локальный сигнал закрытия экрана.
signal closed

## Идентификатор экрана для UIManager.
@export var screen_id: StringName = &""
## Если true, экран перекрывает ввод под собой.
@export var is_modal: bool = false

var _is_open: bool = false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP if is_modal else Control.MOUSE_FILTER_IGNORE


## Открывает экран.
func open() -> void:
	if _is_open:
		return
	_is_open = true
	visible = true
	on_opened()
	opened.emit()


## Закрывает экран.
func close() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	on_closed()
	closed.emit()


## Возвращает, открыт ли экран.
func is_open() -> bool:
	return _is_open


## Хук для наследников после открытия. Базовая реализация намеренно пустая.
func on_opened() -> void:
	pass


## Хук для наследников после закрытия. Базовая реализация намеренно пустая.
func on_closed() -> void:
	pass
