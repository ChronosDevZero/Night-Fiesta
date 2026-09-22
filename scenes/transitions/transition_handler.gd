class_name TransitionHandler
extends CanvasLayer

signal transition_finished(id: Enums.TransitionId)

const LAYER_ORDER: int = 100

@onready var _transition_nodes: TransitionNodes = $TransitionNodes

var _executor: TransitionExecutor
var _busy: bool = false


func _ready() -> void:
	layer = LAYER_ORDER
	_executor = TransitionExecutor.new(self, _transition_nodes)


func start_transition(id: Enums.TransitionId, duration: float = -1.0) -> void:
	if _busy:
		push_error("TransitionHandler.start_transition: already running; ignoring.")
		return
	if id == Enums.TransitionId.NONE:
		push_error("TransitionHandler.start_transition: id is NONE.")
		return

	_busy = true
	var played: bool = await _executor.play(id, duration)
	_busy = false
	if played:
		transition_finished.emit(id)


func stop() -> void:
	if _executor != null:
		_executor.stop()
	_busy = false


func set_covered(covered: bool) -> void:
	_transition_nodes.set_covered(covered)
