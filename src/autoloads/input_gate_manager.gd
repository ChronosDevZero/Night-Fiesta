extends GateManager
## Global autoload. Samples Godot [Input] once per tick; dispatches [InputValue] to callables.


var _value_cache: Dictionary = {} # int (InputKind) → InputValue
var _snapshot: InputSnapshot = InputSnapshot.new()
var _last_physics_stamp: int = -1
var _last_process_stamp: int = -1


func _ready() -> void:
	_snapshot.setup(self)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
	if event.is_action_pressed(InputSnapshot.ACTION_ENTER) and not event.is_echo():
		_snapshot.record_enter()
	if event.is_action_pressed(InputSnapshot.ACTION_MOUSE_LEFT) and not event.is_echo():
		_snapshot.record_mouse_left()
	if event.is_action_pressed(InputSnapshot.ACTION_TOGGLE_LOG) and not event.is_echo():
		_snapshot.record_toggle_log()
	if event.is_action_pressed(InputSnapshot.ACTION_TOGGLE_SETTINGS) and not event.is_echo():
		_snapshot.record_toggle_settings()
	if event.is_action_pressed(InputSnapshot.ACTION_TOGGLE_PAUSE) and not event.is_echo():
		_snapshot.record_toggle_pause()
	if event.is_action_pressed(InputSnapshot.ACTION_MENU_UP) and not event.is_echo():
		_snapshot.record_menu_up()
	if event.is_action_pressed(InputSnapshot.ACTION_MENU_DOWN) and not event.is_echo():
		_snapshot.record_menu_down()
	if event.is_action_pressed(InputSnapshot.ACTION_MENU_LEFT) and not event.is_echo():
		_snapshot.record_menu_left()
	if event.is_action_pressed(InputSnapshot.ACTION_MENU_RIGHT) and not event.is_echo():
		_snapshot.record_menu_right()
	if event.is_action_pressed(InputSnapshot.ACTION_GOD_MODE_PREV) and not event.is_echo():
		_snapshot.record_god_mode_prev()
	if event.is_action_pressed(InputSnapshot.ACTION_GOD_MODE_NEXT) and not event.is_echo():
		_snapshot.record_god_mode_next()
	if event.is_action_pressed(InputSnapshot.ACTION_GOD_MODE_REPLAY) and not event.is_echo():
		_snapshot.record_god_mode_replay()
	if not event is InputEventMouseButton:
		return
	var mouse: InputEventMouseButton = event
	if not mouse.pressed:
		return
	match mouse.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			_snapshot.record_wheel_scroll(-1)
		MOUSE_BUTTON_WHEEL_DOWN:
			_snapshot.record_wheel_scroll(1)

func _physics_process(delta: float) -> void:
	_ensure_tick_refreshed(true)
	_dispatch_all_registrars(_physics_actions, delta)

func _process(delta: float) -> void:
	_ensure_tick_refreshed(false)
	_dispatch_all_registrars(_process_actions, delta)

func _ensure_tick_refreshed(in_physics: bool) -> void:
	var tick_stamp: int = Engine.get_physics_frames() if in_physics else Engine.get_process_frames()
	if in_physics:
		if tick_stamp == _last_physics_stamp:
			return
		_last_physics_stamp = tick_stamp
	else:
		if tick_stamp == _last_process_stamp:
			return
		_last_process_stamp = tick_stamp
	_snapshot.refresh(tick_stamp)
	_value_cache.clear()

func _dispatch_all_registrars(
	actions_by_registrar: Dictionary,
	_delta: float,
) -> void:
	for registrar_id: StringName in _registrar_order:
		if not actions_by_registrar.has(registrar_id):
			continue
		var registrar: InputRegistrar = get_registrar(registrar_id) as InputRegistrar
		if not _is_registrar_eligible(registrar):
			continue
		var actions: Dictionary = actions_by_registrar[registrar_id]
		for action_id: StringName in actions:
			var action: InputAction = actions[action_id] as InputAction
			if action == null or not action.enabled:
				continue
			if not action.callable.is_valid():
				continue
			var inputs: Dictionary = _sample_kinds(action.input_kinds)
			action.callable.call(inputs)

func _sample_kinds(kinds: Array[int]) -> Dictionary:
	var inputs: Dictionary = {}
	for kind: int in kinds:
		inputs[kind] = _get_cached_value(kind)
	return inputs

func _get_cached_value(kind: int) -> InputValue:
	if _value_cache.has(kind):
		return _value_cache[kind] as InputValue
	var raw: Variant = _snapshot.sample(kind)
	var input_value := InputValue.new(kind, raw, _snapshot.tick_stamp)
	_value_cache[kind] = input_value
	return input_value


func get_input_registrar(registrar_id: StringName) -> InputRegistrar:
	return get_registrar(registrar_id) as InputRegistrar


func _gate_manager_name() -> StringName:
	return &"InputGateManager"


func _on_reset() -> void:
	_value_cache.clear()
	_last_physics_stamp = -1
	_last_process_stamp = -1
	_snapshot.tick_stamp = -1
	_snapshot.refresh(-1)
