class_name InputService
extends IInputService
## Process-lifetime input coordinator. Registered on [ServicesManager]; samples via [InputGateManager].


var _factory := InputActionFactory.new()


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.INPUT

func _service_name() -> String:
	return "InputService"

func _gate_manager() -> GateManager:
	return InputGateManager


func make_input_config(
	action_id: StringName,
	input_kinds: Array[int],
	handler: Callable,
	priority: int = 0,
	enabled: bool = true,
	run_in_physics: bool = true,
) -> InputActionConfig:
	return _factory.make_input_config(
		action_id,
		input_kinds,
		handler,
		priority,
		enabled,
		run_in_physics,
	)


func create_registrar(
	registrar_id: StringName,
	configs: Array[InputActionConfig],
	host: Node,
) -> InputRegistrar:
	if host == null:
		push_error("%s.create_registrar: host is null" % _service_name())
		return null
	if not _validate_new_consumer(registrar_id):
		return null
	var registrar := InputRegistrar.new()
	registrar.registrar_id = registrar_id
	registrar.service = self
	registrar.host = host
	_track_registrar(registrar)
	var actions: Dictionary = {}
	for config: InputActionConfig in configs:
		var action: InputAction = _factory.create(config)
		if action != null:
			actions[action.action_id] = action
	registrar.set_actions(actions)
	register_with_gate(registrar)
	return registrar
