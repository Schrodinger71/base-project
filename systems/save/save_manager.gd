extends Node
## Универсальная система сохранений в JSON.
##
## Формат версионируется. Игровые объекты сериализуются через контракт Saveable.

const SAVE_VERSION: int = 1
const SAVEABLE_GROUP: StringName = &"saveable"

var _initialized: bool = false
var _slot_count: int = 3


func _ready() -> void:
	_ensure_save_directory()
	_initialized = true
	Log.info("SaveManager готов", "SaveManager")


## Задаёт число слотов. Вызывается при инициализации приложения из AppConfig.
func configure(slot_count: int) -> void:
	_slot_count = maxi(1, slot_count)


## Возвращает количество доступных слотов.
func get_slot_count() -> int:
	return _slot_count


## Проверяет наличие файла слота.
func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(_slot_path(slot))


## Возвращает список занятых слотов.
func list_occupied_slots() -> Array[int]:
	var slots: Array[int] = []
	for slot: int in _slot_count:
		if has_slot(slot):
			slots.append(slot)
	return slots


## Сохраняет словарь данных в указанный слот.
func save_slot(slot: int, data: Dictionary) -> bool:
	if not _is_valid_slot(slot):
		_fail_save(slot, "Некорректный номер слота")
		return false

	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"slot": slot,
		"timestamp_unix": Time.get_unix_time_from_system(),
		"data": data,
	}
	var result: JsonFile.Result = JsonFile.write_dictionary(_slot_path(slot), payload)
	if not result.ok:
		_fail_save(slot, result.error)
		return false

	EventBus.save_completed.emit(slot)
	Log.info("Слот %d сохранён" % slot, "SaveManager")
	return true


## Загружает данные слота. При ошибке возвращает пустой словарь.
func load_slot(slot: int) -> Dictionary:
	if not _is_valid_slot(slot):
		_fail_load(slot, "Некорректный номер слота")
		return {}

	var result: JsonFile.Result = JsonFile.read_dictionary(_slot_path(slot))
	if not result.ok:
		_fail_load(slot, result.error)
		return {}

	var payload: Dictionary = result.data
	var version: int = int(payload.get("version", 0))
	if version > SAVE_VERSION:
		_fail_load(slot, "Версия сохранения новее поддерживаемой: %d" % version)
		return {}

	var migrated: Dictionary = _migrate(payload, version)
	if not migrated.has("data") or typeof(migrated["data"]) != TYPE_DICTIONARY:
		_fail_load(slot, "В сохранении отсутствует раздел data")
		return {}

	EventBus.load_completed.emit(slot)
	Log.info("Слот %d загружен" % slot, "SaveManager")
	return migrated["data"]


## Удаляет файл слота.
func delete_slot(slot: int) -> bool:
	if not _is_valid_slot(slot):
		Log.warning("Некорректный номер слота для удаления: %d" % slot, "SaveManager")
		return false
	var path: String = _slot_path(slot)
	if not FileAccess.file_exists(path):
		return true
	var error: Error = DirAccess.remove_absolute(path)
	if error != OK:
		Log.error("Не удалось удалить слот %d: %s" % [slot, error_string(error)], "SaveManager")
		return false
	return true


## Собирает данные всех объектов группы saveable в текущем дереве сцены.
func collect_scene_data(root: Node = null) -> Dictionary:
	var search_root: Node = root if root != null else get_tree().current_scene
	var objects: Dictionary = {}
	if search_root == null:
		return {"objects": objects}

	for node: Node in get_tree().get_nodes_in_group(SAVEABLE_GROUP):
		if not search_root.is_ancestor_of(node) and node != search_root:
			continue
		if node.has_method("to_save_data"):
			objects[str(node.get_path())] = node.call("to_save_data")
	return {"objects": objects}


## Применяет ранее собранные данные к объектам группы saveable.
func apply_scene_data(data: Dictionary, root: Node = null) -> void:
	var search_root: Node = root if root != null else get_tree().current_scene
	if search_root == null:
		return
	var objects: Dictionary = data.get("objects", {})
	for node: Node in get_tree().get_nodes_in_group(SAVEABLE_GROUP):
		if not search_root.is_ancestor_of(node) and node != search_root:
			continue
		var key: String = str(node.get_path())
		if objects.has(key) and node.has_method("from_save_data"):
			node.call("from_save_data", objects[key])


## Возвращает признак готовности менеджера.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние сохранений для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"version": SAVE_VERSION,
		"slot_count": _slot_count,
		"occupied_slots": list_occupied_slots(),
		"directory": ProjectPaths.SAVE_DIRECTORY,
	}


func _ensure_save_directory() -> void:
	if DirAccess.dir_exists_absolute(ProjectPaths.SAVE_DIRECTORY):
		return
	var error: Error = DirAccess.make_dir_recursive_absolute(ProjectPaths.SAVE_DIRECTORY)
	if error != OK:
		Log.error("Не удалось создать каталог сохранений: %s" % error_string(error), "SaveManager")


func _slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [ProjectPaths.SAVE_DIRECTORY, slot]


func _is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot < _slot_count


func _migrate(payload: Dictionary, from_version: int) -> Dictionary:
	var migrated: Dictionary = payload.duplicate(true)
	if from_version < 1:
		# Версия 0: данные могли лежать в корне файла.
		if not migrated.has("data"):
			var legacy_data: Dictionary = migrated.duplicate(true)
			legacy_data.erase("version")
			legacy_data.erase("slot")
			legacy_data.erase("timestamp_unix")
			migrated["data"] = legacy_data
		migrated["version"] = 1
	return migrated


func _fail_save(slot: int, reason: String) -> void:
	Log.error("Сохранение слота %d не удалось: %s" % [slot, reason], "SaveManager")
	EventBus.save_failed.emit(slot, reason)


func _fail_load(slot: int, reason: String) -> void:
	Log.error("Загрузка слота %d не удалась: %s" % [slot, reason], "SaveManager")
	EventBus.load_failed.emit(slot, reason)
