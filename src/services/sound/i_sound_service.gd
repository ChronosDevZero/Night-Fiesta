class_name ISoundService
extends IService
## Contract for [SoundService]. Callers cast `as SoundService`.


func set_handler(_handler: SoundHandler) -> void:
	push_error("ISoundService.set_handler must be overridden")


func make_play_config(
	_stream: AudioStream,
	_kind: Enums.SoundKind,
	_id: StringName = &"",
	_position: Vector2 = Vector2.ZERO,
	_loop: Variant = null,
	_volume_db: float = 0.0,
	_pitch_scale: float = 1.0,
	_from_position: float = 0.0,
	_allow_overwrite: bool = false,
	_priority: int = 0,
	_fade_in_sec: float = 0.0,
	_fade_out_sec: float = 0.0,
) -> SoundPlayConfig:
	push_error("ISoundService.make_play_config must be overridden")
	return null


func play(_config: SoundPlayConfig) -> StringName:
	push_error("ISoundService.play must be overridden")
	return &""


func stop(_id: StringName, _fade_out_sec: float = -1.0) -> void:
	push_error("ISoundService.stop must be overridden")


func pause(_id: StringName) -> void:
	push_error("ISoundService.pause must be overridden")


func resume(_id: StringName) -> void:
	push_error("ISoundService.resume must be overridden")


func pause_kind(_kind: Enums.SoundKind) -> void:
	push_error("ISoundService.pause_kind must be overridden")


func resume_kind(_kind: Enums.SoundKind) -> void:
	push_error("ISoundService.resume_kind must be overridden")


func stop_kind(_kind: Enums.SoundKind) -> void:
	push_error("ISoundService.stop_kind must be overridden")


func stop_loops(_kind: Enums.SoundKind) -> void:
	push_error("ISoundService.stop_loops must be overridden")


func looping_ids(_kind: Enums.SoundKind) -> Array[StringName]:
	push_error("ISoundService.looping_ids must be overridden")
	return []


func stop_all() -> void:
	push_error("ISoundService.stop_all must be overridden")


func has_play(_id: StringName) -> bool:
	push_error("ISoundService.has_play must be overridden")
	return false


func set_volume_factor(_id: StringName, _factor: float, _fade_sec: float = 0.0) -> void:
	push_error("ISoundService.set_volume_factor must be overridden")
