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
	position: Vector2 = Vector2(0., 0.)
	) -> SoundPlayConfig:
	return SoundPlayConfig.new(
		stream, 
		kind, 
		id, 
		_config_by_type[kind]["loop"], 
		position)
