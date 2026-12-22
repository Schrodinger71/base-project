class_name AudioToneFactory
extends RefCounted
## Создаёт короткий тон без внешних аудиофайлов.
##
## Нужен для демонстрации и проверок AudioManager в базовом проекте.

const DEFAULT_MIX_RATE: int = 22050
const DEFAULT_AMPLITUDE: float = 0.25


## Возвращает монофонический AudioStreamWAV с синусоидальным тоном.
static func create_sine_tone(
	frequency_hz: float = 440.0,
	duration_sec: float = 0.2,
	mix_rate: int = DEFAULT_MIX_RATE,
	amplitude: float = DEFAULT_AMPLITUDE
) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false

	var sample_count: int = maxi(1, int(duration_sec * float(mix_rate)))
	var data := PackedByteArray()
	data.resize(sample_count * 2)

	for i: int in sample_count:
		var t: float = float(i) / float(mix_rate)
		var sample: float = sin(TAU * frequency_hz * t) * amplitude
		var pcm: int = clampi(int(sample * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, pcm)

	stream.data = data
	return stream
