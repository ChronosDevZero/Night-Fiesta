class_name TransitionHandler
extends CanvasLayer

signal transition_finished(id: Enums.TransitionId)

const LAYER_ORDER: int = 100

@onready var _transition_nodes: TransitionNodes = $TransitionNodes

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _executor: TransitionExecutor
var _busy: bool = false
var _input_service: InputService
var _gate_pushed: bool = false


func _ready() -> void:
	layer = LAYER_ORDER
	_executor = TransitionExecutor.new(self, _transition_nodes)
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	_ref.setup(self, Enums.RefObjectName.TRANSITION_HANDLER)
	_ref.register_ref()
	# Novel/Spawner bind before _ready; standalone → self-root.
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_pop_transition_gate()
	_ref.unregister_ref()


## Optional parent lifetime. Null → self-root (standalone).
func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	stop()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func is_busy() -> bool:
	return _busy


func start_transition(id: Enums.TransitionId, duration: float = -1.0) -> void:
	if _busy:
		push_error("TransitionHandler.start_transition: already running; ignoring.")
		return
	if id == Enums.TransitionId.NONE:
		push_error("TransitionHandler.start_transition: id is NONE.")
		return

	_busy = true
	_push_transition_gate()
	var job_token: CancellationToken = _cancelable.create_linked_token()
	var played: bool = await _executor.play(id, duration, job_token)
	_pop_transition_gate()
	_busy = false
	if played:
		transition_finished.emit(id)


func stop() -> void:
	if _executor != null:
		_executor.stop()
	_pop_transition_gate()
	_busy = false


func set_covered(covered: bool) -> void:
	_transition_nodes.set_covered(covered)


func _push_transition_gate() -> void:
	if _gate_pushed or _input_service == null:
		return
	var keep: Array[GateRegistrar] = []
	var god_reg: GateRegistrar = _input_service.get_registrar(&"god_mode")
	if god_reg != null:
		keep.append(god_reg)
	_input_service.block_all_except(keep)
	_gate_pushed = true


func _pop_transition_gate() -> void:
	if not _gate_pushed or _input_service == null:
		_gate_pushed = false
		return
	_input_service.restore_blocked()
	_gate_pushed = false
