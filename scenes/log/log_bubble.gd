class_name LogBubble
extends PanelContainer
## One spoken history row: speaker name + dialogue body (BBCode / rich text kept).


@onready var _speaker_label: Label = %SpeakerLabel
@onready var _body_label: RichTextLabel = %BodyLabel
@onready var _replay_button: Button = %ReplayButton

var voice_file: StringName = &""
var voice_volume_db: float = 0.0
var _log_handler: LogHandler


func _ready() -> void:
	LogReplayButtonStyle.apply(_replay_button)
	_replay_button.pressed.connect(_on_replay_pressed)


func setup(
	speaker: String,
	body: String,
	voice: StringName = &"",
	log_handler: LogHandler = null,
	volume_db: float = 0.0,
) -> void:
	if not is_node_ready():
		await ready
	_log_handler = log_handler
	voice_file = voice
	voice_volume_db = volume_db
	_speaker_label.text = speaker
	_speaker_label.visible = not speaker.is_empty()
	_body_label.text = body
	_replay_button.visible = voice_file != &""


func apply_font_size(font_size: int) -> void:
	if not is_node_ready():
		call_deferred("apply_font_size", font_size)
		return
	_body_label.add_theme_font_size_override("normal_font_size", font_size)


func _on_replay_pressed() -> void:
	if voice_file == &"":
		return
	if _log_handler == null:
		push_error("LogBubble: LogHandler not set for replay")
		return
	_log_handler.replay_voice(voice_file, voice_volume_db)
