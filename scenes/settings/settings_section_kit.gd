class_name SettingsSectionKit
extends RefCounted
## Builds the four settings tab sections for [SettingsHandler].


var input: SettingsInputSection
var sound: SettingsSoundSection
var ui: SettingsUiSection
var text: SettingsTextSection


func build(
	host: Control,
	animator: MenuOptionAnimator,
	get_draft: Callable,
	refresh_highlights: Callable,
	set_panel_preview_mode: Callable,
	ui_should_keep_panel_soft: Callable,
	text_should_keep_panel_soft: Callable,
) -> void:
	input = SettingsInputSection.new()
	input.setup(
		host,
		animator,
		get_draft,
		refresh_highlights,
		host.get_node("%BindRows") as VBoxContainer,
		host.get_node("%OptRestoreInput") as Label,
		host.get_node("%DupeWarning") as Label,
		host.get_node("%RebindModal") as Control,
		host.get_node("%ModalTitle") as Label,
		host.get_node("%ModalLastKey") as Label,
		host.get_node("%ModalCancel") as Label,
		host.get_node("%ModalConfirm") as Label,
	)
	sound = SettingsSoundSection.new()
	sound.setup(
		animator,
		get_draft,
		refresh_highlights,
		host.get_node("%SoundRows") as VBoxContainer,
		host.get_node("%OptRestoreSound") as Label,
		host,
	)
	ui = SettingsUiSection.new()
	ui.setup(
		animator,
		get_draft,
		refresh_highlights,
		set_panel_preview_mode,
		ui_should_keep_panel_soft,
		host.get_node("%UiRows") as VBoxContainer,
		host.get_node("%OptRestoreUi") as Label,
		host,
	)
	text = SettingsTextSection.new()
	text.setup(
		animator,
		get_draft,
		refresh_highlights,
		set_panel_preview_mode,
		text_should_keep_panel_soft,
		host.get_node("%TextRows") as VBoxContainer,
		host.get_node("%OptRestoreText") as Label,
		host.get_node("%TextPreviewBox") as Control,
		host.get_node("%TextPreviewCaption") as Label,
		host.get_node("%TextPreviewSample") as Label,
		host.get_node("%TextPreviewReplay") as Button,
	)


func build_rows() -> void:
	input.build_rows()
	sound.build_rows()
	ui.build_rows()
	text.build_rows()


func clear_closed() -> void:
	input.reset_body()
	input.clear_rebind_state()
	sound.reset_body()
	sound.clear_scrub()
	ui.clear_closed()
	text.clear_closed()
