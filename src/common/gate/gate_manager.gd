class_name GateManager
extends Node
## Shared registrar registry for input gate autoloads.


var _registrars: Dictionary = {}  # StringName → GateRegistrar
var _registrar_order: Array[StringName] = []
## Registrar id → { action_id → [GateAction] } for [member GateAction.run_in_physics] true.
## Inner map: action_id → [GateAction] (nested typed dicts unsupported).
var _physics_actions: Dictionary = {}
## Registrar id → { action_id → [GateAction] } for [member GateAction.run_in_physics] false.
var _process_actions: Dictionary = {}


func register(registrar: GateRegistrar) -> void:
	if registrar == null:
		return
	if registrar.registrar_id.is_empty():
		push_error("%s.register: registrar_id is empty" % _gate_manager_name())
		return
	if _registrars.has(registrar.registrar_id):
		push_error(
			"%s.register: duplicate registrar_id '%s'"
			% [_gate_manager_name(), registrar.registrar_id]
		)
		return
	_registrars[registrar.registrar_id] = registrar
	_registrar_order.append(registrar.registrar_id)
	_cache_registrar_phases(registrar)

func _gate_manager_name() -> StringName:
	return &"GateManager"

func _cache_registrar_phases(registrar: GateRegistrar) -> void:
	var registrar_id: StringName = registrar.registrar_id
	var physics: Dictionary = {}
	var process: Dictionary = {}
	for action_id: StringName in registrar.actions:
		var action: GateAction = registrar.actions[action_id] as GateAction
		if action == null:
			continue
		if action.run_in_physics:
			physics[action_id] = action
		else:
			process[action_id] = action
	if physics.is_empty():
		_physics_actions.erase(registrar_id)
	else:
		_physics_actions[registrar_id] = physics
	if process.is_empty():
		_process_actions.erase(registrar_id)
	else:
		_process_actions[registrar_id] = process


func unregister(registrar: GateRegistrar) -> void:
	if registrar == null:
		return
	if not _registrars.has(registrar.registrar_id):
		return
	_remove_registrar_phases(registrar.registrar_id)
	_registrar_order.erase(registrar.registrar_id)
	_registrars.erase(registrar.registrar_id)
	registrar.clear_actions()

func _remove_registrar_phases(registrar_id: StringName) -> void:
	_physics_actions.erase(registrar_id)
	_process_actions.erase(registrar_id)


func get_registrar(registrar_id: StringName) -> GateRegistrar:
	return _registrars.get(registrar_id, null) as GateRegistrar

func get_registrar_count() -> int:
	return _registrars.size()

func set_registrar_blocked(registrar: GateRegistrar, blocked: bool) -> void:
	if registrar == null:
		return
	registrar.is_blocked = blocked


func reset() -> void:
	_registrars.clear()
	_registrar_order.clear()
	_physics_actions.clear()
	_process_actions.clear()
	_on_reset()

func _on_reset() -> void:
	pass


func _is_registrar_eligible(registrar: GateRegistrar) -> bool:
	if registrar == null:
		return false
	if registrar.is_blocked:
		return false
	if registrar.host == null or not is_instance_valid(registrar.host):
		return false
	return true
