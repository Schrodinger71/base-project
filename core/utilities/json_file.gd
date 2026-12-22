class_name JsonFile
extends RefCounted
## Чтение и запись JSON-файлов с явной обработкой ошибок.


## Результат операции с файлом.
class Result:
	var ok: bool = false
	var data: Variant = null
	var error: String = ""

	func _init(p_ok: bool = false, p_data: Variant = null, p_error: String = "") -> void:
		ok = p_ok
		data = p_data
		error = p_error


## Читает JSON-объект из файла.
static func read_dictionary(path: String) -> Result:
	if not FileAccess.file_exists(path):
		return Result.new(false, null, "Файл не найден: %s" % path)

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return Result.new(false, null, "Не удалось открыть файл: %s (%s)" % [path, error_string(FileAccess.get_open_error())])

	var text: String = file.get_as_text()
	file.close()

	if text.strip_edges().is_empty():
		return Result.new(false, null, "Файл пуст: %s" % path)

	var json := JSON.new()
	var parse_error: Error = json.parse(text)
	if parse_error != OK:
		return Result.new(false, null, "Повреждённый JSON: %s (%s)" % [path, json.get_error_message()])
	if typeof(json.data) != TYPE_DICTIONARY:
		return Result.new(false, null, "Ожидался JSON-объект: %s" % path)

	return Result.new(true, json.data, "")


## Записывает словарь в JSON-файл. Создаёт каталог при необходимости.
static func write_dictionary(path: String, data: Dictionary) -> Result:
	var directory: String = path.get_base_dir()
	if not directory.is_empty() and not DirAccess.dir_exists_absolute(directory):
		var make_error: Error = DirAccess.make_dir_recursive_absolute(directory)
		if make_error != OK:
			return Result.new(false, null, "Не удалось создать каталог: %s (%s)" % [directory, error_string(make_error)])

	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return Result.new(false, null, "Не удалось записать файл: %s (%s)" % [path, error_string(FileAccess.get_open_error())])

	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return Result.new(true, data, "")
