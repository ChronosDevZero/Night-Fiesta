class_name TransitionHandler
extends CanvasLayer
## Shell-lifetime fade wipe (CanvasLayer 100). Registers as RefObjectName.TRANSITION_HANDLER.
## Not spawned per scene — permanent under Shell.


signal transition_finished(id: Enums.TransitionId)

const LAYER_ORDER: int = 100

@onready var _transition_nodes: TransitionNodes = $TransitionNodes

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _executor: TransitionExecutor
var _busy: bool = false
var _active_job: CancellationToken = null
## Bumped on abort so a superseded [method start_transition] await won't clear gate/busy.
var _transition_generation: int = 0
var _input_service: InputService
var _gate_pushed: bool = false


func _ready() -> void:
	layer = LAYER_ORDER
	_executor = TransitionExecutor.new(self, _transition_nodes)
	_input_service = ServicesManager.get_service(Enums.ServiceType.INPUT) as InputService
	_ref.setup(self, Enums.RefObjectName.TRANSITION_HANDLER)
	_ref.register_ref()
	# Boot covered so the first [transition] fade_from_black has somewhere to leave.
	set_covered(true)
	# Self-root only — ignore scene-token binds (shell-owned).
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_pop_transition_gate()
	_ref.unregister_ref()


## Shell-owned: scene tokens are ignored so hop/despawn cannot free this handler.
func bind_object_token(parent_token: CancellationToken = null) -> void:
	if parent_token != null:
		push_warning("TransitionHandler: ignoring scene token bind (shell-owned)")
		return
	_cancelable.ensure_bound(_on_cancelled)


func _on_cancelled() -> void:
	# Stop in-flight fade only — stay alive and registered for the app lifetime.
	stop()


func is_busy() -> bool:
	return _busy


func start_transition(id: Enums.TransitionId, duration: float = -1.0) -> void:
	if id == Enums.TransitionId.NONE:
		push_error("TransitionHandler.start_transition: id is NONE.")
		return

	# Replace in-flight wipe instead of ignoring (menu hop / stacked fades).
	_abort_in_flight()
	_busy = true
	_push_transition_gate()
	var generation: int = _transition_generation
	_active_job = _cancelable.create_linked_token()
	var played: bool = await _executor.play(id, duration, _active_job)
	if generation != _transition_generation:
		return
	_active_job = null
	_pop_transition_gate()
	_busy = false
	if played:
		transition_finished.emit(id)


## Full-screen color flash. No input gate / no fade SFX. Safe without [wait].
func flash(color: Color, peak_a: float, in_sec: float, out_sec: float) -> void:
	if _executor == null:
		return
	_executor.start_flash(color, peak_a, in_sec, out_sec)
	await _executor.wait_flash()


func stop() -> void:
	_abort_in_flight()
	_pop_transition_gate()
	_busy = false


## Cancel the current job + kill tweens. Leaves input gate alone (caller may replace or stop).
func _abort_in_flight() -> void:
	_transition_generation += 1
	if _active_job != null:
		_active_job.cancel()
		_active_job = null
	if _executor != null:
		_executor.stop()


func set_covered(covered: bool) -> void:
	if _transition_nodes == null:
		_transition_nodes = get_node_or_null("TransitionNodes") as TransitionNodes
	if _transition_nodes != null:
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
