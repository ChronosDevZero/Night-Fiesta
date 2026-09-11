class_name InputRegistrar
extends GateRegistrar
## Per-consumer input token. Created via [InputService].


var service: InputService = null


func get_input_action(action_id: StringName) -> InputAction:
	return get_action(action_id) as InputAction
