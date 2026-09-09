class_name TransitionNodes
extends Control

@onready var _black_overlay: ColorRect = $BlackOverlay


func _ready() -> void:
	_prepare_black_overlay()


func get_nodes(id: Enums.TransitionId) -> Array:
	match id:
		Enums.TransitionId.FADE_TO_BLACK, Enums.TransitionId.FADE_FROM_BLACK:
			return [_black_overlay]
		_:
			push_error("TransitionNodes.get_nodes: no nodes for TransitionId %s." % id)
			return []


func _prepare_black_overlay() -> void:
	_black_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	_black_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black_overlay.offset_left = 0.0
	_black_overlay.offset_top = 0.0
	_black_overlay.offset_right = 0.0
	_black_overlay.offset_bottom = 0.0


func set_covered(covered: bool) -> void:
	_black_overlay.color.a = 1.0 if covered else 0.0
