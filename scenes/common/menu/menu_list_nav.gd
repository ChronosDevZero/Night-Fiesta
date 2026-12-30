class_name MenuListNav
extends RefCounted
## Keyboard / mouse selection for a flat option list (vertical or L/R confirm).


var index: int = 0


func reset(to_index: int = 0) -> void:
	index = to_index


func clamp_to(count: int) -> void:
	if count <= 0:
		index = 0
		return
	index = clampi(index, 0, count - 1)


## Vertical wrap. Returns true if index changed (caller refreshes highlights).
func move_vertical(delta: int, count: int) -> bool:
	if count <= 0:
		return false
	var next: int = (index + delta) % count
	if next < 0:
		next += count
	if next == index:
		return false
	index = next
	return true


## Binary horizontal (0 / 1). Returns true if index changed.
func move_horizontal_binary(delta: int) -> bool:
	var next: int = 0 if delta < 0 else 1
	if next == index:
		return false
	index = next
	return true


## Hover / click hit-test. Returns true if index changed.
func hover_at(labels: Array, global_pos: Vector2) -> bool:
	var hit: int = MenuHitTest.index_at_point(labels, global_pos)
	if hit < 0 or hit == index:
		return false
	index = hit
	return true


## Consume vertical list input. [param on_activate](index) on Enter / click.
func handle_vertical(
	inputs: Dictionary,
	labels: Array,
	on_changed: Callable,
	on_activate: Callable,
) -> bool:
	var count: int = labels.size()
	if count <= 0:
		return false
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_UP):
		if move_vertical(-1, count) and on_changed.is_valid():
			on_changed.call()
		return true
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_DOWN):
		if move_vertical(1, count) and on_changed.is_valid():
			on_changed.call()
		return true
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		if on_activate.is_valid():
			on_activate.call(index)
		return true
	if InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		var clicked: int = MenuHitTest.index_at_point(labels, MenuHitTest.mouse_pos(inputs))
		if clicked >= 0:
			index = clicked
			if on_changed.is_valid():
				on_changed.call()
			if on_activate.is_valid():
				on_activate.call(clicked)
		return true
	return false


## Consume L/R confirm input for a two-option row.
func handle_horizontal_binary(
	inputs: Dictionary,
	labels: Array,
	on_changed: Callable,
	on_activate: Callable,
) -> bool:
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_LEFT):
		if move_horizontal_binary(-1) and on_changed.is_valid():
			on_changed.call()
		return true
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_RIGHT):
		if move_horizontal_binary(1) and on_changed.is_valid():
			on_changed.call()
		return true
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		if on_activate.is_valid():
			on_activate.call(index)
		return true
	if InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		var clicked: int = MenuHitTest.index_at_point(labels, MenuHitTest.mouse_pos(inputs))
		if clicked >= 0:
			index = clicked
			if on_changed.is_valid():
				on_changed.call()
			if on_activate.is_valid():
				on_activate.call(clicked)
		return true
	return false


func update_hover_vertical(inputs: Dictionary, labels: Array, on_changed: Callable) -> void:
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_MOVED):
		return
	if hover_at(labels, MenuHitTest.mouse_pos(inputs)) and on_changed.is_valid():
		on_changed.call()
