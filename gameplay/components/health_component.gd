class_name HealthComponent
extends Component
## Демонстрационный компонент здоровья.
##
## Показывает принцип: компонент живёт отдельно от типа сущности,
## сообщает об изменениях сигналами и умеет сохраняться.
## Контракт сохранения совпадает с [Saveable].

## Здоровье изменилось.
signal health_changed(current_health: float, max_health: float)
## Здоровье опустилось до нуля.
signal died

## Максимальное здоровье.
@export var max_health: float = 100.0:
	set(value):
		max_health = maxf(value, 1.0)
		current_health = minf(current_health, max_health)

## Текущее здоровье.
@export var current_health: float = 100.0

var _is_dead: bool = false


func _ready() -> void:
	add_to_group(SaveManager.SAVEABLE_GROUP)
	current_health = clampf(current_health, 0.0, max_health)
	_is_dead = current_health <= 0.0


## Наносит урон. Возвращает фактически снятое здоровье.
func apply_damage(amount: float) -> float:
	if _is_dead or amount <= 0.0:
		return 0.0
	var previous: float = current_health
	current_health = maxf(current_health - amount, 0.0)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		_is_dead = true
		died.emit()
	return previous - current_health


## Восстанавливает здоровье. Возвращает фактически добавленное здоровье.
func heal(amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var previous: float = current_health
	current_health = minf(current_health + amount, max_health)
	if current_health > 0.0:
		_is_dead = false
	health_changed.emit(current_health, max_health)
	return current_health - previous


## Проверяет, что сущность мертва.
func is_dead() -> bool:
	return _is_dead


## Сериализует состояние компонента.
func to_save_data() -> Dictionary:
	return {
		"max_health": max_health,
		"current_health": current_health,
	}


## Восстанавливает состояние компонента.
func from_save_data(data: Dictionary) -> void:
	max_health = float(data.get("max_health", max_health))
	current_health = float(data.get("current_health", current_health))
	_is_dead = current_health <= 0.0
	health_changed.emit(current_health, max_health)
