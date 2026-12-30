class_name MainMenuHandler
extends Node
## Title hub: BG + gold options + own SoundHandler. No Novel.


signal continue_requested
signal new_game_requested
signal ending_replay_requested(ending_id: Enums.EndingId)
signal credits_finished
signal quit_confirmed

const DISCORD_URL: String = "https://discord.gg/fCTVrxpsjp"
const _ACTION_MENU: StringName = &"main_menu"
const _CREDITS_SCENE: PackedScene = preload("res://scenes/credits/credits_handler.tscn")
const _ExternalLink := preload("res://src/common/external_link.gd")

enum Option {
	CONTINUE,
	NEW_GAME,
	SETTINGS,
	CREDITS,
	DISCORD,
	QUIT,
}

enum FocusColumn {
	MENU,
	GALLERY,
}

@onready var _bg: TextureRect = %Background
@onready var _main_panel: Control = %MainPanel
@onready var _confirm_panel: Control = %ConfirmPanel
@onready var _opt_continue: Label = %OptContinue
@onready var _opt_new_game: Label = %OptNewGame
@onready var _opt_settings: Label = %OptSettings
@onready var _opt_credits: Label = %OptCredits
@onready var _opt_discord: Label = %OptDiscord
@onready var _opt_quit: Label = %OptQuit
@onready var _opt_no: Label = %OptNo
@onready var _opt_yes: Label = %OptYes
@onready var _settings: SettingsHandler = %SettingsHandler
@onready var _endings_gallery: MainMenuEndingsGallery = %EndingsGallery
@onready var sound_handler: SoundHandler = $SoundHandler

var _cancelable := CancelableObject.new()
var _highlight: MenuHighlightController
var _input_session: OverlayInputSession
var _presentation := MainMenuPresentation.new()
var _main_nav := MenuListNav.new()
var _gallery_nav := MenuListNav.new()
var _confirm_nav := MenuListNav.new()
var _meta: MetaProgress
var _bookmark: DialogueBookmark
var _save_coordinator: SaveCoordinator
var _menu_mode := MenuModeController.new()
var _focus_column: int = FocusColumn.MENU
var _visible_options: Array[int] = []
var _panel_swap_busy: bool = false
var _quitting: bool = false
var _active: bool = false
var _credits: CreditsHandler


func _ready() -> void:
	_highlight = MenuHighlightController.new(MenuOptionAnimator.for_main_menu(self))
	_input_session = OverlayInputSession.new(self)
	_presentation.setup(
		self,
		_bg,
		_main_panel,
		_confirm_panel,
		sound_handler,
		_endings_gallery,
	)
	# Ensure wipe is opaque before instruction fade_from_black (e.g. return from ending).
	_presentation.ensure_covered()
	_confirm_panel.visible = false
	_confirm_panel.modulate.a = 0.0
	if _settings != null:
		_settings.force_close()
	_cancelable.ensure_bound(_on_cancelled)
	_bind_settings_token()
	_presentation.load_background()
	_presentation.inject_sound_and_theme()
	_register_input()
	_input_session.push_gate()
	_refresh_continue_visibility()
	_refresh_endings_gallery()
	_refresh_highlights()
	_active = true


func bind_scene_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)
	_bind_settings_token()


func bind_object_token(parent_token: CancellationToken = null) -> void:
	bind_scene_token(parent_token)


func cancel_object_token() -> void:
	if _cancelable.object_token != null:
		_cancelable.object_token.cancel()
		return
	_on_cancelled()


func configure(
	meta: MetaProgress,
	bookmark: DialogueBookmark,
	save_coordinator: SaveCoordinator = null,
) -> void:
	_meta = meta
	_bookmark = bookmark
	_save_coordinator = save_coordinator
	_refresh_continue_visibility()
	_refresh_endings_gallery()
	_refresh_highlights()


## Keep wipe opaque until instruction fade_from_black (Continue / badges already laid out).
func ensure_covered_for_enter() -> void:
	_presentation.ensure_covered()


func can_continue() -> bool:
	if _bookmark != null and _bookmark.has_progress:
		return true
	if _meta != null and _meta.run_completed:
		return true
	return false


func get_input_registrar() -> InputRegistrar:
	return null if _input_session == null else _input_session.get_registrar()


func is_busy() -> bool:
	return (
		_quitting
		or _panel_swap_busy
		or _presentation.is_fading()
		or (_settings != null and _settings.is_busy())
		or (_credits != null and is_instance_valid(_credits) and _credits.is_playing())
	)


func _on_cancelled() -> void:
	if _input_session != null:
		_input_session.teardown()
	if _settings != null:
		_settings.force_close()
	if _credits != null and is_instance_valid(_credits):
		_credits.cancel_object_token()
	_credits = null
	if is_inside_tree():
		queue_free()


