extends Node
## Централизованное хранение и применение настроек приложения.
##
## Данные сохраняются в ConfigFile между запусками.
## Отображение применяется здесь. Громкость, язык и управление применяют соответствующие менеджеры
## после сигнала [signal EventBus.settings_changed].

const SECTION_AUDIO: String = "audio"
const SECTION_DISPLAY: String = "display"
const SECTION_GRAPHICS: String = "graphics"
const SECTION_INPUT: String = "input"
const SECTION_LOCALIZATION: String = "localization"
const SECTION_CUSTOM: String = "custom"

const KEY_MASTER_VOLUME: String = "master_volume"
const KEY_MUSIC_VOLUME: String = "music_volume"
const KEY_SFX_VOLUME: String = "sfx_volume"
const KEY_FULLSCREEN: String = "fullscreen"
const KEY_WIDTH: String = "width"
const KEY_HEIGHT: String = "height"
const KEY_VSYNC: String = "vsync"
const KEY_MSAA_2D: String = "msaa_2d"
const KEY_MSAA_3D: String = "msaa_3d"
const KEY_LOCALE: String = "locale"

const DEFAULT_WIDTH: int = 1280
const DEFAULT_HEIGHT: int = 720
const DEFAULT_VOLUME: float = 1.0

var _config: ConfigFile = ConfigFile.new()
var _initialized: bool = false
var _defaults: Dictionary = {}


func _ready() -> void:
	_build_defaults()
	load_settings()
	apply_display_settings()
	_initialized = true
	Log.info("SettingsManager готов", "SettingsManager")


## Загружает настройки с диска. При отсутствии файла создаёт значения по умолчанию.
func load_settings() -> bool:
	var error: Error = _config.load(ProjectPaths.SETTINGS_FILE)
	if error == ERR_FILE_NOT_FOUND:
		Log.info("Файл настроек не найден, используются значения по умолчанию", "SettingsManager")
		_apply_defaults_to_config()
		save_settings()
		return true
	if error != OK:
		Log.error("Не удалось загрузить настройки: %s" % error_string(error), "SettingsManager")
		_apply_defaults_to_config()
		return false

	_ensure_missing_defaults()
	return true


## Сохраняет текущие настройки на диск.
func save_settings() -> bool:
	var error: Error = _config.save(ProjectPaths.SETTINGS_FILE)
	if error != OK:
		Log.error("Не удалось сохранить настройки: %s" % error_string(error), "SettingsManager")
		return false
	return true


## Возвращает значение настройки.
func get_value(section: String, key: String, default_value: Variant = null) -> Variant:
	if default_value == null and _defaults.has(section) and (_defaults[section] as Dictionary).has(key):
		default_value = _defaults[section][key]
	return _config.get_value(section, key, default_value)


## Записывает значение настройки и при необходимости сразу сохраняет файл.
func set_value(section: String, key: String, value: Variant, persist: bool = true) -> void:
	_config.set_value(section, key, value)
	EventBus.settings_changed.emit(section, key, value)
	if persist:
		save_settings()
	if section == SECTION_DISPLAY or section == SECTION_GRAPHICS:
		apply_display_settings()


## Регистрирует пользовательский параметр в секции custom.
func set_custom_value(key: String, value: Variant, persist: bool = true) -> void:
	set_value(SECTION_CUSTOM, key, value, persist)


## Возвращает пользовательский параметр.
func get_custom_value(key: String, default_value: Variant = null) -> Variant:
	return get_value(SECTION_CUSTOM, key, default_value)


## Сбрасывает настройки к значениям по умолчанию.
func reset_to_defaults() -> void:
	_config = ConfigFile.new()
	_apply_defaults_to_config()
	save_settings()
	apply_display_settings()
	EventBus.settings_changed.emit("", "", null)
	Log.info("Настройки сброшены к значениям по умолчанию", "SettingsManager")


## Применяет полноэкранный режим, разрешение, VSync и MSAA.
func apply_display_settings() -> void:
	var fullscreen: bool = bool(get_value(SECTION_DISPLAY, KEY_FULLSCREEN, false))
	var width: int = int(get_value(SECTION_DISPLAY, KEY_WIDTH, DEFAULT_WIDTH))
	var height: int = int(get_value(SECTION_DISPLAY, KEY_HEIGHT, DEFAULT_HEIGHT))
	var vsync_enabled: bool = bool(get_value(SECTION_DISPLAY, KEY_VSYNC, true))
	var msaa_2d: int = int(get_value(SECTION_GRAPHICS, KEY_MSAA_2D, Viewport.MSAA_DISABLED))
	var msaa_3d: int = int(get_value(SECTION_GRAPHICS, KEY_MSAA_3D, Viewport.MSAA_DISABLED))

	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(width, height))

	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	)

	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.msaa_2d = msaa_2d as Viewport.MSAA
		viewport.msaa_3d = msaa_3d as Viewport.MSAA


## Возвращает признак готовности менеджера.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние настроек для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"file": ProjectPaths.SETTINGS_FILE,
		"fullscreen": get_value(SECTION_DISPLAY, KEY_FULLSCREEN, false),
		"locale": get_value(SECTION_LOCALIZATION, KEY_LOCALE, AppConfig.load_project_config().default_locale),
		"master_volume": get_value(SECTION_AUDIO, KEY_MASTER_VOLUME, DEFAULT_VOLUME),
	}


func _build_defaults() -> void:
	_defaults = {
		SECTION_AUDIO: {
			KEY_MASTER_VOLUME: DEFAULT_VOLUME,
			KEY_MUSIC_VOLUME: DEFAULT_VOLUME,
			KEY_SFX_VOLUME: DEFAULT_VOLUME,
		},
		SECTION_DISPLAY: {
			KEY_FULLSCREEN: false,
			KEY_WIDTH: DEFAULT_WIDTH,
			KEY_HEIGHT: DEFAULT_HEIGHT,
			KEY_VSYNC: true,
		},
		SECTION_GRAPHICS: {
			KEY_MSAA_2D: Viewport.MSAA_DISABLED,
			KEY_MSAA_3D: Viewport.MSAA_DISABLED,
		},
		SECTION_LOCALIZATION: {
			KEY_LOCALE: AppConfig.load_project_config().default_locale,
		},
		SECTION_CUSTOM: {},
	}


func _apply_defaults_to_config() -> void:
	for section: String in _defaults.keys():
		var values: Dictionary = _defaults[section]
		for key: String in values.keys():
			_config.set_value(section, key, values[key])


func _ensure_missing_defaults() -> void:
	for section: String in _defaults.keys():
		var values: Dictionary = _defaults[section]
		for key: String in values.keys():
			if not _config.has_section_key(section, key):
				_config.set_value(section, key, values[key])
