class_name BackgroundHandler
extends CanvasLayer
## Owns the stage background TextureRect. Creates it if missing, then applies textures.


const BACKGROUND_NODE_NAME: StringName = &"Background"

var _background_rect: TextureRect


func _ready() -> void:
	_ensure_background_rect()


func set_background(texture: Texture2D) -> void:
	if texture == null:
		push_error("BackgroundHandler.set_background: texture is null")
		return
	var rect: TextureRect = _ensure_background_rect()
	rect.texture = texture


func _ensure_background_rect() -> TextureRect:
	if _background_rect != null and is_instance_valid(_background_rect):
		return _background_rect
	var existing: Node = get_node_or_null(NodePath(String(BACKGROUND_NODE_NAME)))
	if existing is TextureRect:
		_background_rect = existing as TextureRect
		return _background_rect
	if existing != null:
		push_error(
			"BackgroundHandler: node '%s' exists but is not a TextureRect"
			% BACKGROUND_NODE_NAME
		)
		existing.queue_free()
	var rect := TextureRect.new()
	rect.name = String(BACKGROUND_NODE_NAME)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	move_child(rect, 0)
	_background_rect = rect
	return _background_rect
