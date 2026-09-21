class_name LogChromeAnimator
extends RefCounted
## Scale + warm modulate hover for the Log chrome toggle button.


const HOVER_SCALE: float = 1.08
const HOVER_DURATION: float = 0.16
const HOVER_MODULATE: Color = Color(1.15, 1.08, 0.92, 1.0)

var _host: Node
var _chrome: Control
var _tween: Tween


func _init(host: Node, chrome: Control) -> void:
	_host = host
	_chrome = chrome


func bind() -> void:
	if _chrome == null:
		push_error("LogChromeAnimator.bind: chrome is null")
		return
	_chrome.mouse_filter = Control.MOUSE_FILTER_STOP
	if not _chrome.resized.is_connected(_update_pivot):
		_chrome.resized.connect(_update_pivot)
	_update_pivot()
	if not _chrome.mouse_entered.is_connected(_on_hover_entered):
		_chrome.mouse_entered.connect(_on_hover_entered)
	if not _chrome.mouse_exited.is_connected(_on_hover_exited):
		_chrome.mouse_exited.connect(_on_hover_exited)


func stop() -> void:
	_stop()
	if _chrome == null:
		return
	_chrome.scale = Vector2.ONE
	_chrome.modulate = Color.WHITE


func _update_pivot() -> void:
	if _chrome == null:
		return
	_chrome.pivot_offset = _chrome.size * 0.5


func _on_hover_entered() -> void:
	play_hover(true)


func _on_hover_exited() -> void:
	play_hover(false)


func play_hover(hovered: bool) -> void:
	if _chrome == null or _host == null:
		return
	_stop()
	var target_scale: Vector2 = Vector2.ONE * (HOVER_SCALE if hovered else 1.0)
	var target_modulate: Color = HOVER_MODULATE if hovered else Color.WHITE
	_tween = _host.create_tween()
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(_chrome, NodePath("scale"), target_scale, HOVER_DURATION)
	_tween.tween_property(_chrome, NodePath("modulate"), target_modulate, HOVER_DURATION)


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
