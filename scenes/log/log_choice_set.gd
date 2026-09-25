class_name LogChoiceSet
extends PanelContainer
## History row for a choice beat: all options; picked lighter, others darker.


const _PICKED_MODULATE: Color = Color(0.98, 0.9, 0.7, 1.0)
const _OTHER_MODULATE: Color = Color(0.55, 0.48, 0.38, 0.75)

@onready var _options_box: VBoxContainer = %OptionsBox


func setup(options: PackedStringArray, chosen_index: int) -> void:
	if not is_node_ready():
		await ready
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

func _clear_options() -> void:
	for child: Node in _options_box.get_children():
		_options_box.remove_child(child)
		child.queue_free()
