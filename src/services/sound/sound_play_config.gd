class_name SoundPlayConfig
extends RefCounted

var stream: AudioStreamPlayer
var kind: Enums.SoundKind
var id: StringName 
var position: Vector2
var loop: bool
var volume_db:float
var pitch_scale: float
var from_position: float
var allow_overwrite: bool
var priority: int
var fade_in_sec: float
var fade_out_sec: float

func _init(
	p_stream: AudioStreamPlayer,
	p_kind: Enums.SoundKind,
	p_id: StringName ,
	p_loop: bool,
	p_position: Vector2 = Vector2(0., 0.),
	p_volume_db:float = 0.,
	p_pitch_scale: float = 1.,
	p_from_position: float = 0.,
	p_allow_overwrite: bool = false,
	p_priority: int = 0,
	p_fade_in_sec: float = 0.,
	p_fade_out_sec: float = 0.
) -> void:
	if p_stream == null:
		push_error("a streamPlayer is required")
	
	if p_kind == null || p_kind == Enums.SoundKind.NONE :
		push_error("a soundKind is required")
	
	stream = p_stream
	kind = p_kind
	id = p_id
	position = p_position
	loop = p_loop
	volume_db = p_volume_db
	pitch_scale = p_pitch_scale
	from_position = p_from_position
	allow_overwrite = p_allow_overwrite
	priority = p_priority
	fade_in_sec = p_fade_in_sec
	fade_out_sec = p_fade_out_sec
	return
