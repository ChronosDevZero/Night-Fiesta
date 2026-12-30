class_name InputSnapshot
extends RefCounted
## Internal per-tick Godot sample surface. Gameplay reads via [InputGateManager] dispatch only.


const ACTION_ENTER: StringName = &"enter"
const ACTION_MOUSE_LEFT: StringName = &"mouse_left_click"
const ACTION_MIDDLE_MOUSE: StringName = &"middle_mouse_button"
const ACTION_TOGGLE_LOG: StringName = &"toggle_log"
const ACTION_TOGGLE_SETTINGS: StringName = &"toggle_settings"
const ACTION_TOGGLE_PAUSE: StringName = &"toggle_pause"
const ACTION_MENU_UP: StringName = &"menu_up"
const ACTION_MENU_DOWN: StringName = &"menu_down"
const ACTION_MENU_LEFT: StringName = &"menu_left"
const ACTION_MENU_RIGHT: StringName = &"menu_right"
const ACTION_GOD_MODE_PREV: StringName = &"god_mode_prev"
const ACTION_GOD_MODE_NEXT: StringName = &"god_mode_next"
const ACTION_GOD_MODE_REPLAY: StringName = &"god_mode_replay"

var tick_stamp: int = -1

var _host: Node = null
var _wheel_scroll_speed: float = 0.0
var _last_wheel_time: float = 0.0
var _enter_just_pressed: bool = false
var _mouse_left_just_pressed: bool = false
var _toggle_log_just_pressed: bool = false
var _toggle_settings_just_pressed: bool = false
var _toggle_pause_just_pressed: bool = false
var _menu_up_just_pressed: bool = false
var _menu_down_just_pressed: bool = false
var _menu_left_just_pressed: bool = false
var _menu_right_just_pressed: bool = false
var _god_mode_prev_just_pressed: bool = false
var _god_mode_next_just_pressed: bool = false
var _god_mode_replay_just_pressed: bool = false
var _prev_mouse_position: Vector2 = Vector2.INF
var _mouse_moved_this_tick: bool = false
var _cached_mouse_position: Vector2 = Vector2.ZERO


func setup(host: Node) -> void:
	_host = host


func refresh(p_tick_stamp: int) -> void:
	tick_stamp = p_tick_stamp
	if p_tick_stamp < 0:
		_wheel_scroll_speed = 0.0
		_last_wheel_time = 0.0
		_enter_just_pressed = false
		_mouse_left_just_pressed = false
		_toggle_log_just_pressed = false
		_toggle_settings_just_pressed = false
		_toggle_pause_just_pressed = false
		_menu_up_just_pressed = false
		_menu_down_just_pressed = false
		_menu_left_just_pressed = false
		_menu_right_just_pressed = false
		_god_mode_prev_just_pressed = false
		_god_mode_next_just_pressed = false
		_god_mode_replay_just_pressed = false
		_prev_mouse_position = Vector2.INF
		_mouse_moved_this_tick = false
		_cached_mouse_position = Vector2.ZERO
		return
	_cached_mouse_position = _read_mouse_position()
	if _prev_mouse_position == Vector2.INF:
		_mouse_moved_this_tick = false
	else:
		_mouse_moved_this_tick = not _cached_mouse_position.is_equal_approx(_prev_mouse_position)
	_prev_mouse_position = _cached_mouse_position


func record_enter() -> void:
	_enter_just_pressed = true

func record_mouse_left() -> void:
	_mouse_left_just_pressed = true

func record_toggle_log() -> void:
	_toggle_log_just_pressed = true

func record_toggle_settings() -> void:
	_toggle_settings_just_pressed = true

func record_toggle_pause() -> void:
	_toggle_pause_just_pressed = true

func record_menu_up() -> void:
	_menu_up_just_pressed = true

func record_menu_down() -> void:
	_menu_down_just_pressed = true

func record_menu_left() -> void:
	_menu_left_just_pressed = true

func record_menu_right() -> void:
	_menu_right_just_pressed = true

func record_god_mode_prev() -> void:
	_god_mode_prev_just_pressed = true

func record_god_mode_next() -> void:
	_god_mode_next_just_pressed = true

