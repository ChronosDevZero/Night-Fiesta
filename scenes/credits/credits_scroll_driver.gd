class_name CreditsScrollDriver
extends RefCounted
## Scrolls the credits column, snaps on skip, dwells on thanks.


## Theatrical crawl — slow enough to read roles while scrolling.
const SCROLL_PX_PER_SEC: float = 50.4
const MIN_SCROLL_SEC: float = 28.0 / 3.0 / 1.2
const LEAD_IN_SEC: float = 1.25
const THANKS_DWELL_SEC: float = 6.0
const PAD_H: float = 48.0

var _host: Node
var _clip: Control
var _column: VBoxContainer
var _thanks_row: Control
var _scroll_tween: Tween
var _prepared: bool = false
var _view_h: float = 0.0
var _start_y: float = 0.0
var _end_y: float = 0.0
var _duration: float = 0.0


func _init(host: Node, clip: Control, column: VBoxContainer) -> void:
	_host = host
	_clip = clip
	_column = column


func set_thanks_row(row: Control) -> void:
	_thanks_row = row


func kill() -> void:
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	_scroll_tween = null


## Layout + park at start under whatever covers the crawl. Call before reveal.
func prepare_park() -> void:
	_prepared = false
	var view: Vector2 = _host.get_viewport().get_visible_rect().size
	_view_h = _clip.size.y if _clip.size.y > 1.0 else view.y
	var view_w: float = _clip.size.x if _clip.size.x > 1.0 else view.x
	var col_w: float = maxf(0.0, view_w - PAD_H * 2.0)
	_column.alignment = BoxContainer.ALIGNMENT_BEGIN
	_column.custom_minimum_size = Vector2(col_w, 0.0)
	_column.size = Vector2(col_w, 0.0)
	# Push "Thanks for playing" one full screen further down the roll.
	_ensure_thanks_screen_gap(_view_h)
	await _host.get_tree().process_frame
	var content_h: float = maxf(_column.get_combined_minimum_size().y, 1.0)
	_column.size = Vector2(col_w, content_h)
	await _host.get_tree().process_frame
	# Pin start AFTER layout — size changes can reset offset_top to 0.
	_start_y = _view_h
	_end_y = _thanks_end_y(_view_h, content_h)
	# Must travel upward through the roll (title rises from below the screen).
	if _end_y >= _start_y - 1.0:
		_end_y = minf(-(content_h - _view_h * 0.35), -_view_h * 0.25)
	_column.position = Vector2(PAD_H, _start_y)
	var distance: float = maxf(_start_y - _end_y, 1.0)
	_duration = maxf(distance / SCROLL_PX_PER_SEC, MIN_SCROLL_SEC)
	await _host.get_tree().process_frame
	_prepared = true


func _ensure_thanks_screen_gap(view_h: float) -> void:
	if _thanks_row == null or not is_instance_valid(_thanks_row):
		return
	if _thanks_row.get_meta("credits_screen_gap", false):
		return
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, view_h)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var thanks_index: int = _thanks_row.get_index()
	_column.add_child(gap)
	_column.move_child(gap, thanks_index)
	_thanks_row.set_meta("credits_screen_gap", true)


## [param is_active] () -> bool, [param is_skip_requested] () -> bool,
## [param on_armed] () -> void called after the first parked frame.
func run_scroll(
	is_active: Callable,
	is_skip_requested: Callable,
	on_armed: Callable,
) -> void:
	if not _prepared:
		await prepare_park()
	kill()
	# Park one frame at the start, arm skip, then a short lead-in hold.
	await _host.get_tree().process_frame
	if on_armed.is_valid():
		on_armed.call()
	if not await _wait_hold(LEAD_IN_SEC, is_active, is_skip_requested):
		if bool(is_skip_requested.call()):
			snap_to_thanks(_view_h, _end_y)
		return
	# Tweened crawl (linear). Poll skip each frame — don't rely on tween.is_running alone.
	_scroll_tween = _host.create_tween()
	_scroll_tween.set_trans(Tween.TRANS_LINEAR)
	_scroll_tween.set_ease(Tween.EASE_IN_OUT)
	_scroll_tween.tween_property(_column, "position:y", _end_y, _duration)
	while _scroll_tween != null and _scroll_tween.is_valid() and _scroll_tween.is_running():
		if not bool(is_active.call()):
			kill()
			return
		if bool(is_skip_requested.call()):
			kill()
			snap_to_thanks(_view_h, _end_y)
			return
		await _host.get_tree().process_frame
	if bool(is_active.call()) and not bool(is_skip_requested.call()):
		_column.position = Vector2(PAD_H, _end_y)
	_scroll_tween = null


func snap_to_thanks(view_h: float, end_y: float = INF) -> void:
	kill()
	if end_y != INF:
		_column.position = Vector2(PAD_H, end_y)
		return
	_column.position = Vector2(PAD_H, _thanks_end_y(view_h, 0.0))


func dwell(is_active: Callable) -> void:
	await _wait_hold(THANKS_DWELL_SEC, is_active, Callable())


func _wait_hold(
	seconds: float,
	is_active: Callable,
	is_skip_requested: Callable,
) -> bool:
	var elapsed: float = 0.0
	while elapsed < seconds:
		if not bool(is_active.call()):
			return false
		if is_skip_requested.is_valid() and bool(is_skip_requested.call()):
			return false
		await _host.get_tree().process_frame
		elapsed += _host.get_process_delta_time()
	return true


func _thanks_end_y(view_h: float, content_h: float) -> float:
	if _thanks_row != null and is_instance_valid(_thanks_row):
		var thanks_center: float = _thanks_row.position.y + _thanks_row.size.y * 0.5
		return view_h * 0.5 - thanks_center
	return minf(-(content_h - view_h * 0.35), -view_h * 0.25)
