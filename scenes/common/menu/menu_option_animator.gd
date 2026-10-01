class_name MenuOptionAnimator
extends RefCounted
## Scale + modulate pulse for menu / settings options (selected or hovered).


## Main menu mint lift.
const MAIN_MENU_HOVER_SCALE: float = 1.06
const MAIN_MENU_HOVER_DURATION: float = 0.14
const MAIN_MENU_HOVER_MODULATE: Color = Color(0.72, 1.18, 0.95, 1.0)

## Pause / settings warm rose (via [member UiPalette.HOVER_MODULATE]).
const PAUSE_HOVER_SCALE: float = 1.08
const PAUSE_HOVER_DURATION: float = 0.16

var hover_scale: float = PAUSE_HOVER_SCALE
var hover_duration: float = PAUSE_HOVER_DURATION
var hover_modulate: Color = UiPalette.HOVER_MODULATE

var _host: Node
var _tweens: Dictionary = {} # Control → Tween


func _init(
	host: Node,
	p_hover_scale: float = PAUSE_HOVER_SCALE,
	p_hover_duration: float = PAUSE_HOVER_DURATION,
	p_hover_modulate: Color = UiPalette.HOVER_MODULATE,
) -> void:
	_host = host
	hover_scale = p_hover_scale
	hover_duration = p_hover_duration
	hover_modulate = p_hover_modulate


static func for_main_menu(host: Node) -> MenuOptionAnimator:
	return MenuOptionAnimator.new(
		host,
		MAIN_MENU_HOVER_SCALE,
		MAIN_MENU_HOVER_DURATION,
		MAIN_MENU_HOVER_MODULATE,
	)


static func for_pause(host: Node) -> MenuOptionAnimator:
	return MenuOptionAnimator.new(
		host,
		PAUSE_HOVER_SCALE,
		PAUSE_HOVER_DURATION,
		UiPalette.HOVER_MODULATE,
	)


func set_highlighted(control: Control, highlighted: bool) -> void:
	if control == null or _host == null:
		return
	_stop_for(control)
	# Recompute after layout; zero size → pivot (0,0) and scale looks shifted.
	if control.size.x <= 0.0 or control.size.y <= 0.0:
		control.scale = Vector2.ONE
		control.modulate = Color.WHITE
		if highlighted and _host.is_inside_tree():
			_host.get_tree().process_frame.connect(
				func() -> void:
					if is_instance_valid(control):
						set_highlighted(control, true),
				CONNECT_ONE_SHOT,
			)
		return
	control.pivot_offset = control.size * 0.5
	var target_scale: Vector2 = Vector2.ONE * (hover_scale if highlighted else 1.0)
	var target_modulate: Color = hover_modulate if highlighted else Color.WHITE
	var tween: Tween = _host.create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(control, NodePath("scale"), target_scale, hover_duration)
	tween.tween_property(control, NodePath("modulate"), target_modulate, hover_duration)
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
