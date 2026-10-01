class_name MainMenuEndingsGallery
extends Control
## Right-side ending badge stack. Locked endings stay hidden.


signal ending_activated(ending_id: Enums.EndingId)

## Display size — tweak after playtest.
const ICON_SIZE: float = 120.0
const SEPARATION: float = 18.0

const _ORDER: Array[int] = [
	Enums.EndingId.SACRIFICE,
	Enums.EndingId.SINNER,
	Enums.EndingId.ESCAPE,
	Enums.EndingId.APOCALYPSE,
]

const _ICON_FILES: Dictionary = {
	Enums.EndingId.SACRIFICE: &"badge_sacrifice_ending_icon.png",
	Enums.EndingId.SINNER: &"badge_sinner_ending_icon.png",
	Enums.EndingId.ESCAPE: &"badge_escape_ending_icon.png",
	Enums.EndingId.APOCALYPSE: &"badge_apocalypse_ending_icon.png",
}

@onready var _stack: VBoxContainer = %EndingsStack

var _meta: MetaProgress
var _icons: Array[TextureRect] = []
var _ending_ids: Array[int] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _stack != null:
		_stack.add_theme_constant_override("separation", int(SEPARATION))
		_stack.alignment = BoxContainer.ALIGNMENT_CENTER


func bind_meta(meta: MetaProgress) -> void:
	_meta = meta
	refresh()


func refresh() -> void:
	_clear_icons()
	if _stack == null or _meta == null:
		visible = false
		return
	for ending_value: int in _ORDER:
		var ending_id: Enums.EndingId = ending_value as Enums.EndingId
		if not _meta.has_ending(ending_id):
			continue
		var icon: TextureRect = _make_icon(ending_id)
		if icon == null:
			continue
		_stack.add_child(icon)
		_icons.append(icon)
		_ending_ids.append(int(ending_id))
	visible = not _icons.is_empty()


func has_icons() -> bool:
	return not _icons.is_empty()


func icon_count() -> int:
	return _icons.size()


func icon_controls() -> Array:
	var out: Array = []
	for icon: TextureRect in _icons:
		out.append(icon)
	return out


func ending_at(index: int) -> Enums.EndingId:
	if index < 0 or index >= _ending_ids.size():
		return Enums.EndingId.NONE
	return _ending_ids[index] as Enums.EndingId


func activate_at(index: int) -> void:
	var ending_id: Enums.EndingId = ending_at(index)
	if ending_id == Enums.EndingId.NONE:
		return
	ending_activated.emit(ending_id)


func _make_icon(ending_id: Enums.EndingId) -> TextureRect:
	var file_name: StringName = _ICON_FILES.get(ending_id, &"") as StringName
	if file_name == &"":
		push_error("MainMenuEndingsGallery: no icon for ending %s" % ending_id)
		return null
	var texture: Texture2D = AssetLibrary.load_asset(file_name) as Texture2D
	if texture == null:
		push_error("MainMenuEndingsGallery: failed to load %s" % file_name)
		return null
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_STOP
	icon.focus_mode = Control.FOCUS_NONE
	return icon


func _clear_icons() -> void:
	_icons.clear()
	_ending_ids.clear()
	if _stack == null:
		return
	for child: Node in _stack.get_children():
		_stack.remove_child(child)
		child.queue_free()
