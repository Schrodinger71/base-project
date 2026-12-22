class_name EntityConfig
extends Resource
## Пример конфигурации сущности через пользовательский Resource.
##
## Конкретные игровые данные сюда не закладываются: ресурс задаёт общий шаблон.

## Отображаемое имя сущности.
@export var display_name: String = "Entity"

## Базовое здоровье, которое можно передать HealthComponent.
@export var max_health: float = 100.0

## Произвольные параметры для расширения без смены класса.
@export var extra: Dictionary = {}
