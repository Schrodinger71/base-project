extends Control
## Вторая демонстрационная сцена для проверки переключения сцен.

@onready var _title: Label = $Center/VBox/Title
@onready var _back_button: Button = $Center/VBox/BackButton


func _ready() -> void:
	_refresh_texts()
	_back_button.pressed.connect(_on_back_pressed)
	EventBus.language_changed.connect(_on_language_changed)


func _refresh_texts() -> void:
	_title.text = LocalizationManager.translate(&"DEMO_SECONDARY_TITLE")
	_back_button.text = LocalizationManager.translate(&"DEMO_BACK")


func _on_back_pressed() -> void:
	await SceneManager.change_scene_async(ProjectPaths.DEMO_MAIN_SCENE)


func _on_language_changed(_locale: String) -> void:
	_refresh_texts()
