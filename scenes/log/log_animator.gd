class_name LogAnimator
extends RefCounted
## Slides the log panel and soft veil. Balloon push is wired elsewhere.


const DURATION: float = 0.35

var _panel: Control
var _veil: CanvasItem
var _host: Node
var _tween: Tween


func _init(host: Node, panel: Control, veil: CanvasItem) -> void:
	_host = host
	_panel = panel
	_veil = veil


func play_in(viewport_height: float) -> void:
	_stop()
	var start_from_hidden: bool = not _panel.visible
	_panel.visible = true
	_veil.visible = true
	if start_from_hidden:
		_panel.position.y = -viewport_height
		_veil.modulate.a = 0.0
	_tween = TransitionTweenFactory.create(
		_host,
		_panel,
		{"position:y": 0.0},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_OUT,
	)
	_tween.tween_property(_veil, NodePath("modulate:a"), 0.45, DURATION)
	await _wait_tween()

func play_out(viewport_height: float) -> void:
	_stop()
	_panel.visible = true
	_veil.visible = true
	_tween = TransitionTweenFactory.create(
		_host,
		_panel,
		{"position:y": -viewport_height},
		DURATION,
		Tween.TRANS_CUBIC,
		Tween.EASE_IN,
	)
	_tween.tween_property(_veil, NodePath("modulate:a"), 0.0, DURATION)
	var completed: bool = await _wait_tween()
	if completed:
		_panel.visible = false
		_veil.visible = false

func stop() -> void:
	_stop()

func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

func is_tweening() -> bool:
	return _tween != null and _tween.is_valid()

## Returns false if the tween was killed mid-flight.
func _wait_tween() -> bool:
	var tracked: Tween = _tween
	if tracked == null:
		return false
	var finished_naturally: Array[bool] = [false]
	tracked.finished.connect(
		func() -> void: finished_naturally[0] = true,
		CONNECT_ONE_SHOT,
	)
	while tracked.is_valid() and not finished_naturally[0]:
		await _host.get_tree().process_frame
	if finished_naturally[0] and _tween == tracked:
		_tween = null
		return true
	return false
