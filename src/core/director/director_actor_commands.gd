class_name DirectorActorCommands
extends RefCounted
## Actor + background instruction bodies for SceneDirector façades.


var _director: SceneDirector


func _init(p_director: SceneDirector) -> void:
	_director = p_director


func set_background(file_name: StringName) -> void:
	if file_name == &"":
		push_error("DirectorActorCommands.set_background: file_name is empty")
		return
	if _director._presentation.background_stage == null:
		push_error("DirectorActorCommands.set_background: background_stage is null")
		return
	if file_name == &"none":
		_director._presentation.background_stage.clear_background()
		return
	var texture: Texture2D = _resolve_background_texture(file_name)
	if texture == null:
		return
	_director._presentation.background_stage.set_background(texture)


func fade_in_background(file_name: StringName, duration_sec: float = 0.8) -> void:
	if file_name == &"":
		push_error("DirectorActorCommands.fade_in_background: file_name is empty")
		return
	if _director._presentation.background_stage == null:
		push_error("DirectorActorCommands.fade_in_background: background_stage is null")
		return
	if duration_sec < 0.0:
		push_error("DirectorActorCommands.fade_in_background: duration must be >= 0")
		return
	var texture: Texture2D = _resolve_background_texture(file_name)
	if texture == null:
		return
	var duration: float = duration_sec
	if _director.is_midload_active():
		duration = 0.0
	await _director._presentation.background_stage.fade_in_background(texture, duration)


func _resolve_background_texture(file_name: StringName) -> Texture2D:
	var catalogue: SceneBuildingItemsCatalogue = _director.get_building_catalogue()
	if catalogue == null:
		push_error("DirectorActorCommands: catalogue is null")
		return null
	var item: SceneBuildingItem = catalogue.get_item(Enums.AssetType.BACKGROUND, file_name)
	if item == null:
		push_error("DirectorActorCommands: missing %s in catalogue" % file_name)
		return null
	if not item.loaded or item.resource == null:
		push_error("DirectorActorCommands: %s not loaded" % file_name)
		return null
	var texture: Texture2D = item.resource as Texture2D
	if texture == null:
		push_error("DirectorActorCommands: %s is not a Texture2D" % file_name)
		return null
	return texture


func clear_actors() -> void:
	if _director._presentation.actor_handler == null:
		push_error("DirectorActorCommands.clear_actors: actor_handler is null")
		return
	await _director._presentation.actor_handler.drain_then_clear()


func run_transition(
	file_name: StringName,
	transition_id: Enums.ActorTransitionId,
	slot: Enums.ActorSlot = Enums.ActorSlot.NONE,
	zoom: float = 1.0,
) -> void:
	if file_name == &"":
		push_error("DirectorActorCommands.run_transition: file_name is empty")
		return
	if transition_id == Enums.ActorTransitionId.NONE:
		push_error("DirectorActorCommands.run_transition: transition_id is NONE")
		return
	if _director._presentation.actor_handler == null:
		push_error("DirectorActorCommands.run_transition: actor_handler is null")
		return
	var texture: Texture2D = null
	if (
		transition_id == Enums.ActorTransitionId.FADE_IN
		or transition_id == Enums.ActorTransitionId.EXPRESSION
	):
		texture = _resolve_texture(file_name)
		if texture == null:
			return
		if slot == Enums.ActorSlot.NONE:
			push_error(
				"DirectorActorCommands.run_transition: %s requires a slot"
				% InstructionTokenMap.actor_transition_to_string(transition_id)
			)
			return
		if transition_id == Enums.ActorTransitionId.FADE_IN and zoom <= 0.0:
			push_error("DirectorActorCommands.run_transition: zoom must be > 0 (got %s)" % zoom)
			return
	var duration: float = -1.0
	if _director.is_midload_active():
		duration = 0.0
	await _director._presentation.actor_handler.play_transition(
		file_name, texture, slot, transition_id, duration, zoom
	)


func _resolve_texture(file_name: StringName) -> Texture2D:
	var catalogue: SceneBuildingItemsCatalogue = _director.get_building_catalogue()
	if catalogue == null:
		push_error("DirectorActorCommands._resolve_texture: catalogue is null")
		return null
	var item: SceneBuildingItem = catalogue.get_item(Enums.AssetType.ACTOR_SPRITE, file_name)
	if item == null:
		push_error("DirectorActorCommands._resolve_texture: missing %s in catalogue" % file_name)
		return null
	if not item.loaded or item.resource == null:
		push_error("DirectorActorCommands._resolve_texture: %s not loaded" % file_name)
		return null
	var texture: Texture2D = item.resource as Texture2D
	if texture == null:
		push_error("DirectorActorCommands._resolve_texture: %s is not a Texture2D" % file_name)
		return null
	return texture
