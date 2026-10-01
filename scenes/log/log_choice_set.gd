class_name LogChoiceSet
extends PanelContainer
## History row for a choice beat: all options; picked lighter, others darker.


const _PICKED_MODULATE: Color = UiPalette.RED
const _OTHER_MODULATE: Color = Color(0.55, 0.45, 0.2, 0.75)

@onready var _options_box: VBoxContainer = %OptionsBox
@onready var _replay_button: Button = %ReplayButton

var voice_file: StringName = &""
var voice_volume_db: float = 0.0
var _log_handler: LogHandler


func _ready() -> void:
	LogReplayButtonStyle.apply(_replay_button)
	if not _replay_button.pressed.is_connected(_on_replay_pressed):
		_replay_button.pressed.connect(_on_replay_pressed)


func setup(
	options: PackedStringArray,
	chosen_index: int,
	voice: StringName = &"",
	log_handler: LogHandler = null,
	volume_db: float = 0.0,
) -> void:
	if not is_node_ready():
		await ready
	_log_handler = log_handler
	voice_file = voice
	voice_volume_db = volume_db
	_replay_button.visible = voice_file != &""
	_clear_options()
	for i: int in options.size():
		var option := Label.new()
		option.text = options[i]
		option.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == chosen_index:
			option.modulate = _PICKED_MODULATE
		else:
			option.modulate = _OTHER_MODULATE
		_options_box.add_child(option)


func set_voice(
	voice: StringName,
	log_handler: LogHandler = null,
	volume_db: float = 0.0,
) -> void:
	if not is_node_ready():
		await ready
	voice_file = voice
	voice_volume_db = volume_db
	if log_handler != null:
		_log_handler = log_handler
	_replay_button.visible = voice_file != &""


func apply_font_size(font_size: int) -> void:
	if not is_node_ready():
		call_deferred("apply_font_size", font_size)
		return
	for child: Node in _options_box.get_children():
		var label: Label = child as Label
		if label == null:
			continue
		label.add_theme_font_size_override("font_size", font_size)


func _on_replay_pressed() -> void:
	if voice_file == &"":
		return
	if _log_handler == null:
		push_error("LogChoiceSet: LogHandler not set for replay")
		return
	_log_handler.replay_voice(voice_file, voice_volume_db)


func _clear_options() -> void:
	for child: Node in _options_box.get_children():
		_options_box.remove_child(child)
		child.queue_free()
