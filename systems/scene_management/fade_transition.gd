class_name FadeTransition
extends CanvasLayer
## Простой переход затемнением.
##
## SceneManager вызывает [method play_out] перед сменой сцены и [method play_in] после неё.
## Свой переход можно подставить через [method SceneManager.set_transition].

const DEFAULT_DURATION_SEC: float = 0.2

var _rect: ColorRect
var _duration_sec: float = DEFAULT_DURATION_SEC


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color.BLACK
	_rect.modulate.a = 0.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


## Закрывает экран перед заменой сцены.
func play_out() -> void:
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween: Tween = create_tween()
	tween.tween_property(_rect, "modulate:a", 1.0, _duration_sec)
	await tween.finished


## Открывает экран после замены сцены.
func play_in() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_rect, "modulate:a", 0.0, _duration_sec)
	await tween.finished
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Мгновенно скрывает переход. Нужен при ошибке загрузки.
func reset() -> void:
	_rect.modulate.a = 0.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
