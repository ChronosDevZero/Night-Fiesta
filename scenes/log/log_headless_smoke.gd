class_name LogHeadlessSmoke
extends RefCounted
## Headless open/close of the log once history has entries.


const _OPEN_HOLD_SEC: float = 0.5
const _CLOSE_HOLD_SEC: float = 0.4


func run_once(host: Node) -> void:
	await _pulse_toggle_log(host)
	await host.get_tree().create_timer(_OPEN_HOLD_SEC).timeout
	await _pulse_toggle_log(host)
	await host.get_tree().create_timer(_CLOSE_HOLD_SEC).timeout

func entry_count(host: Node) -> int:
	var log_handler: LogHandler = host.get_tree().get_first_node_in_group(&"log_handler") as LogHandler
	if log_handler == null:
		return 0
	return log_handler.get_entry_count()

func _pulse_toggle_log(host: Node) -> void:
	var down := InputEventKey.new()
	down.keycode = KEY_L
	down.pressed = true
	Input.parse_input_event(down)
	await host.get_tree().process_frame
	var up := InputEventKey.new()
	up.keycode = KEY_L
	up.pressed = false
	Input.parse_input_event(up)
	await host.get_tree().process_frame
