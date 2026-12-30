class_name CreditsColumnBuilder
extends RefCounted
## Builds the credits VBox from [CreditsCatalogFactory] (logo, sections, links, thanks).


const _ExternalLink := preload("res://src/common/external_link.gd")
const LOGO_FILE: StringName = &"tittle_bg.png"
const _LOGO_MAX_H: float = 200.0
const _SECTION_SIZE: int = 28
const _ROLE_SIZE: int = 20
const _NAME_SIZE: int = 26
const _THANKS_SIZE: int = 34
const _ROW_SEP: int = 8
const _BLOCK_SEP: int = 36
const _ROLE_NAME_GAP: float = 24.0
const _DIVIDER_WIDTH: float = 420.0
const _DIVIDER_THICKNESS: float = 1.0


var _host: Node
var _column: VBoxContainer
var _thanks_row: Control


func _init(host: Node, column: VBoxContainer) -> void:
	_host = host
	_column = column


func get_thanks_row() -> Control:
	return _thanks_row


func clear() -> void:
	_thanks_row = null
	if _column == null:
		return
	while _column.get_child_count() > 0:
		var child: Node = _column.get_child(0)
		_column.remove_child(child)
		child.free()


func build() -> Control:
	clear()
	_column.alignment = BoxContainer.ALIGNMENT_BEGIN
	_column.add_theme_constant_override("separation", _ROW_SEP)
	_column.add_child(_make_logo())
	_column.add_child(_make_spacer(_BLOCK_SEP))
	_column.add_child(_make_divider_rule())
	_column.add_child(_make_spacer(18.0))
	var items: Array[CreditsItem] = CreditsCatalogFactory.build()
	for item: CreditsItem in items:
		match item.kind:
			CreditsItem.Kind.DIVIDER:
				_column.add_child(_make_spacer(_BLOCK_SEP * 0.55))
				_column.add_child(_make_divider_rule())
				_column.add_child(_make_spacer(_BLOCK_SEP * 0.55))
			CreditsItem.Kind.SECTION:
				_column.add_child(_make_section_header(item.role))
				_column.add_child(_make_spacer(14.0))
			CreditsItem.Kind.PERSON:
				if item.role.is_empty():
					_column.add_child(_make_centered_name(item.display_name, item.url))
				else:
					_column.add_child(_make_role_name_row(item.role, item.display_name, item.url))
				_column.add_child(_make_spacer(8.0))
			CreditsItem.Kind.THANKS_FOR_PLAYING:
				_column.add_child(_make_spacer(_BLOCK_SEP))
				_column.add_child(_make_divider_rule())
				_column.add_child(_make_spacer(_BLOCK_SEP))
				var thanks: Label = _make_label(
					item.display_name,
					_THANKS_SIZE,
					UiPalette.GOLD,
					true,
				)
				_column.add_child(thanks)
				_thanks_row = thanks
			_:
				push_error("CreditsColumnBuilder: unknown CreditsItem.Kind")
	return _thanks_row


func _make_logo() -> Control:
	var host := CenterContainer.new()
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = AssetLibrary.load_asset(LOGO_FILE) as Texture2D
	if tex == null:
		push_error("CreditsColumnBuilder: failed to load %s" % LOGO_FILE)
		return host
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex_size: Vector2 = tex.get_size()
	var scale: float = 1.0
	if tex_size.y > 1.0:
		scale = minf(1.0, _LOGO_MAX_H / tex_size.y)
	rect.custom_minimum_size = Vector2(tex_size.x * scale, tex_size.y * scale)
	host.add_child(rect)
	return host


func _make_section_header(title: String) -> Control:
	var host := VBoxContainer.new()
	host.alignment = BoxContainer.ALIGNMENT_CENTER
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.add_theme_constant_override("separation", 6)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_make_label(title.to_upper(), _SECTION_SIZE, UiPalette.GOLD, true))
	host.add_child(_make_short_rule())
	return host


func _make_divider_rule() -> Control:
	var host := CenterContainer.new()
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(_DIVIDER_WIDTH, _DIVIDER_THICKNESS)
	rule.color = Color(UiPalette.GOLD_REST.r, UiPalette.GOLD_REST.g, UiPalette.GOLD_REST.b, 0.55)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(rule)
	return host


func _make_short_rule() -> Control:
	var host := CenterContainer.new()
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(72.0, 1.0)
	rule.color = Color(UiPalette.GOLD.r, UiPalette.GOLD.g, UiPalette.GOLD.b, 0.75)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(rule)
	return host


func _make_label(text: String, size: int, color: Color, center: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _make_spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	return spacer


func _make_role_name_row(role: String, display_name: String, url: String) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", int(_ROLE_NAME_GAP))
	var role_label := Label.new()
	role_label.text = role
	role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	role_label.add_theme_color_override("font_color", UiPalette.CREAM)
	role_label.add_theme_font_size_override("font_size", _ROLE_SIZE)
	role_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(role_label)
	row.add_child(_make_name_label(display_name, url, HORIZONTAL_ALIGNMENT_LEFT, true))
	return row


func _make_centered_name(display_name: String, url: String) -> Control:
	# Full-width centered label — CenterContainer + SHRINK + autowrap collapses
	# each special-thanks name into a vertical letter stack.
	return _make_name_label(display_name, url, HORIZONTAL_ALIGNMENT_CENTER, true)


func _make_name_label(
	display_name: String,
	url: String,
	alignment: HorizontalAlignment,
	expand_fill: bool,
) -> Label:
	var label := Label.new()
	label.text = display_name
	label.horizontal_alignment = alignment
	label.add_theme_color_override("font_color", UiPalette.GOLD)
	label.add_theme_font_size_override("font_size", _NAME_SIZE)
	# Autowrap only when the label has a real width (role/name expand columns).
	label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART if expand_fill else TextServer.AUTOWRAP_OFF
	)
	if expand_fill:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if url.is_empty():
		return label
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.focus_mode = Control.FOCUS_NONE
	label.gui_input.connect(_on_credit_name_gui_input.bind(label, url))
	label.mouse_entered.connect(_on_credit_name_hover.bind(label, true))
	label.mouse_exited.connect(_on_credit_name_hover.bind(label, false))
	return label


func _on_credit_name_hover(label: Label, hovered: bool) -> void:
	if label == null or not is_instance_valid(label):
		return
	label.add_theme_color_override(
		"font_color",
		UiPalette.RED if hovered else UiPalette.GOLD,
	)


func _on_credit_name_gui_input(event: InputEvent, label: Label, url: String) -> void:
	if label == null or url.is_empty():
		return
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null or not mouse.pressed:
		return
	if mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if _host == null or not is_instance_valid(_host):
		return
	_ExternalLink.open(url, _host.get_tree())
