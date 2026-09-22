class_name SoundPlayConfigFactory
extends RefCounted

const _config_by_type: Dictionary[Enums.SoundKind, Dictionary] = {
	Enums.SoundKind.OST: {"loop": true},
	Enums.SoundKind.SFX: {"loop": false},
	Enums.SoundKind.VO: {"loop": false},
}

func make_play_config(
	stream: AudioStreamPlayer, 
	kind: Enums.SoundKind,
	id: StringName,
	position: Vector2 = Vector2(0., 0.),
	volume_db:float = 0.,
	pitch_scale: float = 1.,
	from_position: float = 0.,
	allow_overwrite: bool = false,
	priority: int = 0,
	fade_in_sec: float = 0.,
	fade_out_sec: float = 0.
	) -> SoundPlayConfig:
	return SoundPlayConfig.new(
		stream, 
		kind, 
		id, 
		_config_by_type[kind]["loop"], 
		position,
		volume_db,
		pitch_scale,
		from_position,
		allow_overwrite,
		priority,
		fade_in_sec,
		fade_out_sec,
		)
