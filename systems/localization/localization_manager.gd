extends Node
## Управление языком через встроенный TranslationServer.

var _initialized: bool = false
var _available_locales: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_refresh_available_locales()
	EventBus.settings_changed.connect(_on_settings_changed)

	var saved_locale: String = str(SettingsManager.get_value(
		SettingsManager.SECTION_LOCALIZATION,
		SettingsManager.KEY_LOCALE,
		_default_locale()
	))
	set_locale(saved_locale, false)
	_initialized = true
	Log.info("LocalizationManager готов, язык: %s" % get_locale(), "LocalizationManager")


## Возвращает текущую локаль.
func get_locale() -> String:
	return TranslationServer.get_locale()


## Возвращает список загруженных локалей.
func get_available_locales() -> PackedStringArray:
	return _available_locales.duplicate()


## Переключает язык во время выполнения и сохраняет выбор.
func set_locale(locale: String, persist: bool = true) -> bool:
	if locale.is_empty():
		Log.warning("Пустая локаль отклонена", "LocalizationManager")
		return false

	var standardized: String = TranslationServer.standardize_locale(locale)
	if not _is_locale_supported(standardized) and not _is_locale_supported(locale):
		Log.warning("Локаль не поддерживается: %s" % locale, "LocalizationManager")
		return false

	TranslationServer.set_locale(locale)
	if persist:
		SettingsManager.set_value(
			SettingsManager.SECTION_LOCALIZATION,
			SettingsManager.KEY_LOCALE,
			TranslationServer.get_locale(),
			true
		)
	EventBus.language_changed.emit(TranslationServer.get_locale())
	return true


## Переводит ключ через TranslationServer.
func translate(message: StringName, context: StringName = &"") -> String:
	return str(TranslationServer.translate(message, context))


## Возвращает признак готовности менеджера.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние локализации для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"locale": get_locale(),
		"available_locales": Array(_available_locales),
	}


func _refresh_available_locales() -> void:
	_available_locales = TranslationServer.get_loaded_locales()
	if _available_locales.is_empty():
		# CSV может ещё не быть импортирован в редакторе; оставляем базовый набор.
		_available_locales = PackedStringArray(["en", "ru"])


func _is_locale_supported(locale: String) -> bool:
	var language: String = locale.substr(0, 2)
	for available: String in _available_locales:
		if available == locale or available.begins_with(language):
			return true
	return TranslationServer.get_loaded_locales().has(locale)


func _on_settings_changed(section: String, key: String, value: Variant) -> void:
	if section == SettingsManager.SECTION_LOCALIZATION and key == SettingsManager.KEY_LOCALE:
		var locale: String = str(value)
		if locale != TranslationServer.get_locale():
			set_locale(locale, false)
	elif section.is_empty():
		# Полный сброс настроек.
		var saved_locale: String = str(SettingsManager.get_value(
			SettingsManager.SECTION_LOCALIZATION,
			SettingsManager.KEY_LOCALE,
			_default_locale()
		))
		set_locale(saved_locale, false)


## Возвращает язык из AppConfig, если он задан.
func _default_locale() -> String:
	var locale: String = AppConfig.load_project_config().default_locale
	if locale.is_empty():
		return "ru"
	return locale
