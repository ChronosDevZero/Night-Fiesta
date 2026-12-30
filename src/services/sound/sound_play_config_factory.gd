class_name SoundPlayConfigFactory
extends RefCounted
## Builds [SoundPlayConfig] with kind defaults (OST loops; SFX / VO do not).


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
	var config := SoundPlayConfig.new()
	config.stream = stream
	config.kind = kind
	config.id = id
	config.position = position
	config.loop = _resolve_loop(kind, loop)
	config.volume_db = volume_db
	config.pitch_scale = pitch_scale
	config.from_position = from_position
	config.allow_overwrite = allow_overwrite
	config.priority = priority
	config.fade_in_sec = fade_in_sec
	config.fade_out_sec = fade_out_sec
	return config


func _resolve_loop(kind: Enums.SoundKind, loop: Variant) -> bool:
	if loop is bool:
		return loop as bool
	return kind == Enums.SoundKind.OST
