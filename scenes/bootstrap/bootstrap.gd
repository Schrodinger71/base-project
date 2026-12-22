extends Control
## Стартовая сцена: проверяет менеджеры и загружает стартовую сцену.

@onready var _status_label: Label = $StatusLabel


func _ready() -> void:
	_status_label.text = LocalizationManager.translate(&"BOOT_INIT")
	await get_tree().process_frame
	_start()


func _start() -> void:
	if not App.is_ready():
		_show_errors(App.get_init_errors())
		return

	_status_label.text = LocalizationManager.translate(&"BOOT_LOADING")
	var start_scene: String = App.get_config().start_scene_path
	var loaded: bool = await SceneManager.change_scene_async(start_scene)
	if not loaded:
		_show_errors(PackedStringArray(["Не удалось загрузить стартовую сцену: %s" % start_scene]))


func _show_errors(errors: PackedStringArray) -> void:
	var lines: PackedStringArray = PackedStringArray([LocalizationManager.translate(&"BOOT_FAILED")])
	for error: String in errors:
		lines.append(error)
		Log.error(error, "Bootstrap")
	_status_label.text = "\n".join(lines)
