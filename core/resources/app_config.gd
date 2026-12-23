class_name AppConfig
extends Resource
## Конфигурация запуска приложения.
##
## Хранит пути и базовые параметры, которые можно заменить без правки менеджеров.

## Сцена, загружаемая после успешной инициализации.
@export_file("*.tscn") var start_scene_path: String = ProjectPaths.DEMO_MAIN_SCENE

## Количество слотов сохранения.
@export_range(1, 20, 1) var save_slot_count: int = 3

## Язык по умолчанию, если в настройках ещё ничего не сохранено.
@export var default_locale: String = "ru"

## Включать плавный переход между сценами.
@export var use_scene_transitions: bool = true


## Загружает конфигурацию проекта или создаёт значения по умолчанию.
static func load_project_config() -> AppConfig:
	if ResourceLoader.exists(ProjectPaths.APP_CONFIG):
		var config := load(ProjectPaths.APP_CONFIG) as AppConfig
		if config != null:
			return config
	return AppConfig.new()
