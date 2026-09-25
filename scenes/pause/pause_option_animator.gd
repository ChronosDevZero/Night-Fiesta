class_name PauseOptionAnimator
extends RefCounted
## Scale + warm modulate for pause options (selected or hovered).


const HOVER_SCALE: float = 1.08
const HOVER_DURATION: float = 0.16
const HOVER_MODULATE: Color = Color(1.45, 0.72, 0.58, 1.0)

var _host: Node
var _tweens: Dictionary = {} # Control → Tween


func _init(host: Node) -> void:
	_host = host


func set_highlighted(control: Control, highlighted: bool) -> void:
	if control == null or _host == null:
		return
	_stop_for(control)
	# Recompute after layout; zero size → pivot (0,0) and scale looks shifted.
	if control.size.x > 0.0 and control.size.y > 0.0:
		control.pivot_offset = control.size * 0.5
	var target_scale: Vector2 = Vector2.ONE * (HOVER_SCALE if highlighted else 1.0)
	var target_modulate: Color = HOVER_MODULATE if highlighted else Color.WHITE
	var tween: Tween = _host.create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(control, NodePath("scale"), target_scale, HOVER_DURATION)
	tween.tween_property(control, NodePath("modulate"), target_modulate, HOVER_DURATION)
	_tweens[control] = tween


func snap_idle(control: Control) -> void:
	if control == null:
		return
	_stop_for(control)
	control.scale = Vector2.ONE
	control.modulate = Color.WHITE


func stop_all() -> void:
	for control: Control in _tweens.keys():
		_stop_for(control)
		if is_instance_valid(control):
			control.scale = Vector2.ONE
			control.modulate = Color.WHITE
	_tweens.clear()


func _stop_for(control: Control) -> void:
	if not _tweens.has(control):
		return
	var tween: Tween = _tweens[control] as Tween
	_tweens.erase(control)
	if tween != null and tween.is_valid():
		tween.kill()
