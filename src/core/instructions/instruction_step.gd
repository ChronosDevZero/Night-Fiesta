extends RefCounted
class_name InstructionStep

var action: Callable
var should_wait: bool


func _init(p_action: Callable, p_should_wait: bool) -> void:
	action = p_action
	should_wait = p_should_wait
