class_name BackgroundStage
extends CanvasLayer
## Owns the stage background TextureRect. Creates it if missing, then applies textures.


const BACKGROUND_NODE_NAME: StringName = &"Background"

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
var _background_rect: TextureRect


func _ready() -> void:
	_ref.setup(self, Enums.RefObjectName.BACKGROUND_STAGE)
	_ref.register_ref()
	_ensure_background_rect()
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_ref.unregister_ref()


## Optional parent lifetime. Null → self-root (standalone).
func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func set_background(texture: Texture2D) -> void:
	var rect: TextureRect = _ensure_background_rect()
	rect.texture = texture
	rect.modulate.a = 1.0 if texture != null else 0.0


## Clear art so the stage reads as blank (caller usually sits under transition black).
func clear_background() -> void:
	set_background(null)


## Crossfade tent (or any bg) up from transparent. Instant if duration <= 0.
func fade_in_background(texture: Texture2D, duration_sec: float = 0.8) -> void:
	if texture == null:
		push_error("BackgroundStage.fade_in_background: texture is null")
		return
	var rect: TextureRect = _ensure_background_rect()
	rect.texture = texture
	if duration_sec <= 0.0:
		rect.modulate.a = 1.0
		return
	rect.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(rect, "modulate:a", 1.0, duration_sec)
	await tween.finished


func _ensure_background_rect() -> TextureRect:
	if _background_rect != null and is_instance_valid(_background_rect):
		return _background_rect
	var existing: Node = get_node_or_null(NodePath(String(BACKGROUND_NODE_NAME)))
	if existing is TextureRect:
		_background_rect = existing as TextureRect
		return _background_rect
	if existing != null:
		push_error(
			"BackgroundStage: node '%s' exists but is not a TextureRect"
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
