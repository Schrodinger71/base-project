class_name Saveable
extends Node
## Контракт сериализации игрового объекта.
##
## Наследники обязаны переопределить [method to_save_data] и [method from_save_data].
## Объект следует добавить в группу [code]saveable[/code], чтобы SaveManager мог его найти.
## Компоненты могут реализовать те же методы без наследования от этого класса.


## Возвращает данные объекта для сохранения.
func to_save_data() -> Dictionary:
	push_error("Saveable.to_save_data() должен быть переопределён в %s" % name)
	return {}


## Восстанавливает состояние объекта из ранее сохранённых данных.
func from_save_data(_data: Dictionary) -> void:
	push_error("Saveable.from_save_data() должен быть переопределён в %s" % name)
