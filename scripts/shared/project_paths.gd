class_name ProjectPaths
extends RefCounted
## Централизованные пути проекта.
##
## Используйте эти константы вместо строковых литералов в игровом коде.

const BOOTSTRAP_SCENE: String = "res://scenes/bootstrap/bootstrap.tscn"
const DEMO_MAIN_SCENE: String = "res://scenes/development/demo_main.tscn"
const DEMO_SECONDARY_SCENE: String = "res://scenes/development/demo_secondary.tscn"
const DEMO_ENTITY_SCENE: String = "res://gameplay/entities/demo_entity.tscn"
const APP_CONFIG: String = "res://core/resources/default_app_config.tres"
const TRANSLATIONS_CSV: String = "res://systems/localization/translations.csv"
const SETTINGS_FILE: String = "user://settings.cfg"
const INPUT_BINDINGS_FILE: String = "user://input_bindings.cfg"
const SAVE_DIRECTORY: String = "user://saves"
