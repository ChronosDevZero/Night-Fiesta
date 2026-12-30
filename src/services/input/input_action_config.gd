class_name InputActionConfig
extends RefCounted
## Describes one [InputAction] row for [InputService].


var action_id: StringName = &""
var priority: int = 0
## [enum Enums.InputKind] values sampled each tick; callable receives all as a [Dictionary].
var input_kinds: Array[int] = []
var callable: Callable = Callable()
var enabled: bool = true
var run_in_physics: bool = true
