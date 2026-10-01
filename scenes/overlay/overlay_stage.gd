class_name OverlayStage
extends CanvasLayer
## Stage overlays between background and actors (logo, holes, props).


const LAYER_ORDER: int = -75
const _CHROMA_SHADER: Shader = preload("res://scenes/overlay/overlay_chroma_key.gdshader")
## file_name → key Color (RGB). Empty = no key.
const _CHROMA_BY_FILE: Dictionary = {
	&"tittle_bg.png": Color(0.0, 0.72, 0.72, 1.0),
	&"bullet_hole.png": Color(0.0, 0.0, 0.0, 1.0),
}

var _cancelable := CancelableObject.new()
var _ref := RefObject.new()
## id → TextureRect
var _items: Dictionary = {}
## id → Tween
var _item_tweens: Dictionary = {}
var _root: Control
var _black: ColorRect


func _ready() -> void:
	layer = LAYER_ORDER
	_ref.setup(self, Enums.RefObjectName.OVERLAY_STAGE)
	_ref.register_ref()
	_ensure_root()
	_cancelable.ensure_bound(_on_cancelled)


func _exit_tree() -> void:
	_ref.unregister_ref()


func bind_object_token(parent_token: CancellationToken = null) -> void:
	_cancelable.bind(parent_token, _on_cancelled)


func _on_cancelled() -> void:
	clear()
	_ref.unregister_ref()
	if is_inside_tree():
		queue_free()


func show_black() -> void:
	_ensure_root()
	_ensure_black()
	_black.show()
	_black.modulate.a = 1.0
	_root.move_child(_black, 0)


func hide_black() -> void:
	if _black == null or not is_instance_valid(_black):
		return
	_black.hide()


func show_item(
	id: StringName,
	texture: Texture2D,
	z: int,
	pos: Vector2,
	scale_mul: float = 1.0,
	rot_deg: float = 0.0,
	file_name: StringName = &"",
) -> void:
	if id == &"":
		push_error("OverlayStage.show_item: id is empty")
		return
	if texture == null:
		push_error("OverlayStage.show_item: texture is null")
		return
	_ensure_root()
	var rect: TextureRect
	if _items.has(id):
		rect = _items[id] as TextureRect
	else:
		rect = TextureRect.new()
		rect.name = String(id)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP
		_root.add_child(rect)
		_items[id] = rect
	_kill_item_tween(id)
	rect.texture = texture
	rect.z_index = z
	rect.pivot_offset = texture.get_size() * 0.5
	rect.position = pos
	rect.scale = Vector2(scale_mul, scale_mul)
	rect.rotation_degrees = rot_deg
	rect.size = texture.get_size()
	rect.modulate.a = 1.0
	_apply_chroma(rect, file_name)
	rect.show()


func fade_in(id: StringName, duration_sec: float) -> void:
	await _fade_item(id, 0.0, 1.0, duration_sec, false)


func fade_out(id: StringName, duration_sec: float) -> void:
	await _fade_item(id, -1.0, 0.0, duration_sec, true)


func hide_item(id: StringName) -> void:
	_kill_item_tween(id)
	if not _items.has(id):
		return
	var rect: TextureRect = _items[id] as TextureRect
	if rect != null and is_instance_valid(rect):
		rect.queue_free()
	_items.erase(id)


func clear() -> void:
	var ids: Array[StringName] = []
	for id: StringName in _items:
		ids.append(id)
	for id: StringName in ids:
		hide_item(id)
	hide_black()


func _fade_item(
	id: StringName,
	from_a: float,
	to_a: float,
	duration_sec: float,
	free_when_done: bool,
) -> void:
	if not _items.has(id):
		push_error("OverlayStage._fade_item: unknown id %s" % id)
		return
	var rect: TextureRect = _items[id] as TextureRect
	if rect == null or not is_instance_valid(rect):
		_items.erase(id)
		push_error("OverlayStage._fade_item: rect invalid for %s" % id)
		return
	_kill_item_tween(id)
	if from_a >= 0.0:
		rect.modulate.a = from_a
	rect.show()
	if duration_sec <= 0.0:
		rect.modulate.a = to_a
		if free_when_done:
			hide_item(id)
		return
	var tween: Tween = create_tween()
	_item_tweens[id] = tween
	tween.tween_property(rect, "modulate:a", to_a, duration_sec)
	await tween.finished
	if _item_tweens.get(id) == tween:
		_item_tweens.erase(id)
	if free_when_done and _items.has(id):
		hide_item(id)


func _kill_item_tween(id: StringName) -> void:
	if not _item_tweens.has(id):
		return
	var tween: Tween = _item_tweens[id] as Tween
	_item_tweens.erase(id)
	if tween != null and is_instance_valid(tween):
		tween.kill()


func _apply_chroma(rect: TextureRect, file_name: StringName) -> void:
	if file_name == &"" or not _CHROMA_BY_FILE.has(file_name):
		rect.material = null
		return
	var key: Color = _CHROMA_BY_FILE[file_name] as Color
	var mat := ShaderMaterial.new()
	mat.shader = _CHROMA_SHADER
	mat.set_shader_parameter("key_color", Vector3(key.r, key.g, key.b))
	if file_name == &"bullet_hole.png":
		mat.set_shader_parameter("threshold", 0.12)
		mat.set_shader_parameter("softness", 0.08)
	rect.material = mat


func _ensure_black() -> ColorRect:
	if _black != null and is_instance_valid(_black):
		return _black
	var existing: Node = _root.get_node_or_null("BlackVoid")
	if existing is ColorRect:
		_black = existing as ColorRect
		return _black
	var rect := ColorRect.new()
	rect.name = "BlackVoid"
	rect.color = UiPalette.BLACK
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.z_index = -100
	rect.hide()
	_root.add_child(rect)
	_root.move_child(rect, 0)
	_black = rect
	return _black


func _ensure_root() -> Control:
	if _root != null and is_instance_valid(_root):
		return _root
	var existing: Node = get_node_or_null("Root")
	if existing is Control:
		_root = existing as Control
		return _root
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root = root
	return _root
