class_name SoundHandler
extends Node2D

signal player_finished

@onready var _OST_pool :Array[AudioStreamPlayer]= [
	$OST_pool/OST_AudioStreamPlayer_1,
	$OST_pool/OST_AudioStreamPlayer_2,
	$OST_pool/OST_AudioStreamPlayer_3,
	$OST_pool/OST_AudioStreamPlayer_4,
	$OST_pool/OST_AudioStreamPlayer_5,
	$OST_pool/OST_AudioStreamPlayer_6
]

@onready var _SFX_pool: Array[AudioStreamPlayer2D] = [
	$SFX_pool/SFX_AudioStreamPlayer2D_1, 
	$SFX_pool/SFX_AudioStreamPlayer2D_2, 
	$SFX_pool/SFX_AudioStreamPlayer2D_3, 
	$SFX_pool/SFX_AudioStreamPlayer2D_4, 
	$SFX_pool/SFX_AudioStreamPlayer2D_5, 
	$SFX_pool/SFX_AudioStreamPlayer2D_6, 
	$SFX_pool/SFX_AudioStreamPlayer2D_7, 
	$SFX_pool/SFX_AudioStreamPlayer2D_8, 
	$SFX_pool/SFX_AudioStreamPlayer2D_9, 
	$SFX_pool/SFX_AudioStreamPlayer2D_10, 
	$SFX_pool/SFX_AudioStreamPlayer2D_11, 
	$SFX_pool/SFX_AudioStreamPlayer2D_12
]

@onready var _VO_pool: Array[AudioStreamPlayer2D] = [
	$VO_pool/VO_AudioStreamPlayer2D_1,
	$VO_pool/VO_AudioStreamPlayer2D_2,
	$VO_pool/VO_AudioStreamPlayer2D_3,
	$VO_pool/VO_AudioStreamPlayer2D_4
]

@onready var _stream_player_map: Dictionary[Enums.SoundKind, Array] = {
	Enums.SoundKind.OST: _OST_pool,
	Enums.SoundKind.SFX: _SFX_pool,
	Enums.SoundKind.VO: _VO_pool,
}

var _used_player: Dictionary[SoundPlayConfig, AudioStreamPlayer]

var _sound_fader := SoundFader.new()

func _set_config(config: SoundPlayConfig) -> void:
	var stream_player = _get_stream_player(config.kind)
	if stream_player == null:
		push_error("can not set config on null instance")
		return
	# i'm adding a id to player map to easly stop, pause, etc by config id
	_used_player[config] = stream_player
	
	stream_player.stream = config.stream
	stream_player.volume_db = config.volume_db
	stream_player.pitch_scale = config.pitch_scale
	
	if config.kind != Enums.SoundKind.OST:
		stream_player = stream_player as AudioStreamPlayer2D
		stream_player.position = config.position
	
	stream_player.finished.connect(_on_player_finished.bind(config.id))
	return

func _get_stream_player(soudkind: Enums.SoundKind) -> AudioStreamPlayer:
	var player_array := _stream_player_map[soudkind]
	
	var config : SoundPlayConfig
	var lowest_priority_config_overwritable: SoundPlayConfig = null
	for player in player_array:
		config = _used_player.find_key(player)
		#if no config is asign it mean that the player is not busy
		if config == null:
			return player
		
		# if config allow overwrite we store the lowest priority config
		if config.allow_overwrite:
			if lowest_priority_config_overwritable == null:
				lowest_priority_config_overwritable = config
	
	if lowest_priority_config_overwritable != null:
		var player = _used_player[lowest_priority_config_overwritable]
		stop(lowest_priority_config_overwritable)
		return player
	else:
		push_error("can not find usable AudioStreamPlayer")
		return null

func _on_player_finished(id: StringName) -> void:
	#here i want to play again if the config set to loop
	#but i need to know if _on_player_finished is called by finished signal
	#or if it stop func that call.
	#stop function should have already eraese id in the dict so
	var config : SoundPlayConfig = _used_player.get(id)
	if config == null:
		#here we know that stop have not call this func
		if config.loop:
			play(config)
			return
			#if the config has loop to true we don't emit finished signal
			#(not sure about that)
	player_finished.emit(id)
	return

func _id_registered(id: StringName) -> bool:
	if not _used_player.has(id):
		push_error("id not valid")
		return false
	else:
		return true

func play(config: SoundPlayConfig) -> void:
	if not _id_registered(config.id):
		_set_config(config)
	
	var player = _used_player[config]
	player.play()
	_sound_fader.fade_in(config.fade_out_sec, player)

func stop(config: SoundPlayConfig) -> void:
	if not _id_registered(config.id):
		return
	
	var player = _used_player[config]
	_sound_fader.fade_out(config.fade_in_sec, player)
	player.stop()
	_used_player.erase(config)
	_on_player_finished(config.id)
	player.disconnect(player.finished, _on_player_finished)
	return

func pause(config: SoundPlayConfig) -> void:
	if not _id_registered(config.id):
		return
	var player = _used_player[config]
	player.stream_paused = true

func resume(config: SoundPlayConfig) -> void:
	if not _id_registered(config.id):
		return
	var player = _used_player[config]
	player.stream_paused = false

func stop_kind(kind: Enums.SoundKind) -> void:
	var player_array := _stream_player_map[kind]
	for player in player_array:
		if _used_player.values().has(player):
			stop(player)
	return

func stop_all() -> void:
	stop_kind(Enums.SoundKind.OST)
	stop_kind(Enums.SoundKind.SFX)
	stop_kind(Enums.SoundKind.VO)
	