func _bind_settings_token() -> void:
	SettingsHost.wire(_settings, _on_settings_back, _cancelable.object_token)


func _register_input() -> void:
	var input_service: InputService = _input_session.ensure_service()
	if input_service == null:
		push_error("MainMenuHandler: InputService missing")
		return
	var kinds: Array[int] = [
		Enums.InputKind.ESCAPE,
		Enums.InputKind.TOGGLE_SETTINGS,
		Enums.InputKind.UI_UP,
		Enums.InputKind.UI_DOWN,
		Enums.InputKind.UI_LEFT,
		Enums.InputKind.UI_RIGHT,
		Enums.InputKind.ENTER,
		Enums.InputKind.MOUSE_LEFT_JUST_PRESSED,
		Enums.InputKind.MOUSE_POSITION,
		Enums.InputKind.MOUSE_MOVED,
	]
	var configs: Array[InputActionConfig] = [
		input_service.make_input_config(_ACTION_MENU, kinds, _on_menu_input, 0, true, false),
	]
	_input_session.register(StringName("menu_%d" % get_instance_id()), configs)


func _on_menu_input(inputs: Dictionary) -> void:
	if not _active or _quitting:
		return
	if _menu_mode.is_settings() and _settings != null:
		if _settings.is_rebind_modal_open():
			if _settings.is_rebind_listening() or _settings.has_rebind_capture_guard():
				_settings.handle_input(inputs)
				return
		if InputValue.bool_from_dict(inputs, Enums.InputKind.TOGGLE_SETTINGS):
			if not is_busy():
				_back_from_settings()
			return
		_settings.handle_input(inputs)
		return
	if is_busy():
		return
	_update_hover_from_mouse(inputs)
	if InputValue.bool_from_dict(inputs, Enums.InputKind.ESCAPE):
		_handle_escape()
		return
	if InputValue.bool_from_dict(inputs, Enums.InputKind.TOGGLE_SETTINGS):
		_go_to_settings()
		return
	match _menu_mode.mode:
		MenuModeController.Mode.MAIN:
			_handle_main_input(inputs)
		MenuModeController.Mode.CONFIRM:
			_confirm_nav.handle_horizontal_binary(
				inputs,
				[_opt_no, _opt_yes],
				_refresh_highlights,
				_activate_confirm,
			)


func _handle_main_input(inputs: Dictionary) -> void:
	var gallery_open: bool = _endings_gallery != null and _endings_gallery.has_icons()
	if gallery_open and InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_LEFT_JUST_PRESSED):
		var mouse_pos: Vector2 = MenuHitTest.mouse_pos(inputs)
		var gallery_hit: int = MenuHitTest.index_at_point(
			_endings_gallery.icon_controls(),
			mouse_pos,
		)
		if gallery_hit >= 0:
			_focus_column = FocusColumn.GALLERY
			_gallery_nav.index = gallery_hit
			_refresh_highlights()
			_activate_gallery(gallery_hit)
			return
		var menu_hit: int = MenuHitTest.index_at_point(_visible_option_labels(), mouse_pos)
		if menu_hit >= 0:
			_focus_column = FocusColumn.MENU
			_main_nav.index = menu_hit
			_refresh_highlights()
			_activate_visible(menu_hit)
			return
	if gallery_open:
		if (
			_focus_column == FocusColumn.MENU
			and InputValue.bool_from_dict(inputs, Enums.InputKind.UI_RIGHT)
		):
			_focus_column = FocusColumn.GALLERY
			_gallery_nav.clamp_to(_endings_gallery.icon_count())
			_refresh_highlights()
			return
		if (
			_focus_column == FocusColumn.GALLERY
			and InputValue.bool_from_dict(inputs, Enums.InputKind.UI_LEFT)
		):
			_focus_column = FocusColumn.MENU
			_refresh_highlights()
			return
	if _focus_column == FocusColumn.GALLERY and gallery_open:
		_gallery_nav.handle_vertical(
			inputs,
			_endings_gallery.icon_controls(),
			_refresh_highlights,
			_activate_gallery,
		)
		return
	_main_nav.handle_vertical(
		inputs,
		_visible_option_labels(),
		_refresh_highlights,
		_activate_visible,
	)


func _handle_escape() -> void:
	if _menu_mode.is_confirm():
		_back_to_main_from_confirm()
		return
	if _menu_mode.is_settings():
		_back_from_settings()


func _activate_visible(visible_index: int) -> void:
	if visible_index < 0 or visible_index >= _visible_options.size():
		return
	_activate_option(_visible_options[visible_index] as Option)


