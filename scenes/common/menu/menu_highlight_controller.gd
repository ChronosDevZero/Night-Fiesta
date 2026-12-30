class_name MenuHighlightController
extends RefCounted
## Applies [MenuOptionAnimator] highlights across a flat control list.


var _animator: MenuOptionAnimator


func _init(animator: MenuOptionAnimator) -> void:
	_animator = animator


func get_animator() -> MenuOptionAnimator:
	return _animator


## Highlight exactly [param selected_index] when [param active]; all others idle-modulate via animator.
func apply_list(controls: Array, selected_index: int, active: bool = true) -> void:
	if _animator == null:
		return
	for i: int in controls.size():
		var control: Control = controls[i] as Control
		if control == null:
			continue
		_animator.set_highlighted(control, active and i == selected_index)


func snap_idle_list(controls: Array) -> void:
	if _animator == null:
		return
	for item: Variant in controls:
		var control: Control = item as Control
		if control != null:
			_animator.snap_idle(control)


func stop_all() -> void:
	if _animator != null:
		_animator.stop_all()
