class_name InputActionFactory
extends RefCounted
## Builds [InputAction] rows from [InputActionConfig].


func make_input_config(
	action_id: StringName,
	input_kinds: Array[int],
	handler: Callable,
	priority: int = 0,
	enabled: bool = true,
	run_in_physics: bool = true,
) -> InputActionConfig:
	var config := InputActionConfig.new()
	config.action_id = action_id
	config.priority = priority
	config.input_kinds = input_kinds.duplicate()
	config.callable = handler
	config.enabled = enabled
	config.run_in_physics = run_in_physics
	return config


func create(config: InputActionConfig) -> InputAction:
	if config == null:
		push_error("InputActionFactory.create: config is null")
		return null
	if config.input_kinds.is_empty():
		push_error(
			"InputActionFactory.create: action '%s' has no input_kinds"
			% config.action_id
		)
		return null
	var action := InputAction.new()
	action.action_id = config.action_id
	action.priority = config.priority
	action.input_kinds = config.input_kinds.duplicate()
	action.callable = config.callable
	action.enabled = config.enabled
	action.run_in_physics = config.run_in_physics
	return action
