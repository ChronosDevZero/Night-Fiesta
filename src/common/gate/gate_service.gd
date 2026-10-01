class_name GateService
extends IService
## Base for coordinators ([IInputService]) that own
## [GateRegistrar] tokens and register them with a [GateManager] autoload.


var _consumers: Dictionary[StringName, GateRegistrar] = {}
## registrar_id → was_blocked stacks, captured by [method block_all_except].
var _block_snapshot_stack: Array[Dictionary] = []


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.NONE

func _service_name() -> String:
	return "GateService"

func _gate_manager() -> GateManager:
	push_error("%s._gate_manager: override in subclass" % _service_name())
	return null


func register_with_gate(registrar: GateRegistrar) -> void:
	if registrar == null:
		return
	if not _consumers.has(registrar.registrar_id):
		push_error(
			"%s.register_with_gate: registrar '%s' is not owned by this service"
			% [_service_name(), registrar.registrar_id]
		)
		return
	var gate: GateManager = _gate_manager()
	if gate == null:
		return
	gate.register(registrar)


func teardown() -> void:
	reset()

func reset() -> void:
	_block_snapshot_stack.clear()
	unregister_all_consumers()
	var gate: GateManager = _gate_manager()
	if gate != null:
		gate.reset()

func unregister_all_consumers() -> void:
	var registrars: Array[GateRegistrar] = []
	for registrar: GateRegistrar in _consumers.values():
		registrars.append(registrar)
	for registrar: GateRegistrar in registrars:
		unregister_consumer(registrar)

func unregister_consumer(registrar: GateRegistrar) -> void:
	if registrar == null:
		return
	if not _consumers.has(registrar.registrar_id):
		return
	var gate: GateManager = _gate_manager()
	if gate != null:
		gate.unregister(registrar)
	_consumers.erase(registrar.registrar_id)


func set_registrar_blocked(registrar: GateRegistrar, blocked: bool) -> void:
	var gate: GateManager = _gate_manager()
	if gate == null:
		return
	gate.set_registrar_blocked(registrar, blocked)

## Push a block layer: everyone blocked except [param keep] (may be empty).
func block_all_except(keep: Array[GateRegistrar] = []) -> void:
	var keep_ids: Dictionary[StringName, bool] = {}
	for registrar: GateRegistrar in keep:
		if registrar == null:
			continue
		keep_ids[registrar.registrar_id] = true
	var snapshot: Dictionary[StringName, bool] = {}
	for registrar: GateRegistrar in _consumers.values():
		snapshot[registrar.registrar_id] = registrar.is_blocked
		set_registrar_blocked(registrar, not keep_ids.has(registrar.registrar_id))
	_block_snapshot_stack.push_back(snapshot)

## Pop the latest [method block_all_except] layer.
func restore_blocked() -> void:
	if _block_snapshot_stack.is_empty():
		return
	var snapshot: Dictionary = _block_snapshot_stack.pop_back()
	for registrar: GateRegistrar in _consumers.values():
		if snapshot.has(registrar.registrar_id):
			set_registrar_blocked(registrar, bool(snapshot[registrar.registrar_id]))


## Pop every [method block_all_except] layer (return-to-menu / hop teardown).
func clear_block_layers() -> void:
	while not _block_snapshot_stack.is_empty():
		restore_blocked()


func get_registrar(registrar_id: StringName) -> GateRegistrar:
	return _consumers.get(registrar_id, null) as GateRegistrar


func _validate_new_consumer(registrar_id: StringName) -> bool:
	if registrar_id.is_empty():
		push_error("%s.register_consumer: registrar_id is empty" % _service_name())
		return false
	if _consumers.has(registrar_id):
		push_error(
			"%s.register_consumer: duplicate registrar_id '%s'"
			% [_service_name(), registrar_id]
		)
		return false
	var gate: GateManager = _gate_manager()
	if gate != null and gate.get_registrar(registrar_id) != null:
		push_error(
			"%s.register_consumer: gate already has '%s'"
			% [_service_name(), registrar_id]
		)
		return false
	return true

func _track_registrar(registrar: GateRegistrar) -> void:
	_consumers[registrar.registrar_id] = registrar
