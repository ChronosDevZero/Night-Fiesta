class_name LogBubble
extends PanelContainer
## One spoken history row: speaker name + dialogue body (BBCode / rich text kept).


@onready var _speaker_label: Label = %SpeakerLabel
@onready var _body_label: RichTextLabel = %BodyLabel


func setup(speaker: String, body: String) -> void:
	if not is_node_ready():
		await ready
	_speaker_label.text = speaker
	_speaker_label.visible = not speaker.is_empty()
	_body_label.text = body
