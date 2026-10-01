class_name SettingsInputSection
extends RefCounted
## Input tab: bind rows, dupe warning, restore, rebind modal.


const BODY_NONE: int = -1

var body_index: int = BODY_NONE

var _host: Node
var _animator: MenuOptionAnimator
var _get_draft: Callable
var _request_highlights: Callable

var _bind_rows: VBoxContainer
var _opt_restore: Label
var _dupe_warning: Label
var _rebind_modal: Control
var _modal_title: Label
var _modal_last_key: Label
var _modal_cancel: Label
var _modal_confirm: Label

var _bind_name_labels: Array[Label] = []
var _bind_key_labels: Array[Label] = []

var _rebind_open: bool = false
var _rebind_listening: bool = false
var _rebind_capture_guard: bool = false
var _rebind_action: StringName = &""
var _rebind_last_keycode: int = KEY_NONE
var _rebind_confirm_selected: bool = true
var _rebind_on_key_row: bool = false


func setup(
	host: Node,
	animator: MenuOptionAnimator,
	get_draft: Callable,
	request_highlights: Callable,
	bind_rows: VBoxContainer,
	opt_restore: Label,
	dupe_warning: Label,
	rebind_modal: Control,
	modal_title: Label,
	modal_last_key: Label,
	modal_cancel: Label,
	modal_confirm: Label,
) -> void:
	_host = host
	_animator = animator
	_get_draft = get_draft
	_request_highlights = request_highlights
	_bind_rows = bind_rows
	_opt_restore = opt_restore
	_dupe_warning = dupe_warning
	_rebind_modal = rebind_modal
	_modal_title = modal_title
	_modal_last_key = modal_last_key
	_modal_cancel = modal_cancel
	_modal_confirm = modal_confirm


func is_rebind_open() -> bool:
	return _rebind_open


func is_rebind_listening() -> bool:
	return _rebind_open and _rebind_listening


func has_capture_guard() -> bool:
	return _rebind_capture_guard


func consume_capture_guard() -> void:
	_rebind_capture_guard = false


func cancel_rebind() -> void:
	if _rebind_open:
		_close_rebind_modal(false)


func reset_body() -> void:
	body_index = BODY_NONE


func clear_rebind_state() -> void:
	_rebind_open = false
	_rebind_listening = false
	_rebind_capture_guard = false
	_rebind_on_key_row = false
	_rebind_action = &""
	if _rebind_modal != null:
		_rebind_modal.visible = false


func action_count() -> int:
	return SettingsDefaults.REMAPPABLE_ACTIONS.size()


func restore_index() -> int:
	return action_count()


func build_rows() -> void:
	for child: Node in _bind_rows.get_children():
		child.queue_free()
	_bind_name_labels.clear()
	_bind_key_labels.clear()
	for action: StringName in SettingsDefaults.REMAPPABLE_ACTIONS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 24)
		var name_label := Label.new()
		name_label.text = SettingsInputMapApplier.action_display_name(action)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_label.custom_minimum_size = Vector2(200, 0)
		name_label.add_theme_color_override("font_color", UiPalette.GOLD_REST)
		name_label.add_theme_font_size_override("font_size", 22)
		var key_label := Label.new()
		key_label.text = "—"
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		key_label.custom_minimum_size = Vector2(160, 0)
		key_label.add_theme_color_override("font_color", UiPalette.CREAM)
		key_label.add_theme_font_size_override("font_size", 22)
		row.add_child(name_label)
		row.add_child(key_label)
		_bind_rows.add_child(row)
		_bind_name_labels.append(name_label)
		_bind_key_labels.append(key_label)


func refresh_labels() -> void:
	var draft: SettingsValues = _draft_or_null()
	var dupes: Array[StringName] = []
	if draft != null:
		dupes = draft.find_duplicate_actions()
	for i: int in action_count():
		var action: StringName = SettingsDefaults.REMAPPABLE_ACTIONS[i]
		var keycode: int = draft.get_keycode(action) if draft != null else KEY_NONE
		_bind_key_labels[i].text = SettingsInputMapApplier.keycode_display_name(keycode)
		var is_dupe: bool = dupes.has(action)
		_bind_name_labels[i].add_theme_color_override(
			"font_color",
			UiPalette.RED if is_dupe else UiPalette.GOLD_REST,
		)
		_bind_key_labels[i].add_theme_color_override(
			"font_color",
			UiPalette.RED if is_dupe else UiPalette.CREAM,
		)


