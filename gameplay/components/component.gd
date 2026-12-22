class_name Component
extends Node
## Базовый компонент сущности.
##
## Компонент не зависит от конкретного типа владельца: достаточно родительского узла.


## Возвращает узел-владелец компонента.
func get_owner_entity() -> Node:
	return get_parent()


## Проверяет, что компонент подключён к сущности.
func has_owner_entity() -> bool:
	return get_parent() != null
