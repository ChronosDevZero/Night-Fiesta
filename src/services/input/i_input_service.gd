class_name IInputService
extends GateService


func make_input_config(
	_action_id: StringName,
	_input_kinds: Array[int],
	_handler: Callable,
	_priority: int = 0,
	_enabled: bool = true,
	_run_in_physics: bool = true,
) -> InputActionConfig:
	push_error("IInputService.make_input_config must be overridden")
	return null


func create_registrar(
	_registrar_id: StringName,
	_configs: Array[InputActionConfig],
	_host: Node,
) -> InputRegistrar:
	push_error("IInputService.create_registrar must be overridden")
	return null
