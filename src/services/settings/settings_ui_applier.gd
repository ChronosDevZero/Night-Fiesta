class_name SettingsUiApplier
extends RefCounted
## Applies committed UI/text settings to live balloon / log chrome.


static func apply_dialogue_box(box: Control, label: DialogueLabel, values: SettingsValues) -> void:
	if values == null:
		push_error("SettingsUiApplier.apply_dialogue_box: values is null")
		return
	if box != null:
		box.scale = Vector2.ONE * values.dialogue_scale
		_pivot_bottom_center(box)
	if label != null:
		var size: int = values.dialogue_font_size
		# Keep italic / bold faces at the same size — only overriding normal
		# leaves italics on the theme default (looks smaller).
		label.add_theme_font_size_override("normal_font_size", size)
		label.add_theme_font_size_override("bold_font_size", size)
		label.add_theme_font_size_override("italics_font_size", size)
		label.add_theme_font_size_override("bold_italics_font_size", size)
		label.seconds_per_step = values.seconds_per_step()


static func apply_choices_host(host: Control, menu: DialogueResponsesMenu, values: SettingsValues) -> void:
	if values == null:
		push_error("SettingsUiApplier.apply_choices_host: values is null")
		return
	if host != null:
		host.scale = Vector2.ONE * values.choices_scale
		_pivot_center(host)
	if menu == null:
		return
	_apply_choice_label_font(_template_label(menu), values.choices_font_size)
	for item: Variant in menu.get_menu_items():
		var control: Control = item as Control
		if control == null:
			continue
		_apply_choice_label_font(control.get_node_or_null("Label") as Label, values.choices_font_size)


static func apply_log_panel(panel: Control, values: SettingsValues) -> void:
	if values == null:
		push_error("SettingsUiApplier.apply_log_panel: values is null")
		return
	if panel == null:
		return
	panel.scale = Vector2.ONE * values.log_scale
	_pivot_center(panel)


static func apply_log_bubble(bubble: LogBubble, values: SettingsValues) -> void:
	if values == null or bubble == null:
		return
	bubble.apply_font_size(values.log_font_size)


static func apply_log_choice_set(choice_set: LogChoiceSet, values: SettingsValues) -> void:
	if values == null or choice_set == null:
		return
	choice_set.apply_font_size(values.log_font_size)


static func refresh_dialogue_pivot(box: Control) -> void:
	_pivot_bottom_center(box)


static func refresh_center_pivot(control: Control) -> void:
	_pivot_center(control)


static func _apply_choice_label_font(label: Label, font_size: int) -> void:
	if label == null:
		return
	label.add_theme_font_size_override("font_size", font_size)


static func _template_label(menu: DialogueResponsesMenu) -> Label:
	if menu == null or menu.response_template == null:
		return null
	return menu.response_template.get_node_or_null("Label") as Label


static func _pivot_bottom_center(control: Control) -> void:
	if control == null:
		return
	control.pivot_offset = Vector2(control.size.x * 0.5, control.size.y)


static func _pivot_center(control: Control) -> void:
	if control == null:
		return
	control.pivot_offset = control.size * 0.5
