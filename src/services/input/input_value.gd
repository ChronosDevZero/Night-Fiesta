class_name InputValue
extends RefCounted
## Immutable sampled value for one [enum Enums.InputKind] on one tick.


var kind: int = Enums.InputKind.MOUSE_POSITION
var value: Variant = null
var tick_stamp: int = 0


func _init(
	p_kind: int = Enums.InputKind.MOUSE_POSITION,
	p_value: Variant = null,
	p_tick_stamp: int = 0,
) -> void:
	kind = p_kind
	value = p_value
	tick_stamp = p_tick_stamp


func as_bool() -> bool:
	if value is bool:
		return value
	if OS.is_debug_build():
		push_warning(
			"InputValue.as_bool: expected bool for kind %s, got %s"
			% [kind, typeof(value)]
		)
	return false

func as_float() -> float:
	if value is float or value is int:
		return float(value)
	if OS.is_debug_build():
		push_warning(
			"InputValue.as_float: expected float for kind %s, got %s"
			% [kind, typeof(value)]
		)
	return 0.0

func as_vector2() -> Vector2:
	if value is Vector2:
		return value
	if OS.is_debug_build():
		push_warning(
			"InputValue.as_vector2: expected Vector2 for kind %s, got %s"
			% [kind, typeof(value)]
		)
	return Vector2.ZERO


static func bool_from_dict(inputs: Dictionary, input_kind: int) -> bool:
	var input_value: InputValue = from_dict(inputs, input_kind)
	if input_value == null:
		return false
	return input_value.as_bool()

static func from_dict(inputs: Dictionary, input_kind: int) -> InputValue:
	return inputs.get(input_kind, null) as InputValue

static func vector2_from_dict(inputs: Dictionary, input_kind: int) -> Vector2:
	var input_value: InputValue = from_dict(inputs, input_kind)
	if input_value == null:
		return Vector2.ZERO
	return input_value.as_vector2()

static func float_from_dict(inputs: Dictionary, input_kind: int) -> float:
	var input_value: InputValue = from_dict(inputs, input_kind)
	if input_value == null:
		return 0.0
	return input_value.as_float()
