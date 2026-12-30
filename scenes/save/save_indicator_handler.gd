class_name SaveIndicatorHandler
extends CanvasLayer
## Top-right save feedback: two full spins + opacity pulse, then hide.
## Restart from the beginning if another save is requested mid-animation.


const LAYER_ORDER: int = 105
const SPIN_DURATION_SEC: float = 1.4
const SPIN_TURNS: float = 2.0
const PULSE_COUNT: float = 2.0
const PULSE_MIN: float = 0.2
const PULSE_MAX: float = 1.0

@onready var _icon: TextureRect = %Icon

var _tween: Tween
var _coordinator: SaveCoordinator


func _ready() -> void:
	layer = LAYER_ORDER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.pivot_offset = _icon.size * 0.5
	hide()


func _exit_tree() -> void:
	_unbind_coordinator()
	_kill_tween()


func bind_save_coordinator(coordinator: SaveCoordinator) -> void:
	_unbind_coordinator()
	_coordinator = coordinator
	if _coordinator == null:
		push_error("SaveIndicatorHandler.bind_save_coordinator: coordinator is null")
		return
	_coordinator.save_started.connect(_on_save_started)


func play_feedback() -> void:
	_kill_tween()
	show()
	_icon.pivot_offset = _icon.size * 0.5
	_icon.rotation = 0.0
	_icon.modulate.a = PULSE_MIN
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_icon, "rotation", TAU * SPIN_TURNS, SPIN_DURATION_SEC).set_trans(
		Tween.TRANS_LINEAR
	)
	_tween.tween_method(_set_pulse_alpha, 0.0, 1.0, SPIN_DURATION_SEC)
	_tween.finished.connect(_on_feedback_finished, CONNECT_ONE_SHOT)


func _on_save_started() -> void:
	play_feedback()


func _set_pulse_alpha(t: float) -> void:
	# Two full min→max→min cycles over the spin duration, starting at PULSE_MIN.
	var wave: float = (1.0 - cos(t * TAU * PULSE_COUNT)) * 0.5
	_icon.modulate.a = lerpf(PULSE_MIN, PULSE_MAX, wave)


func _on_feedback_finished() -> void:
	_tween = null
	_icon.rotation = 0.0
	_icon.modulate.a = PULSE_MIN
	hide()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _unbind_coordinator() -> void:
	if _coordinator != null and _coordinator.save_started.is_connected(_on_save_started):
		_coordinator.save_started.disconnect(_on_save_started)
	_coordinator = null
