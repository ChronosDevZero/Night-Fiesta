class_name ActorStageSlots
extends RefCounted
## On-stage TextureRect map + layout/meta. Handler/runner own lifetime policy.


const META_SLOT: StringName = &"actor_slot"
const META_ZOOM: StringName = &"actor_zoom"
const META_BASE: StringName = &"actor_base"

var _host: CanvasLayer
var _stage: Dictionary[StringName, TextureRect] = {}


func _init(host: CanvasLayer) -> void:
	_host = host


func clear() -> void:
	var rects: Array[TextureRect] = []
	for file_name: StringName in _stage.keys():
		rects.append(_stage[file_name])
	_stage.clear()
	for rect: TextureRect in rects:
		if is_instance_valid(rect):
			rect.queue_free()


func is_on_stage(file_name: StringName) -> bool:
	if not _stage.has(file_name):
		return false
	return is_instance_valid(_stage[file_name])


func get_on_stage_count() -> int:
	return _stage.size()


func get_stage_rect(file_name: StringName) -> TextureRect:
	if not is_on_stage(file_name):
		return null
	return _stage[file_name]


func has_key(file_name: StringName) -> bool:
	return _stage.has(file_name)


func get_rect(file_name: StringName) -> TextureRect:
	return _stage[file_name]


func erase(file_name: StringName) -> void:
	_stage.erase(file_name)


func put(file_name: StringName, rect: TextureRect) -> void:
	_stage[file_name] = rect


## Prefer the more opaque occupant when two rects briefly share a slot mid-crossfade.
func find_file_on_slot(slot: Enums.ActorSlot) -> StringName:
	var best_key: StringName = &""
	var best_alpha: float = -1.0
	for key: StringName in _stage.keys():
		var rect: TextureRect = _stage[key]
		if not is_instance_valid(rect):
			continue
		if int(rect.get_meta(META_SLOT, Enums.ActorSlot.NONE)) != slot:
			continue
		var alpha: float = rect.modulate.a
		if alpha > best_alpha:
			best_alpha = alpha
			best_key = key
	return best_key


## Fade-out may pass a base file after an expression swap.
func resolve_stage_key(file_name: StringName) -> StringName:
	if _stage.has(file_name) and is_instance_valid(_stage[file_name]):
		return file_name
	for key: StringName in _stage.keys():
		var rect: TextureRect = _stage[key]
		if not is_instance_valid(rect):
			continue
		if rect.get_meta(META_BASE, &"") == file_name:
			return key
	return &""


func ensure_rect(file_name: StringName) -> TextureRect:
	if _stage.has(file_name):
		var existing: TextureRect = _stage[file_name]
		if is_instance_valid(existing):
			return existing
		_stage.erase(file_name)
	var rect: TextureRect = make_rect(file_name)
	_host.add_child(rect)
	_stage[file_name] = rect
	return rect


func make_rect(file_name: StringName) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = String(file_name).get_basename()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Layout helper already picked an aspect-correct size; scale texture to fill it.
	# STRETCH_KEEP would draw native pixels at the top-left and leave empty space below.
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	return rect


func set_rect_meta(
	rect: TextureRect,
	slot: Enums.ActorSlot,
	zoom: float,
	base_file: StringName,
) -> void:
	rect.set_meta(META_SLOT, slot)
	rect.set_meta(META_ZOOM, zoom)
	rect.set_meta(META_BASE, base_file)


func layout_rect(rect: TextureRect, slot: Enums.ActorSlot, zoom: float) -> void:
	var texture: Texture2D = rect.texture
	if texture == null:
		return
	var viewport_size: Vector2 = ActorLayoutHelper.DEFAULT_VIEWPORT
	var viewport: Viewport = _host.get_viewport()
	if viewport != null:
		var visible_size: Vector2 = viewport.get_visible_rect().size
		if visible_size.x > 0.0 and visible_size.y > 0.0:
			viewport_size = visible_size
	var laid_out: Rect2 = ActorLayoutHelper.layout_rect(
		viewport_size,
		slot,
		texture.get_size(),
		zoom,
	)
	if laid_out.size.x <= 0.0 or laid_out.size.y <= 0.0:
		push_error("ActorStageSlots.layout_rect: layout failed for %s" % rect.name)
		return
	rect.position = laid_out.position
	rect.size = laid_out.size
