class_name SoundPlayConfig
extends RefCounted
## One play request. Build via [SoundPlayConfigFactory] / [SoundService.make_play_config].


var stream: AudioStream
var kind: Enums.SoundKind = Enums.SoundKind.NONE
var id: StringName = &""
var position: Vector2 = Vector2.ZERO
var loop: bool = false
var volume_db: float = 0.0
var pitch_scale: float = 1.0
var from_position: float = 0.0
var allow_overwrite: bool = false
var priority: int = 0
var fade_in_sec: float = 0.0
var fade_out_sec: float = 0.0
