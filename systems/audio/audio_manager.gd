extends Node
## Управление музыкой, звуковыми эффектами и громкостью шин Audio Bus.
##
## Система не зависит от конкретных аудиофайлов: потоки передаются снаружи.

const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"

const SFX_PLAYER_COUNT: int = 8
const DEFAULT_FADE_SEC: float = 0.25

var _initialized: bool = false
var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_index: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_create_players()
	EventBus.settings_changed.connect(_on_settings_changed)
	_apply_volumes_from_settings()
	_initialized = true
	Log.info("AudioManager готов", "AudioManager")


## Воспроизводит музыкальный трек. Предыдущий трек останавливается.
func play_music(stream: AudioStream, fade_sec: float = DEFAULT_FADE_SEC) -> void:
	if stream == null:
		Log.warning("Попытка воспроизвести пустой музыкальный поток", "AudioManager")
		return
	if _music_player.playing and fade_sec > 0.0:
		await _fade_music(0.0, fade_sec)
	_music_player.stream = stream
	_music_player.volume_db = 0.0
	_music_player.play()


## Останавливает текущую музыку.
func stop_music(fade_sec: float = DEFAULT_FADE_SEC) -> void:
	if not _music_player.playing:
		return
	if fade_sec > 0.0:
		await _fade_music(0.0, fade_sec)
	_music_player.stop()
	_music_player.stream = null


## Воспроизводит звуковой эффект на свободном проигрывателе.
func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		Log.warning("Попытка воспроизвести пустой звуковой эффект", "AudioManager")
		return
	var player: AudioStreamPlayer = _sfx_players[_next_sfx_index]
	_next_sfx_index = (_next_sfx_index + 1) % _sfx_players.size()
	player.stream = stream
	player.play()


## Устанавливает громкость шины в линейном диапазоне 0..1.
func set_bus_volume(bus_name: StringName, linear_volume: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		Log.warning("Аудиошина не найдена: %s" % bus_name, "AudioManager")
		return
	var clamped: float = clampf(linear_volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(clamped, 0.0001)))
	AudioServer.set_bus_mute(bus_index, clamped <= 0.0)


## Возвращает линейную громкость шины.
func get_bus_volume(bus_name: StringName) -> float:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return 0.0
	if AudioServer.is_bus_mute(bus_index):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(bus_index))


## Проверяет, играет ли музыка.
func is_music_playing() -> bool:
	return _music_player != null and _music_player.playing


## Возвращает признак готовности менеджера.
func is_initialized() -> bool:
	return _initialized


## Возвращает краткое состояние звука для диагностики.
func get_status() -> Dictionary:
	return {
		"initialized": _initialized,
		"music_playing": is_music_playing(),
		"master_volume": get_bus_volume(BUS_MASTER),
		"music_volume": get_bus_volume(BUS_MUSIC),
		"sfx_volume": get_bus_volume(BUS_SFX),
	}


func _ensure_buses() -> void:
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)


func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, BUS_MASTER)


func _create_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = BUS_MUSIC
	add_child(_music_player)

	for i: int in SFX_PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer%d" % i
		player.bus = BUS_SFX
		add_child(player)
		_sfx_players.append(player)


func _apply_volumes_from_settings() -> void:
	set_bus_volume(BUS_MASTER, float(SettingsManager.get_value(
		SettingsManager.SECTION_AUDIO, SettingsManager.KEY_MASTER_VOLUME, 1.0
	)))
	set_bus_volume(BUS_MUSIC, float(SettingsManager.get_value(
		SettingsManager.SECTION_AUDIO, SettingsManager.KEY_MUSIC_VOLUME, 1.0
	)))
	set_bus_volume(BUS_SFX, float(SettingsManager.get_value(
		SettingsManager.SECTION_AUDIO, SettingsManager.KEY_SFX_VOLUME, 1.0
	)))


func _on_settings_changed(section: String, _key: String, _value: Variant) -> void:
	if section == SettingsManager.SECTION_AUDIO or section.is_empty():
		_apply_volumes_from_settings()


func _fade_music(target_linear: float, duration_sec: float) -> void:
	var start_db: float = _music_player.volume_db
	var target_db: float = linear_to_db(maxf(target_linear, 0.0001))
	var tween: Tween = create_tween()
	tween.tween_property(_music_player, "volume_db", target_db, duration_sec)
	await tween.finished
	_music_player.volume_db = start_db if target_linear > 0.0 else target_db
