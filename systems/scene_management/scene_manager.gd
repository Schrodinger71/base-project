extends CanvasLayer
## Универсальная смена сцен с асинхронной загрузкой и обработкой ошибок.
##
## Переход можно заменить через [method set_transition]. Узел перехода должен
## реализовать методы play_out(), play_in() и reset().
## Игровые объекты не обращаются к деталям загрузки напрямую.

var _initialized: bool = false
var _current_scene_path: String = ""
var _is_loading: bool = false
var _transitions_enabled: bool = true
var _transition: Node
var _loading_label: Label


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_loading_label()
	set_transition(FadeTransition.new())
	_initialized = true
	Log.info("SceneManager готов", "SceneManager")


## Включает или отключает переход при смене сцены.
func set_transition_enabled(enabled: bool) -> void:
	_transitions_enabled = enabled


## Назначает пользовательский переход или экран загрузки.
func set_transition(transition: Node) -> void:
	if _transition != null and is_instance_valid(_transition):
		_transition.queue_free()
	_transition = transition
	if _transition != null:
		add_child(_transition)


## Возвращает путь текущей сцены.
func get_current_scene_path() -> String:
	if not _current_scene_path.is_empty():
		return _current_scene_path
	var current: Node = get_tree().current_scene
	if current != null:
		return current.scene_file_path
	return ""


## Возвращает текущую сцену.
func get_current_scene() -> Node:
	return get_tree().current_scene


## Проверяет, выполняется ли загрузка.
func is_loading() -> bool:
	return _is_loading


## Меняет сцену, загружая ресурс в основном потоке. Нужен await.
## Для тяжёлых сцен предпочтителен [method change_scene_async].
func change_scene(scene_path: String) -> bool:
	if not _begin_load(scene_path):
		return false

	await _play_out()

	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		_fail_load(scene_path, "Не удалось загрузить PackedScene")
		return false

	var error: Error = get_tree().change_scene_to_packed(packed)
	if error != OK:
		_fail_load(scene_path, "change_scene_to_packed: %s" % error_string(error))
		return false

	await get_tree().process_frame
	_finish_load(scene_path)
	await _play_in()
	return true


## Асинхронно загружает сцену, сообщая прогресс через EventBus.
func change_scene_async(scene_path: String) -> bool:
	if not _begin_load(scene_path):
		return false

	await _play_out()
	_set_loading_visible(true)

	var request_error: Error = ResourceLoader.load_threaded_request(scene_path)
	if request_error != OK:
		_fail_load(scene_path, "load_threaded_request: %s" % error_string(request_error))
		return false

	while true:
		var progress: Array = []
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(scene_path, progress)
		var progress_value: float = 0.0
		if progress.size() > 0:
			progress_value = float(progress[0])
		EventBus.scene_load_progress.emit(scene_path, progress_value)
		_loading_label.text = "Загрузка: %d%%" % int(progress_value * 100.0)

		match status:
			ResourceLoader.THREAD_LOAD_LOADED:
				break
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_fail_load(scene_path, "Асинхронная загрузка завершилась ошибкой")
				return false
			_:
				await get_tree().process_frame

	var packed: PackedScene = ResourceLoader.load_threaded_get(scene_path) as PackedScene
	if packed == null:
		_fail_load(scene_path, "Загруженный ресурс не является PackedScene")
		return false

	var error: Error = get_tree().change_scene_to_packed(packed)
	if error != OK:
		_fail_load(scene_path, "change_scene_to_packed: %s" % error_string(error))
		return false

	await get_tree().process_frame
	_set_loading_visible(false)
	_finish_load(scene_path)
	await _play_in()
	return true


## Перезагружает текущую сцену.
func reload_current_scene() -> bool:
	var path: String = get_current_scene_path()
	if path.is_empty():
		Log.error("Нельзя перезагрузить сцену: путь неизвестен", "SceneManager")
		return false
	return await change_scene_async(path)


## Возвращает признак готовности менеджера.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние менеджера сцен для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"current_scene_path": get_current_scene_path(),
		"is_loading": _is_loading,
		"transitions_enabled": _transitions_enabled,
	}


func _begin_load(scene_path: String) -> bool:
	if _is_loading:
		Log.warning("Загрузка уже выполняется, запрос отклонён: %s" % scene_path, "SceneManager")
		return false
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		_fail_load(scene_path, "Сцена не найдена")
		return false

	_is_loading = true
	EventBus.scene_load_started.emit(scene_path)
	return true


func _finish_load(scene_path: String) -> void:
	_current_scene_path = scene_path
	_is_loading = false
	EventBus.scene_changed.emit(scene_path)
	Log.info("Сцена загружена: %s" % scene_path, "SceneManager")


func _fail_load(scene_path: String, reason: String) -> void:
	_is_loading = false
	_set_loading_visible(false)
	Log.error("Ошибка загрузки сцены %s: %s" % [scene_path, reason], "SceneManager")
	EventBus.scene_load_failed.emit(scene_path, reason)
	if _transition != null and _transition.has_method("reset"):
		_transition.call("reset")


func _play_out() -> void:
	if not _transitions_enabled or _transition == null:
		return
	if _transition.has_method("play_out"):
		await _transition.play_out()


func _play_in() -> void:
	if not _transitions_enabled or _transition == null:
		return
	if _transition.has_method("play_in"):
		await _transition.play_in()


func _create_loading_label() -> void:
	_loading_label = Label.new()
	_loading_label.name = "LoadingLabel"
	_loading_label.visible = false
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_loading_label)


func _set_loading_visible(visible: bool) -> void:
	if _loading_label != null:
		_loading_label.visible = visible
