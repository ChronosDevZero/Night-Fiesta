class_name SettingsUiPreview
extends RefCounted
## Disposable UI-scale preview under Settings: dim + dummy dialogue / log / choices.


enum Kind { NONE, DIALOGUE, LOG, CHOICES }

const _TEX_DIALOGUE: Texture2D = preload("res://assets/ui/dialogue_box.png")
const _TEX_NAME_LINE: Texture2D = preload("res://assets/ui/dialogue_box_line.png")
const _TEX_CHOICE: Texture2D = preload("res://assets/ui/choice_box.png")
const _TEX_LOG: Texture2D = preload("res://assets/ui/log_bg.png")
const _LOG_CHOICE_SET: PackedScene = preload("res://scenes/log/log_choice_set.tscn")
const _LOG_BUBBLE: PackedScene = preload("res://scenes/log/log_bubble.tscn")
const _DIALOGUE_ART_ASPECT: float = 339.0 / 1774.0
const _CHOICE_ART_ASPECT: float = 70.0 / 593.0
const _CHOICE_WIDTH: float = 480.0
const _DIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.88)
## Intro deal — first spoken lines.
const _PREVIEW_SPEAKER: String = "Cia"
const _PREVIEW_DIALOGUE: String = "Medical supplies. I'll make it worth your while."
const _PREVIEW_LOG_SPEAKER_A: String = "Cia"
const _PREVIEW_LOG_BODY_A: String = "Medical supplies. I'll make it worth your while."
const _PREVIEW_LOG_SPEAKER_B: String = "Medium"
const _PREVIEW_LOG_BODY_B: String = "I'll bet you'd like a place to hide, too?"
const _PREVIEW_CHOICES: Array[String] = [
	"Age, please.",
	"Occupation?",
	"Place of birth?",
]
const _PREVIEW_LOG_CHOICE_PICKED: int = 0
const _PREVIEW_LOG_FONT: int = 16

var _layer: Control
var _dim: ColorRect
var _stage: Control
var _current_root: Control
var _kind: int = Kind.NONE


func mount(parent: Control) -> void:
	if _layer != null:
		return
	_layer = Control.new()
	_layer.name = "UiPreviewLayer"
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.visible = false
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.color = _DIM_COLOR
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_dim)
	_layer.add_child(_stage)
	parent.add_child(_layer)
	parent.move_child(_layer, 0)


func show_kind(kind: int, scale: float) -> void:
	if _layer == null:
		return
	if kind == Kind.NONE:
		hide_preview()
		return
	if kind != _kind:
		_clear_stage()
		_kind = kind
		_current_root = _build_root(kind)
		if _current_root != null:
			_stage.add_child(_current_root)
	_layer.visible = true
	_apply_scale(scale)


func set_preview_scale(scale: float) -> void:
	if _kind == Kind.NONE or _current_root == null:
		return
	_apply_scale(scale)


func hide_preview() -> void:
	_kind = Kind.NONE
	_clear_stage()
	if _layer != null:
		_layer.visible = false


func _apply_scale(scale: float) -> void:
	if _current_root == null:
		return
	var clamped: float = clampf(scale, SettingsDefaults.UI_SCALE_MIN, SettingsDefaults.UI_SCALE_MAX)
	_current_root.scale = Vector2.ONE * clamped
	_refresh_pivot()


func _refresh_pivot() -> void:
	if _current_root == null:
		return
	match _kind:
		Kind.DIALOGUE:
			_current_root.pivot_offset = Vector2(_current_root.size.x * 0.5, _current_root.size.y)
		Kind.LOG, Kind.CHOICES:
			_current_root.pivot_offset = _current_root.size * 0.5
		_:
			_current_root.pivot_offset = Vector2.ZERO


func _clear_stage() -> void:
	_current_root = null
	if _stage == null:
		return
	for child: Node in _stage.get_children():
		child.queue_free()


func _build_root(kind: int) -> Control:
	match kind:
		Kind.DIALOGUE:
			return _build_dialogue_preview()
		Kind.LOG:
			return _build_log_preview()
		Kind.CHOICES:
			return _build_choices_preview()
		_:
			return null


func _build_dialogue_preview() -> Control:
	var box := Control.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.anchor_left = 0.1
	box.anchor_right = 0.9
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -320.0
	box.offset_bottom = 0.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := TextureRect.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.texture = _TEX_DIALOGUE
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 96)
	margin.add_theme_constant_override("margin_top", 64)
	margin.add_theme_constant_override("margin_right", 96)
	margin.add_theme_constant_override("margin_bottom", 48)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var speaker := Label.new()
	speaker.text = _PREVIEW_SPEAKER
	speaker.add_theme_color_override("font_color", UiPalette.GOLD)
	speaker.add_theme_font_size_override("font_size", 22)
	var name_line := TextureRect.new()
	name_line.texture = _TEX_NAME_LINE
	name_line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	name_line.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	name_line.custom_minimum_size = Vector2(0, 8)
	name_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body := Label.new()
	body.text = _PREVIEW_DIALOGUE
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", UiPalette.CREAM)
	body.add_theme_font_size_override("font_size", 24)
	column.add_child(speaker)
	column.add_child(name_line)
	column.add_child(body)
	margin.add_child(column)
	box.add_child(frame)
	box.add_child(margin)
	box.resized.connect(func() -> void: _fit_dialogue_height(box))
	# Layout may not fire resized until next frame; force aspect fit once.
	if _layer != null and _layer.is_inside_tree():
		_layer.get_tree().process_frame.connect(
			func() -> void:
				if is_instance_valid(box):
					_fit_dialogue_height(box),
			CONNECT_ONE_SHOT,
		)
	return box