func refresh_dupe_warning() -> void:
	var draft: SettingsValues = _draft_or_null()
	if draft == null or not draft.has_duplicate_keybinds():
		_dupe_warning.text = ""
		return
	_dupe_warning.text = "Duplicate keys — resolve before leaving Input / Back"


func restore_defaults(settings_service: SettingsService) -> void:
	if settings_service == null:
		return
	settings_service.restore_section_defaults(Enums.SettingsSection.INPUT)
	refresh_labels()
	refresh_dupe_warning()
	_emit_highlights()


func activate_body() -> void:
	if body_index == BODY_NONE:
		return
	if body_index == restore_index():
		return # caller restores via restore_defaults
	open_rebind(SettingsDefaults.REMAPPABLE_ACTIONS[body_index])


func is_on_restore() -> bool:
	return body_index == restore_index()


## Vertical nav within Input. [param focus_is_back] / focus callables sync chrome focus.
func nav_vertical(
	delta: int,
	focus_is_back: bool,
	to_back: Callable,
	to_tab: Callable,
) -> void:
	var restore_i: int = restore_index()
	if focus_is_back:
		if delta < 0:
			to_tab.call()
			body_index = restore_i
			_emit_highlights()
		return
	if body_index == BODY_NONE:
		if delta > 0:
			body_index = 0
			_emit_highlights()
		elif delta < 0:
			to_back.call()
			_emit_highlights()
		return
	var next: int = body_index + delta
	if next < 0:
		body_index = BODY_NONE
		_emit_highlights()
		return
	if next > restore_i:
		body_index = BODY_NONE
		to_back.call()
		_emit_highlights()
		return
	body_index = next
	_emit_highlights()


## True if [param global_pos] hit a bind row or restore (updates [member body_index]).
func try_hover_body(global_pos: Vector2) -> bool:
	for i: int in _bind_name_labels.size():
		var row: Control = _bind_name_labels[i].get_parent() as Control
		if row != null and row.get_global_rect().has_point(global_pos):
			body_index = i
			return true
	if _opt_restore.visible and _opt_restore.get_global_rect().has_point(global_pos):
		body_index = restore_index()
		return true
	return false


func apply_highlights(is_open: bool, section_is_input: bool) -> void:
	if _animator == null:
		return
	for i: int in _bind_name_labels.size():
		var on_bind: bool = (
			is_open
			and not _rebind_open
			and section_is_input
			and body_index == i
		)
		_animator.set_highlighted(_bind_name_labels[i], on_bind)
		_animator.set_highlighted(_bind_key_labels[i], on_bind)
	_animator.set_highlighted(
		_opt_restore,
		is_open and not _rebind_open and section_is_input and body_index == restore_index(),
	)
	if _rebind_open:
		var on_key: bool = _rebind_listening or _rebind_on_key_row
		_animator.set_highlighted(_modal_last_key, on_key)
		_animator.set_highlighted(_modal_title, on_key and _rebind_listening)
		_animator.set_highlighted(_modal_confirm, not on_key and _rebind_confirm_selected)
		_animator.set_highlighted(_modal_cancel, not on_key and not _rebind_confirm_selected)
	else:
		_animator.snap_idle(_modal_confirm)
		_animator.snap_idle(_modal_cancel)
		_animator.snap_idle(_modal_last_key)
		_animator.snap_idle(_modal_title)


func handle_raw_key(event: InputEvent) -> bool:
	if not _rebind_open or not _rebind_listening:
		return false
	if not event is InputEventKey:
		return false
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return false
	_rebind_last_keycode = key_event.keycode as int
	_modal_last_key.text = SettingsInputMapApplier.keycode_display_name(_rebind_last_keycode)
	_rebind_listening = false
	_rebind_on_key_row = false
	_rebind_confirm_selected = true
	_rebind_capture_guard = true
	_emit_highlights()
	return true