func record_god_mode_replay() -> void:
	_god_mode_replay_just_pressed = true

func record_wheel_scroll(direction: int) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var dt: float = 0.05
	if _last_wheel_time > 0.0:
		dt = maxf(now - _last_wheel_time, 0.001)
	_last_wheel_time = now
	_wheel_scroll_speed = float(direction) * (1.0 / dt)


func sample(kind: int) -> Variant:
	match kind:
		Enums.InputKind.MOUSE_POSITION:
			return _cached_mouse_position
		Enums.InputKind.MOUSE_MOVED:
			return _mouse_moved_this_tick
		Enums.InputKind.MOUSE_LEFT_JUST_PRESSED:
			return _consume_mouse_left()
		Enums.InputKind.MIDDLE_MOUSE_BUTTON:
			return Input.is_action_pressed(ACTION_MIDDLE_MOUSE)
		Enums.InputKind.MOUSE_WHEEL_SCROLL:
			return _consume_wheel_scroll()
		Enums.InputKind.ENTER:
			return _consume_enter()
		Enums.InputKind.TOGGLE_LOG:
			return _consume_toggle_log()
		Enums.InputKind.TOGGLE_SETTINGS:
			return _consume_toggle_settings()
		Enums.InputKind.ESCAPE:
			return _consume_toggle_pause()
		Enums.InputKind.UI_UP:
			return _consume_menu_up()
		Enums.InputKind.UI_DOWN:
			return _consume_menu_down()
		Enums.InputKind.UI_LEFT:
			return _consume_menu_left()
		Enums.InputKind.UI_RIGHT:
			return _consume_menu_right()
		Enums.InputKind.GOD_MODE_PREV:
			return _consume_god_mode_prev()
		Enums.InputKind.GOD_MODE_NEXT:
			return _consume_god_mode_next()
		Enums.InputKind.GOD_MODE_REPLAY:
			return _consume_god_mode_replay()
		_:
			if OS.is_debug_build():
				push_warning("InputSnapshot.sample: unhandled InputKind %s" % kind)
			return null

func _read_mouse_position() -> Vector2:
	if _host == null or not is_instance_valid(_host):
		return Vector2.ZERO
	var viewport: Viewport = _host.get_viewport()
	if viewport == null:
		return Vector2.ZERO
	return viewport.get_mouse_position()

func _consume_mouse_left() -> bool:
	if _mouse_left_just_pressed:
		_mouse_left_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_MOUSE_LEFT)

func _consume_wheel_scroll() -> float:
	var speed: float = _wheel_scroll_speed
	_wheel_scroll_speed = 0.0
	return speed

func _consume_enter() -> bool:
	if _enter_just_pressed:
		_enter_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_ENTER)

func _consume_toggle_log() -> bool:
	if _toggle_log_just_pressed:
		_toggle_log_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_TOGGLE_LOG)

func _consume_toggle_settings() -> bool:
	if _toggle_settings_just_pressed:
		_toggle_settings_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_TOGGLE_SETTINGS)

func _consume_toggle_pause() -> bool:
	if _toggle_pause_just_pressed:
		_toggle_pause_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_TOGGLE_PAUSE)

func _consume_menu_up() -> bool:
	if _menu_up_just_pressed:
		_menu_up_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_MENU_UP)

func _consume_menu_down() -> bool:
	if _menu_down_just_pressed:
		_menu_down_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_MENU_DOWN)

func _consume_menu_left() -> bool:
	if _menu_left_just_pressed:
		_menu_left_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_MENU_LEFT)

func _consume_menu_right() -> bool:
	if _menu_right_just_pressed:
		_menu_right_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_MENU_RIGHT)

func _consume_god_mode_prev() -> bool:
	if _god_mode_prev_just_pressed:
		_god_mode_prev_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_GOD_MODE_PREV)

func _consume_god_mode_next() -> bool:
	if _god_mode_next_just_pressed:
		_god_mode_next_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_GOD_MODE_NEXT)

func _consume_god_mode_replay() -> bool:
	if _god_mode_replay_just_pressed:
		_god_mode_replay_just_pressed = false
		return true
	return Input.is_action_just_pressed(ACTION_GOD_MODE_REPLAY)
