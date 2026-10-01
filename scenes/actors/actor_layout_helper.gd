class_name ActorLayoutHelper
extends RefCounted
## Height-fit layout for actor sprites. [param zoom] is roughly screen-height
## fraction (1.0 = full viewport height). Texture bottom sits on the viewport bottom.


const DEFAULT_VIEWPORT: Vector2 = Vector2(1920.0, 1080.0)
const _SLOT_WIDTH_FRAC: float = 0.42
const _LEFT_X_FRAC: float = 0.0
const _CENTER_X_FRAC: float = 0.29
const _RIGHT_X_FRAC: float = 0.58


static func layout_rect(
	viewport_size: Vector2,
	slot: Enums.ActorSlot,
	texture_size: Vector2,
	zoom: float = 1.0,
) -> Rect2:
	var vp: Vector2 = viewport_size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = DEFAULT_VIEWPORT
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		push_error("ActorLayoutHelper.layout_rect: invalid texture_size %s" % texture_size)
		return Rect2()
	if zoom <= 0.0:
		push_error("ActorLayoutHelper.layout_rect: zoom must be > 0 (got %s)" % zoom)
		return Rect2()
	var band: Rect2 = _slot_band(vp, slot)
	# Height-fit so same zoom ≈ same on-screen height across canvas widths
	# (expression swaps stay stable). Zoom scales that fit (typically 0.65–0.75).
	var height_fit: float = band.size.y / texture_size.y
	var drawn: Vector2 = texture_size * height_fit * zoom
	var pos_x: float = band.position.x + (band.size.x - drawn.x) * 0.5
	var pos_y: float = vp.y - drawn.y
	return Rect2(pos_x, pos_y, drawn.x, drawn.y)


static func _slot_band(viewport_size: Vector2, slot: Enums.ActorSlot) -> Rect2:
	var width: float = viewport_size.x * _SLOT_WIDTH_FRAC
	var height: float = viewport_size.y
	match slot:
		Enums.ActorSlot.LEFT:
			return Rect2(viewport_size.x * _LEFT_X_FRAC, 0.0, width, height)
		Enums.ActorSlot.RIGHT:
			return Rect2(viewport_size.x * _RIGHT_X_FRAC, 0.0, width, height)
		Enums.ActorSlot.CENTER:
			return Rect2(viewport_size.x * _CENTER_X_FRAC, 0.0, width, height)
		_:
			return Rect2(viewport_size.x * _CENTER_X_FRAC, 0.0, width, height)
