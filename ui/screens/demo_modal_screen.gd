class_name DemoModalScreen
extends UIScreen
## Минимальное модальное окно для проверки UIManager.

@onready var _label: Label = $Panel/VBox/Label
@onready var _close_button: Button = $Panel/VBox/CloseButton


func _ready() -> void:
	super._ready()
	screen_id = &"demo_modal"
	is_modal = true
	_close_button.pressed.connect(_on_close_pressed)
	_refresh_text()
	EventBus.language_changed.connect(_on_language_changed)


func on_opened() -> void:
	_refresh_text()


func _refresh_text() -> void:
	_label.text = LocalizationManager.translate(&"DEMO_MODAL_TEXT")
	_close_button.text = LocalizationManager.translate(&"DEMO_CLOSE_MODAL")


func _on_close_pressed() -> void:
	UIManager.pop_modal()


func _on_language_changed(_locale: String) -> void:
	_refresh_text()
