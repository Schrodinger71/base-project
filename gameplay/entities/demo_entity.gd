extends Node
## Демонстрационная сущность, собранная из компонентов.
##
## Сущность не содержит логики здоровья: она только связывает компонент с окружением.

@onready var health: HealthComponent = $HealthComponent


func _ready() -> void:
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)


## Наносит урон через компонент здоровья.
func apply_damage(amount: float) -> void:
	health.apply_damage(amount)


func _on_health_changed(current_health: float, max_health: float) -> void:
	Log.debug("Здоровье %s: %.1f / %.1f" % [name, current_health, max_health], "DemoEntity")


func _on_died() -> void:
	Log.info("Сущность %s уничтожена" % name, "DemoEntity")
	EventBus.emit_custom(&"demo_entity_died", {"entity": name})