func _activate_gallery(index: int) -> void:
	if is_busy() or _endings_gallery == null:
		return
	var ending_id: Enums.EndingId = _endings_gallery.ending_at(index)
	if ending_id == Enums.EndingId.NONE:
		return
	UiSfxPlayer.play(&"sfx_title_confirm.wav")
	_presentation.fade_out_theme(1.2)
	_panel_swap_busy = true
	await _presentation.fade_to_black()
	_presentation.hide_menu_chrome()
	await get_tree().create_timer(1.7).timeout
	ending_replay_requested.emit(ending_id)


func _activate_option(option: Option) -> void:
	match option:
		Option.CONTINUE:
			if is_busy():
				return
			UiSfxPlayer.play(&"sfx_title_confirm.wav")
			_presentation.fade_out_theme(1.2)
			_panel_swap_busy = true
			await _presentation.fade_to_black()
			_presentation.hide_menu_chrome()
			await get_tree().create_timer(1.7).timeout
			continue_requested.emit()
		Option.NEW_GAME:
			if is_busy():
				return
			UiSfxPlayer.play(&"sfx_title_confirm.wav")
			_presentation.fade_out_theme(1.2)
			_panel_swap_busy = true
			await _presentation.fade_to_black()
			_presentation.hide_menu_chrome()
			await get_tree().create_timer(1.7).timeout
			new_game_requested.emit()
		Option.SETTINGS:
			UiSfxPlayer.play(&"sfx_title_confirm.wav")
			_go_to_settings()
		Option.CREDITS:
			UiSfxPlayer.play(&"sfx_title_confirm.wav")
			_play_credits_from_menu()
		Option.DISCORD:
			_ExternalLink.open(DISCORD_URL, get_tree())
		Option.QUIT:
			_go_to_confirm()


func _activate_confirm(index: int) -> void:
	if index == 0:
		_back_to_main_from_confirm()
		return
	UiSfxPlayer.play(&"sfx_title_confirm.wav")
	_begin_quit()


func _go_to_confirm() -> void:
	if is_busy():
		return
	_panel_swap_busy = true
	_menu_mode.set_confirm()
	_focus_column = FocusColumn.MENU
	_confirm_nav.reset(0)
	_main_panel.visible = false
	if _endings_gallery != null:
		_endings_gallery.visible = false
	_confirm_panel.visible = true
	_confirm_panel.modulate.a = 1.0
	_refresh_highlights()
	_panel_swap_busy = false


func _back_to_main_from_confirm() -> void:
	if _quitting:
		return
	_panel_swap_busy = true
	_menu_mode.set_main()
	_confirm_panel.visible = false
	_main_panel.visible = true
	_refresh_endings_gallery()
	_refresh_highlights()
	_panel_swap_busy = false


func _go_to_settings() -> void:
	if is_busy() or _settings == null:
		return
	_panel_swap_busy = true
	_menu_mode.set_settings()
	_focus_column = FocusColumn.MENU
	_highlight.stop_all()
	_main_panel.visible = false
	_confirm_panel.visible = false
	if _endings_gallery != null:
		_endings_gallery.visible = false
	await _settings.open()
	_panel_swap_busy = false


func _on_settings_back() -> void:
	_back_from_settings()


func _back_from_settings() -> void:
	if is_busy() or _settings == null:
		return
	if not _settings.can_commit():
		return
	_panel_swap_busy = true
	await _settings.close(true)
	_menu_mode.set_main()
	_main_panel.visible = true
	_refresh_continue_visibility()
	_refresh_endings_gallery()
	var settings_vis: int = _visible_options.find(Option.SETTINGS)
	if settings_vis >= 0:
		_main_nav.reset(settings_vis)
	_refresh_highlights()
	_panel_swap_busy = false


func _play_credits_from_menu() -> void:
	if is_busy() or _meta == null:
		if _meta == null:
			push_error("MainMenuHandler: credits need MetaProgress (call configure)")
		return
	_panel_swap_busy = true
	await _presentation.fade_to_black()
	_presentation.hide_menu_chrome()
	_menu_mode.set_credits()
	_focus_column = FocusColumn.MENU
	var instance: Node = _CREDITS_SCENE.instantiate()
	var credits: CreditsHandler = instance as CreditsHandler
	if credits == null:
		push_error("MainMenuHandler: credits scene invalid")
		if instance != null:
			instance.free()
		_menu_mode.set_main()
		_presentation.restore_menu_visuals()
		_refresh_endings_gallery()
		await _presentation.fade_from_black()
		_panel_swap_busy = false
		return
	_credits = credits
	credits.bind_object_token(_cancelable.object_token)
	# Sibling of Root — avoid nesting CanvasLayer under the menu layer.
	add_child(credits)
	# Credits are above the wipe (layer 101); keep wipe up until we reveal the menu.
	_presentation.ensure_covered()
	await credits.play(_meta, _save_coordinator, null, true)
	if is_instance_valid(credits):
		credits.queue_free()
	if _credits == credits:
		_credits = null
	_menu_mode.set_main()
	_presentation.restore_menu_visuals()
	_presentation.inject_sound_and_theme()
	_refresh_continue_visibility()
	_refresh_endings_gallery()
	_refresh_highlights()
	_presentation.ensure_covered()
	await _presentation.fade_from_black()
	_panel_swap_busy = false
	credits_finished.emit()