func handle_rebind_modal_input(inputs: Dictionary) -> void:
	if _rebind_listening:
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_UP):
		_rebind_on_key_row = true
		_emit_highlights()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_DOWN):
		_rebind_on_key_row = false
		_rebind_confirm_selected = true
		_emit_highlights()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_LEFT):
		if _rebind_on_key_row:
			return
		_rebind_confirm_selected = false
		_emit_highlights()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.UI_RIGHT):
		if _rebind_on_key_row:
			return
		_rebind_confirm_selected = true
		_emit_highlights()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ENTER):
		if _rebind_on_key_row:
			_start_rebind_listen()
			return
		_close_rebind_modal(_rebind_confirm_selected)
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		var pos: Vector2 = MenuHitTest.mouse_pos(inputs)
		if _modal_last_key.get_global_rect().has_point(pos) or _modal_title.get_global_rect().has_point(pos):
			_start_rebind_listen()
			return
		if _modal_confirm.get_global_rect().has_point(pos):
			_close_rebind_modal(true)
			return
		if _modal_cancel.get_global_rect().has_point(pos):
			_close_rebind_modal(false)
			return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_MOVED):
		var hover_pos: Vector2 = MenuHitTest.mouse_pos(inputs)
		if _modal_last_key.get_global_rect().has_point(hover_pos) or _modal_title.get_global_rect().has_point(hover_pos):
			_rebind_on_key_row = true
			_emit_highlights()
			return
		if _modal_confirm.get_global_rect().has_point(hover_pos):
			_rebind_on_key_row = false
			_rebind_confirm_selected = true
			_emit_highlights()
			return
		if _modal_cancel.get_global_rect().has_point(hover_pos):
			_rebind_on_key_row = false
			_rebind_confirm_selected = false
			_emit_highlights()


func open_rebind(action: StringName) -> void:
	_rebind_open = true
	_rebind_listening = true
	_rebind_on_key_row = true
	_rebind_action = action
	var draft: SettingsValues = _draft_or_null()
	_rebind_last_keycode = draft.get_keycode(action) if draft != null else KEY_NONE
	_rebind_confirm_selected = true
	_modal_title.text = "Rebind: %s — press a key" % SettingsInputMapApplier.action_display_name(action)
	_modal_last_key.text = SettingsInputMapApplier.keycode_display_name(_rebind_last_keycode)
	if _animator != null:
		_animator.snap_idle(_modal_last_key)
		_animator.snap_idle(_modal_title)
		_animator.snap_idle(_modal_confirm)
		_animator.snap_idle(_modal_cancel)
	_rebind_modal.visible = true
	if _host != null and _host.is_inside_tree():
		await _host.get_tree().process_frame
	if not _rebind_open:
		return
	_emit_highlights()


func _start_rebind_listen() -> void:
	_rebind_listening = true
	_rebind_on_key_row = true
	_modal_title.text = "Rebind: %s — press a key" % SettingsInputMapApplier.action_display_name(_rebind_action)
	_emit_highlights()


func _close_rebind_modal(apply: bool) -> void:
	if apply:
		UiSfxPlayer.play(&"sfx_settings_apply.wav")
	else:
		UiSfxPlayer.play(&"sfx_title_back.wav")
	if apply and _rebind_last_keycode != KEY_NONE:
		var draft: SettingsValues = _draft_or_null()
		if draft != null:
			draft.set_keycode(_rebind_action, _rebind_last_keycode)
			refresh_labels()
			refresh_dupe_warning()
	_rebind_open = false
	_rebind_listening = false
	_rebind_capture_guard = false
	_rebind_on_key_row = false
	_rebind_action = &""
	_rebind_modal.visible = false
	_emit_highlights()


func _draft_or_null() -> SettingsValues:
	if not _get_draft.is_valid():
		return null
	return _get_draft.call() as SettingsValues


func _emit_highlights() -> void:
	if _request_highlights.is_valid():
		_request_highlights.call()
