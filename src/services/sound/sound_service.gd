class_name SoundService
extends ISoundService
## Public audio API. Forwards to shell [SoundHandler]; re-emits [signal sound_finished].


signal sound_finished(id: StringName)

var _factory := SoundPlayConfigFactory.new()
var _handler: SoundHandler
var _next_play_id: int = 1


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.SOUND


func set_handler(handler: SoundHandler) -> void:
	if handler == null:
		push_error("SoundService.set_handler: handler is null")
		return
	if _handler != null and _handler.sound_finished.is_connected(_on_handler_finished):
		_handler.sound_finished.disconnect(_on_handler_finished)
	_handler = handler
	_handler.sound_finished.connect(_on_handler_finished)


func has_handler() -> bool:
	return _handler != null and is_instance_valid(_handler)


func _on_handler_finished(id: StringName) -> void:
	sound_finished.emit(id)


func make_play_config(
	stream: AudioStream,
	kind: Enums.SoundKind,
	id: StringName = &"",
	position: Vector2 = Vector2.ZERO,
	loop: Variant = null,
	volume_db: float = 0.0,
	pitch_scale: float = 1.0,
	from_position: float = 0.0,
	allow_overwrite: bool = false,
	priority: int = 0,
	fade_in_sec: float = 0.0,
	fade_out_sec: float = 0.0,
) -> SoundPlayConfig:
	return _factory.make_play_config(
		stream,
		kind,
		id,
		position,
		loop,
		volume_db,
		pitch_scale,
		from_position,
		allow_overwrite,
		priority,
		fade_in_sec,
		fade_out_sec,
	)


func play(config: SoundPlayConfig) -> StringName:
	if _handler == null or not is_instance_valid(_handler):
		push_error("SoundService.play: handler not set")
		return &""
	if config == null:
		push_error("SoundService.play: config is null")
		return &""
	if config.stream == null:
		push_error("SoundService.play: stream is null")
		return &""
	if config.kind == Enums.SoundKind.NONE:
		push_error("SoundService.play: kind is NONE")
		return &""
	if config.id == &"":
		config.id = _mint_id()
	if not _handler.play(config):
		return &""
	return config.id


func _mint_id() -> StringName:
	while true:
		var id: StringName = StringName("play_%d" % _next_play_id)
		_next_play_id += 1
		if not _handler.has_play(id):
			return id
	return &""


func stop(id: StringName, fade_out_sec: float = -1.0) -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.stop(id, fade_out_sec)


func pause(id: StringName) -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.pause(id)


func resume(id: StringName) -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.resume(id)


func pause_kind(kind: Enums.SoundKind) -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.pause_kind(kind)


func resume_kind(kind: Enums.SoundKind) -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.resume_kind(kind)


func stop_kind(kind: Enums.SoundKind) -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.stop_kind(kind)


func stop_loops(kind: Enums.SoundKind) -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.stop_loops(kind)


func looping_ids(kind: Enums.SoundKind) -> Array[StringName]:
	if _handler == null or not is_instance_valid(_handler):
		return []
	return _handler.looping_ids(kind)


func stop_all() -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.stop_all()


func has_play(id: StringName) -> bool:
	if _handler == null or not is_instance_valid(_handler):
		return false
	return _handler.has_play(id)


func set_volume_factor(id: StringName, factor: float, fade_sec: float = 0.0) -> void:
	if _handler == null or not is_instance_valid(_handler):
		return
	_handler.set_volume_factor(id, factor, fade_sec)