func _begin_quit() -> void:
	if _quitting:
		return
	_quitting = true
	_menu_mode.set_confirm()
	await _presentation.fade_to_black()
	_presentation.hide_menu_chrome()
	quit_confirmed.emit()


func _refresh_continue_visibility() -> void:
	var show_continue: bool = can_continue()
	_opt_continue.visible = show_continue
	_visible_options.clear()
	if show_continue:
		_visible_options.append(Option.CONTINUE)
	_visible_options.append(Option.NEW_GAME)
	_visible_options.append(Option.SETTINGS)
	_visible_options.append(Option.CREDITS)
	_visible_options.append(Option.DISCORD)
	_visible_options.append(Option.QUIT)
	_main_nav.clamp_to(_visible_options.size())


func _refresh_endings_gallery() -> void:
	if _endings_gallery == null:
		return
	_endings_gallery.bind_meta(_meta)
	_gallery_nav.clamp_to(_endings_gallery.icon_count())
	if not _endings_gallery.has_icons():
		_focus_column = FocusColumn.MENU


func _refresh_highlights() -> void:
	var labels: Array[Label] = [
		_opt_continue,
		_opt_new_game,
		_opt_settings,
		_opt_credits,
		_opt_discord,
		_opt_quit,
	]
	var animator: MenuOptionAnimator = _highlight.get_animator()
	var menu_focused: bool = (
		_menu_mode.is_main() and _focus_column == FocusColumn.MENU
	)
	for i: int in labels.size():
		var label: Label = labels[i]
		var highlighted: bool = false
		if menu_focused and label.visible:
			var vis: int = _visible_options.find(i)
			highlighted = vis == _main_nav.index
		animator.set_highlighted(label, highlighted)
	if _endings_gallery != null:
		var gallery_focused: bool = (
			_menu_mode.is_main()
			and _focus_column == FocusColumn.GALLERY
			and _endings_gallery.has_icons()
		)
		_highlight.apply_list(
			_endings_gallery.icon_controls(),
			_gallery_nav.index,
			gallery_focused,
		)
	if _menu_mode.is_confirm():
		_highlight.apply_list([_opt_no, _opt_yes], _confirm_nav.index, true)
	else:
		_highlight.snap_idle_list([_opt_no, _opt_yes])


func _update_hover_from_mouse(inputs: Dictionary) -> void:
	if is_busy() or not _menu_mode.is_main():
		if _menu_mode.is_confirm():
			_confirm_nav.update_hover_vertical(inputs, [_opt_no, _opt_yes], _refresh_highlights)
		return
	if not InputValue.bool_from_dict(inputs, Enums.InputKind.MOUSE_MOVED):
		return
	var mouse_pos: Vector2 = MenuHitTest.mouse_pos(inputs)
	if _endings_gallery != null and _endings_gallery.has_icons():
		var gallery_hit: int = MenuHitTest.index_at_point(
			_endings_gallery.icon_controls(),
			mouse_pos,
		)
		if gallery_hit >= 0:
			var changed: bool = (
				_focus_column != FocusColumn.GALLERY or _gallery_nav.index != gallery_hit
			)
			_focus_column = FocusColumn.GALLERY
			_gallery_nav.index = gallery_hit
			if changed:
				_refresh_highlights()
			return
	var labels: Array = _visible_option_labels()
	var menu_hit: int = MenuHitTest.index_at_point(labels, mouse_pos)
	if menu_hit >= 0:
		var changed_menu: bool = (
			_focus_column != FocusColumn.MENU or _main_nav.index != menu_hit
		)
		_focus_column = FocusColumn.MENU
		_main_nav.index = menu_hit
		if changed_menu:
			_refresh_highlights()


func _visible_option_labels() -> Array[Label]:
	var labels: Array[Label] = []
	for i: int in _visible_options.size():
		var label: Label = _label_for_option(_visible_options[i])
		if label != null:
			labels.append(label)
	return labels


func _label_for_option(option: int) -> Label:
	match option:
		Option.CONTINUE:
			return _opt_continue
		Option.NEW_GAME:
			return _opt_new_game
		Option.SETTINGS:
			return _opt_settings
		Option.CREDITS:
			return _opt_credits
		Option.DISCORD:
			return _opt_discord
		Option.QUIT:
			return _opt_quit
		_:
			return null
