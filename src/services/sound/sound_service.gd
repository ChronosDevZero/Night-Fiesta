class_name SoundService
extends ISoundService

signal player_finished

var _factory := SoundPlayConfigFactory.new()
var _handler: SoundHandler

#since godot doesn't have set i'll use a map StringName to null
var _ids_set: Dictionary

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
	
	if id == null:
		id = _mint_id()
		
	if _ids_set.has(id):
		push_error("this id already exist")
	
	_ids_set[id] = null
	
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

func _mint_id():
	var skeleton := "play_"
	var incremental := 1
	while true:
		if not _ids_set.has(skeleton + str(incremental)):
			return skeleton + str(incremental)
		else:
			incremental += 1

func set_handler(handler: SoundHandler) -> void:
	if handler != null:
		_handler = handler
		_handler.player_finished.connect(_on_player_finished)
	else:
		push_error("instance of SoundHandler is required")

func _on_player_finished(id):
	_ids_set.erase(id)
	player_finished.emit(id)

func play(config: SoundPlayConfig) -> void:
	_handler.play(config)

func pause(config: SoundPlayConfig) -> void:
	_handler.pause(config)

func stop(config: SoundPlayConfig) -> void:
	_handler.stop(config)
	_ids_set.erase(config.id)

func resume(config: SoundPlayConfig) -> void:
	_handler.resume(config)

func stop_kind(kind: Enums.SoundKind) -> void:
	_handler.stop_kind(kind)

func stop_all() -> void:
	_handler.stop_all()