func _fit_dialogue_height(box: Control) -> void:
	if box == null or box.size.x <= 1.0:
		return
	box.offset_top = -(box.size.x * _DIALOGUE_ART_ASPECT)
	box.offset_bottom = 0.0
	_refresh_pivot()


func _build_log_preview() -> Control:
	var panel := Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var host := AspectRatioContainer.new()
	host.anchor_left = 0.15
	host.anchor_right = 0.85
	host.anchor_top = 0.0
	host.anchor_bottom = 1.0
	host.offset_top = 36.0
	host.offset_bottom = -36.0
	host.ratio = 1.712963
	host.stretch_mode = AspectRatioContainer.STRETCH_FIT
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := Control.new()
	paper.clip_contents = true
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := TextureRect.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.texture = _TEX_LOG
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_top", 72)
	margin.add_theme_constant_override("margin_right", 120)
	margin.add_theme_constant_override("margin_bottom", 72)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Conversation log"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UiPalette.GOLD_REST)
	title.add_theme_font_size_override("font_size", 20)
	column.add_child(title)
	_add_log_bubble_preview(column, _PREVIEW_LOG_SPEAKER_A, _PREVIEW_LOG_BODY_A)
	_add_log_bubble_preview(column, _PREVIEW_LOG_SPEAKER_B, _PREVIEW_LOG_BODY_B)
	var choice_set: LogChoiceSet = _LOG_CHOICE_SET.instantiate() as LogChoiceSet
	if choice_set == null:
		push_error("SettingsUiPreview: LogChoiceSet instantiate failed")
	else:
		choice_set.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(choice_set)
		var options := PackedStringArray()
		for line: String in _PREVIEW_CHOICES:
			options.append(line)
		_fill_log_choice_preview(choice_set, options)
	margin.add_child(column)
	paper.add_child(frame)
	paper.add_child(margin)
	host.add_child(paper)
	panel.add_child(host)
	return panel


func _add_log_bubble_preview(column: VBoxContainer, speaker: String, body: String) -> void:
	var bubble: LogBubble = _LOG_BUBBLE.instantiate() as LogBubble
	if bubble == null:
		push_error("SettingsUiPreview: LogBubble instantiate failed")
		return
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(bubble)
	_fill_log_bubble_preview(bubble, speaker, body)


func _fill_log_bubble_preview(bubble: LogBubble, speaker: String, body: String) -> void:
	if bubble == null:
		return
	if not bubble.is_node_ready():
		bubble.ready.connect(
			func() -> void:
				if is_instance_valid(bubble):
					_fill_log_bubble_preview(bubble, speaker, body),
			CONNECT_ONE_SHOT,
		)
		return
	bubble.setup(speaker, body)
	bubble.apply_font_size(_PREVIEW_LOG_FONT)


func _fill_log_choice_preview(choice_set: LogChoiceSet, options: PackedStringArray) -> void:
	if choice_set == null:
		return
	if not choice_set.is_node_ready():
		choice_set.ready.connect(
			func() -> void:
				if is_instance_valid(choice_set):
					_fill_log_choice_preview(choice_set, options),
			CONNECT_ONE_SHOT,
		)
		return
	choice_set.setup(options, _PREVIEW_LOG_CHOICE_PICKED)
	choice_set.apply_font_size(_PREVIEW_LOG_FONT)


func _build_choices_preview() -> Control:
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var texts: Array[String] = _PREVIEW_CHOICES.duplicate()
	var widest: float = _CHOICE_WIDTH
	for line: String in texts:
		var row: Control = _build_choice_row(line)
		widest = maxf(widest, row.custom_minimum_size.x)
		menu.add_child(row)
	menu.custom_minimum_size = Vector2(widest, 0.0)
	host.add_child(menu)
	host.resized.connect(func() -> void: _center_choices_menu(host, menu))
	return host


func _build_choice_row(text: String) -> Control:
	const PAD_X: float = 110.0
	const PAD_Y: float = 20.0
	const WIDTH_MAX: float = 900.0
	var font_size: int = 20
	var text_w: float = _CHOICE_WIDTH - PAD_X
	var font: Font = ThemeDB.fallback_font
	if font != null:
		text_w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var width: float = clampf(text_w + PAD_X, _CHOICE_WIDTH, WIDTH_MAX)
	var aspect_h: float = width * _CHOICE_ART_ASPECT
	var height: float = aspect_h
	if font != null:
		var text_h: float = font.get_multiline_string_size(
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			maxf(width - PAD_X, 1.0),
			font_size
		).y
		height = maxf(aspect_h, text_h + PAD_Y)
	var row := Control.new()
	row.custom_minimum_size = Vector2(width, height)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := TextureRect.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.texture = _TEX_CHOICE
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 55.0
	label.offset_top = 10.0
	label.offset_right = -55.0
	label.offset_bottom = -10.0
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", UiPalette.GOLD)
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)
	row.add_child(label)
	return row


func _center_choices_menu(host: Control, menu: Control) -> void:
	if host == null or menu == null:
		return
	menu.position = Vector2(
		(host.size.x - menu.size.x) * 0.5,
		(host.size.y - menu.size.y) * 0.5,
	)
	_refresh_pivot()
