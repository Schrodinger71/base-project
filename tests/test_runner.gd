extends Node
## Минимальный прогон проверок базовых систем без игровой механики.

var _failed: int = 0
var _passed: int = 0
var _custom_received: bool = false


func _ready() -> void:
	# Смена сцены уничтожает current_scene, поэтому раннер живёт отдельно от текущей сцены.
	await get_tree().process_frame
	reparent(get_tree().root)
	var host := Node.new()
	host.name = "TestCurrentScene"
	get_tree().root.add_child(host)
	get_tree().current_scene = host
	await _run_all()
	print("TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_all() -> void:
	_check("autoload_log", Log.is_initialized())
	_check("autoload_event_bus", EventBus.is_initialized())
	_check("autoload_settings", SettingsManager.is_initialized())
	_check("autoload_localization", LocalizationManager.is_initialized())
	_check("autoload_input", InputManager.is_initialized())
	_check("autoload_audio", AudioManager.is_initialized())
	_check("autoload_save", SaveManager.is_initialized())
	_check("autoload_scene", SceneManager.is_initialized())
	_check("autoload_ui", UIManager.is_initialized())
	_check("app_ready", App.is_ready())

	await _test_event_bus()
	_test_settings()
	_test_save_and_load()
	_test_corrupted_save()
	await _test_audio()
	_test_input_rebind()
	_test_localization()
	await _test_ui()
	await _test_scene_switch()


func _test_event_bus() -> void:
	_custom_received = false
	EventBus.subscribe_custom(_on_custom_event)
	EventBus.emit_custom(&"test_ping", {"ok": true})
	_check("event_bus_custom", _custom_received)
	EventBus.unsubscribe_custom(_on_custom_event)
	_custom_received = false
	EventBus.emit_custom(&"test_ping", {"ok": true})
	_check("event_bus_unsubscribe", not _custom_received)


func _test_settings() -> void:
	SettingsManager.set_value(SettingsManager.SECTION_AUDIO, SettingsManager.KEY_MASTER_VOLUME, 0.5, true)
	SettingsManager.set_custom_value("architecture_test", "ok", true)
	var reloaded: bool = SettingsManager.load_settings()
	_check("settings_reload", reloaded)
	_check(
		"settings_master_volume",
		is_equal_approx(float(SettingsManager.get_value(SettingsManager.SECTION_AUDIO, SettingsManager.KEY_MASTER_VOLUME)), 0.5)
	)
	_check("settings_custom", str(SettingsManager.get_custom_value("architecture_test")) == "ok")
	SettingsManager.set_value(SettingsManager.SECTION_AUDIO, SettingsManager.KEY_MASTER_VOLUME, 1.0, true)


func _test_save_and_load() -> void:
	SaveManager.delete_slot(0)
	var payload: Dictionary = {"objects": {}, "demo": {"value": 42}}
	_check("save_slot", SaveManager.save_slot(0, payload))
	_check("save_has_slot", SaveManager.has_slot(0))
	var loaded: Dictionary = SaveManager.load_slot(0)
	_check("load_slot", int(loaded.get("demo", {}).get("value", 0)) == 42)


func _test_corrupted_save() -> void:
	var path: String = "user://saves/slot_1.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ broken json")
	file.close()
	var loaded: Dictionary = SaveManager.load_slot(1)
	_check("corrupted_save_handled", loaded.is_empty())
	SaveManager.delete_slot(1)


func _test_audio() -> void:
	var tone: AudioStreamWAV = AudioToneFactory.create_sine_tone(440.0, 0.05)
	AudioManager.play_sfx(tone)
	AudioManager.set_bus_volume(AudioManager.BUS_SFX, 0.7)
	_check("audio_sfx_volume", is_equal_approx(AudioManager.get_bus_volume(AudioManager.BUS_SFX), 0.7))
	AudioManager.set_bus_volume(AudioManager.BUS_SFX, 1.0)
	await AudioManager.play_music(tone, 0.0)
	_check("audio_music_playing", AudioManager.is_music_playing())
	await AudioManager.stop_music(0.0)
	_check("audio_music_stopped", not AudioManager.is_music_playing())


func _test_input_rebind() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_P
	_check("input_rebind", InputManager.rebind_action(InputManager.ACTION_PAUSE, event))
	var found_p: bool = false
	for action_event: InputEvent in InputManager.get_action_events(InputManager.ACTION_PAUSE):
		if action_event is InputEventKey and (action_event as InputEventKey).physical_keycode == KEY_P:
			found_p = true
	_check("input_rebind_applied", found_p)
	InputManager.reset_bindings()


func _test_localization() -> void:
	var original: String = LocalizationManager.get_locale()
	_check("locale_set_en", LocalizationManager.set_locale("en"))
	_check("locale_is_en", LocalizationManager.get_locale().begins_with("en"))
	_check("locale_set_ru", LocalizationManager.set_locale("ru"))
	_check("locale_translate", LocalizationManager.translate(&"BOOT_INIT") != "")
	LocalizationManager.set_locale(original)


func _test_ui() -> void:
	var screen := UIScreen.new()
	screen.screen_id = &"test_screen"
	screen.name = "TestScreen"
	UIManager.register_screen(screen)
	_check("ui_open", UIManager.open_screen(&"test_screen"))
	_check("ui_is_open", screen.is_open())
	_check("ui_close", UIManager.close_screen(&"test_screen"))
	_check("ui_is_closed", not screen.is_open())

	var modal := UIScreen.new()
	modal.screen_id = &"test_modal"
	modal.is_modal = true
	UIManager.register_screen(modal)
	_check("ui_modal_push", UIManager.push_modal(&"test_modal"))
	_check("ui_modal_pop", UIManager.pop_modal())
	UIManager.unregister_screen(&"test_screen")
	UIManager.unregister_screen(&"test_modal")


func _test_scene_switch() -> void:
	SceneManager.set_transition_enabled(false)
	var loaded_secondary: bool = await SceneManager.change_scene_async(ProjectPaths.DEMO_SECONDARY_SCENE)
	_check("scene_switch_secondary", loaded_secondary)
	_check("scene_path_secondary", SceneManager.get_current_scene_path() == ProjectPaths.DEMO_SECONDARY_SCENE)
	var loaded_main: bool = await SceneManager.change_scene_async(ProjectPaths.DEMO_MAIN_SCENE)
	_check("scene_switch_main", loaded_main)
	_check("scene_path_main", SceneManager.get_current_scene_path() == ProjectPaths.DEMO_MAIN_SCENE)
	_check("ui_modal_after_scene_switch", UIManager.get_status()["registered"].has(&"demo_modal"))
	var missing: bool = await SceneManager.change_scene_async("res://scenes/development/missing.tscn")
	_check("scene_missing_handled", not missing)


func _on_custom_event(event_name: StringName, payload: Variant) -> void:
	if event_name == &"test_ping" and typeof(payload) == TYPE_DICTIONARY and bool(payload.get("ok", false)):
		_custom_received = true


func _check(test_name: String, condition: bool) -> void:
	if condition:
		_passed += 1
		print("TEST_PASS %s" % test_name)
	else:
		_failed += 1
		printerr("TEST_FAIL %s" % test_name)
