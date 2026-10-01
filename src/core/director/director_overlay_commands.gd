class_name DirectorOverlayCommands
extends RefCounted
## Overlay + screen_text instruction bodies.


var _director: SceneDirector


func _init(p_director: SceneDirector) -> void:
	_director = p_director


func show_item(
	id: StringName,
	file_name: StringName,
	z: int,
	x: float,
	y: float,
	scale: float = 1.0,
	rot_deg: float = 0.0,
) -> void:
	var stage: OverlayStage = _director._presentation.overlay_stage
	if stage == null:
		push_error("DirectorOverlayCommands.show_item: OverlayStage missing")
		return
	var texture: Texture2D = _resolve_texture(file_name)
	if texture == null:
		return
	stage.show_item(id, texture, z, Vector2(x, y), scale, rot_deg, file_name)


func hide_item(id: StringName) -> void:
	var stage: OverlayStage = _director._presentation.overlay_stage
	if stage == null:
		push_error("DirectorOverlayCommands.hide_item: OverlayStage missing")
		return
	stage.hide_item(id)


func fade_in(id: StringName, duration_sec: float) -> void:
	var stage: OverlayStage = _director._presentation.overlay_stage
	if stage == null:
		push_error("DirectorOverlayCommands.fade_in: OverlayStage missing")
		return
	await stage.fade_in(id, duration_sec)


func fade_out(id: StringName, duration_sec: float) -> void:
	var stage: OverlayStage = _director._presentation.overlay_stage
	if stage == null:
		push_error("DirectorOverlayCommands.fade_out: OverlayStage missing")
		return
	await stage.fade_out(id, duration_sec)


func clear() -> void:
	var stage: OverlayStage = _director._presentation.overlay_stage
	if stage == null:
		return
	stage.clear()


func show_black() -> void:
	var stage: OverlayStage = _director._presentation.overlay_stage
	if stage == null:
		push_error("DirectorOverlayCommands.show_black: OverlayStage missing")
		return
	stage.show_black()


func hide_black() -> void:
	var stage: OverlayStage = _director._presentation.overlay_stage
	if stage == null:
		push_error("DirectorOverlayCommands.hide_black: OverlayStage missing")
		return
	stage.hide_black()


func play_screen_text(
	text: String,
	font_size: int,
	color: Color,
	hold_sec: float,
	fade_in_sec: float,
	fade_out_sec: float,
	subtitle: String = "",
	subtitle_font_size: int = 36,
	subtitle_fade_in_delay: float = 0.0,
	subtitle_fade_out_delay: float = 0.0,
) -> void:
	var stage: ScreenTextStage = _director._presentation.screen_text_stage
	if stage == null:
		push_error("DirectorOverlayCommands.play_screen_text: ScreenTextStage missing")
		return
	await stage.play(
		text,
		font_size,
		color,
		hold_sec,
		fade_in_sec,
		fade_out_sec,
		subtitle,
		subtitle_font_size,
		subtitle_fade_in_delay,
		subtitle_fade_out_delay,
	)


func _resolve_texture(file_name: StringName) -> Texture2D:
	if file_name == &"":
		push_error("DirectorOverlayCommands: file_name is empty")
		return null
	var catalogue: SceneBuildingItemsCatalogue = _director.get_building_catalogue()
	if catalogue != null:
		for asset_type: Enums.AssetType in [
			Enums.AssetType.BACKGROUND,
			Enums.AssetType.ACTOR_SPRITE,
		]:
			var item: SceneBuildingItem = catalogue.get_item(asset_type, file_name)
			if item != null and item.loaded and item.resource is Texture2D:
				return item.resource as Texture2D
	var loaded: Resource = AssetLibrary.load_asset(file_name)
	if loaded is Texture2D:
		return loaded as Texture2D
	push_error("DirectorOverlayCommands: failed to load texture %s" % file_name)
	return null
