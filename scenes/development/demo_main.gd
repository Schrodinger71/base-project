extends Control
## Минимальная демонстрационная сцена для проверки базовых систем.

const MODAL_SCENE: PackedScene = preload("res://ui/screens/demo_modal_screen.tscn")
const ENTITY_SCENE: PackedScene = preload("res://gameplay/entities/demo_entity.tscn")

@onready var _title: Label = $Margin/VBox/Title
@onready var _hint: Label = $Margin/VBox/Hint
@onready var _status: Label = $Margin/VBox/Status
@onready var _health_label: Label = $Margin/VBox/HealthLabel
@onready var _log_label: Label = $Margin/VBox/LogLabel
@onready var _buttons: VBoxContainer = $Margin/VBox/Buttons

var _entity: Node
var _music_stream: AudioStreamWAV
var _sfx_stream: AudioStreamWAV


func _ready() -> void:
	_music_stream = AudioToneFactory.create_sine_tone(220.0, 0.8)
	_sfx_stream = AudioToneFactory.create_sine_tone(660.0, 0.12)
	_spawn_entity()
	_register_modal()
	_connect_buttons()
	_connect_events()
	_refresh_texts()
	_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputManager.ACTION_PAUSE):
		App.toggle_pause()
		_refresh_status()
		get_viewport().set_input_as_handled()


func _spawn_entity() -> void:
	_entity = ENTITY_SCENE.instantiate()
	add_child(_entity)
	var health: HealthComponent = _entity.get_node("HealthComponent")
	health.health_changed.connect(_on_health_changed)
	_on_health_changed(health.current_health, health.max_health)


func _register_modal() -> void:
	var modal: DemoModalScreen = MODAL_SCENE.instantiate()
	UIManager.register_screen(modal)


func _connect_buttons() -> void:
	$Margin/VBox/Buttons/OpenSecondary.pressed.connect(_on_open_secondary)
	$Margin/VBox/Buttons/Reload.pressed.connect(_on_reload)
	$Margin/VBox/Buttons/Save.pressed.connect(_on_save)
	$Margin/VBox/Buttons/Load.pressed.connect(_on_load)
	$Margin/VBox/Buttons/Damage.pressed.connect(_on_damage)
	$Margin/VBox/Buttons/Heal.pressed.connect(_on_heal)
	$Margin/VBox/Buttons/PlaySfx.pressed.connect(_on_play_sfx)
	$Margin/VBox/Buttons/ToggleMusic.pressed.connect(_on_toggle_music)
	$Margin/VBox/Buttons/ToggleLanguage.pressed.connect(_on_toggle_language)
	$Margin/VBox/Buttons/TogglePause.pressed.connect(_on_toggle_pause)
	$Margin/VBox/Buttons/OpenModal.pressed.connect(_on_open_modal)
	$Margin/VBox/Buttons/SendEvent.pressed.connect(_on_send_event)


func _connect_events() -> void:
	EventBus.language_changed.connect(_on_language_changed)
	EventBus.app_state_changed.connect(_on_app_state_changed)
	EventBus.subscribe_custom(_on_custom_event)


func _refresh_texts() -> void:
	_title.text = LocalizationManager.translate(&"DEMO_TITLE")
	_hint.text = LocalizationManager.translate(&"DEMO_HINT")
	$Margin/VBox/Buttons/OpenSecondary.text = LocalizationManager.translate(&"DEMO_OPEN_SECONDARY")
	$Margin/VBox/Buttons/Reload.text = LocalizationManager.translate(&"DEMO_RELOAD")
	$Margin/VBox/Buttons/Save.text = LocalizationManager.translate(&"DEMO_SAVE")
	$Margin/VBox/Buttons/Load.text = LocalizationManager.translate(&"DEMO_LOAD")
	$Margin/VBox/Buttons/Damage.text = LocalizationManager.translate(&"DEMO_DAMAGE")
	$Margin/VBox/Buttons/Heal.text = LocalizationManager.translate(&"DEMO_HEAL")
	$Margin/VBox/Buttons/PlaySfx.text = LocalizationManager.translate(&"DEMO_PLAY_SFX")
	$Margin/VBox/Buttons/ToggleMusic.text = LocalizationManager.translate(&"DEMO_TOGGLE_MUSIC")
	$Margin/VBox/Buttons/ToggleLanguage.text = LocalizationManager.translate(&"DEMO_TOGGLE_LANGUAGE")
	$Margin/VBox/Buttons/TogglePause.text = LocalizationManager.translate(&"DEMO_TOGGLE_PAUSE")
	$Margin/VBox/Buttons/OpenModal.text = LocalizationManager.translate(&"DEMO_OPEN_MODAL")
	$Margin/VBox/Buttons/SendEvent.text = LocalizationManager.translate(&"DEMO_EVENT")


func _refresh_status() -> void:
	_status.text = "%s: %s" % [
		LocalizationManager.translate(&"DEMO_STATUS"),
		JSON.stringify(App.get_status()),
	]


func _on_health_changed(current_health: float, max_health: float) -> void:
	_health_label.text = "%s: %.0f / %.0f" % [
		LocalizationManager.translate(&"DEMO_HEALTH"),
		current_health,
		max_health,
	]


func _on_open_secondary() -> void:
	await SceneManager.change_scene_async(ProjectPaths.DEMO_SECONDARY_SCENE)


func _on_reload() -> void:
	await SceneManager.reload_current_scene()


func _on_save() -> void:
	var data: Dictionary = SaveManager.collect_scene_data(self)
	data["demo"] = {"note": "architecture_check"}
	SaveManager.save_slot(0, data)
	_refresh_status()


func _on_load() -> void:
	var data: Dictionary = SaveManager.load_slot(0)
	if data.is_empty():
		_log_label.text = "Слот 0 пуст или повреждён"
		return
	SaveManager.apply_scene_data(data, self)
	_refresh_status()


func _on_damage() -> void:
	_entity.call("apply_damage", 25.0)


func _on_heal() -> void:
	var health: HealthComponent = _entity.get_node("HealthComponent")
	health.heal(25.0)


func _on_play_sfx() -> void:
	AudioManager.play_sfx(_sfx_stream)


func _on_toggle_music() -> void:
	if AudioManager.is_music_playing():
		await AudioManager.stop_music(0.05)
	else:
		await AudioManager.play_music(_music_stream, 0.05)
	_refresh_status()


func _on_toggle_language() -> void:
	var next_locale: String = "en" if LocalizationManager.get_locale().begins_with("ru") else "ru"
	LocalizationManager.set_locale(next_locale)


func _on_toggle_pause() -> void:
	App.toggle_pause()
	_refresh_status()


func _on_open_modal() -> void:
	UIManager.push_modal(&"demo_modal")


func _on_send_event() -> void:
	EventBus.emit_custom(&"demo_ping", {"source": "demo_main"})


func _on_language_changed(_locale: String) -> void:
	_refresh_texts()
	var health: HealthComponent = _entity.get_node("HealthComponent")
	_on_health_changed(health.current_health, health.max_health)
	_refresh_status()


func _on_app_state_changed(_previous: int, _current: int) -> void:
	_refresh_status()


func _on_custom_event(event_name: StringName, _payload: Variant) -> void:
	if event_name == &"demo_ping":
		_log_label.text = LocalizationManager.translate(&"DEMO_EVENT_RECEIVED")
