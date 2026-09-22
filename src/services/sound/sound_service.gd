class_name SoundService
extends ISoundService

var _factory := SoundPlayConfigFactory.new()
var _handler: SoundHandler


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.SOUND


func make_sound_config(
	stream, 
	kind, 
	id, 
	position,
	volume_db,
	pitch_scale,
	from_position,
	allow_overwrite,
	priority,
	fade_in_sec,
	fade_out_sec,
) -> SoundPlayConfig:
	return _factory.make_play_config(
		stream, 
		kind, 
		id,  
		position,
		volume_db,
		pitch_scale,
		from_position,
		allow_overwrite,
		priority,
		fade_in_sec,
		fade_out_sec,
	)

func set_handler(handler: SoundHandler) -> void:
	if handler != null:
		_handler = handler
	else:
		push_error("a SoundHandler is required here")
