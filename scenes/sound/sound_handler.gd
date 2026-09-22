class_name SoundHandler
extends Node2D

signal player_finished

@onready var _OST_pool: Dictionary[AudioStreamPlayer, SoundPlayConfig] = {
	$OST_pool/OST_AudioStreamPlayer_1: null,
	$OST_pool/OST_AudioStreamPlayer_2: null,
	$OST_pool/OST_AudioStreamPlayer_3: null,
	$OST_pool/OST_AudioStreamPlayer_4: null,
	$OST_pool/OST_AudioStreamPlayer_5: null,
	$OST_pool/OST_AudioStreamPlayer_6: null
}

@onready var _SFX_pool: Dictionary[AudioStreamPlayer, SoundPlayConfig] = {
	$SFX_pool/SFX_AudioStreamPlayer2D_1: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_2: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_3: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_4: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_5: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_6: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_7: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_8: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_9: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_10: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_11: null, 
	$SFX_pool/SFX_AudioStreamPlayer2D_12: null, 
}

@onready var _VO_pool: Dictionary[AudioStreamPlayer, SoundPlayConfig] = {
	$VO_pool/VO_AudioStreamPlayer2D_1: null,
	$VO_pool/VO_AudioStreamPlayer2D_2: null,
	$VO_pool/VO_AudioStreamPlayer2D_3: null,
	$VO_pool/VO_AudioStreamPlayer2D_4: null,
}

@onready var _stream_player_map: Dictionary[Enums.SoundKind, Dictionary] = {
	Enums.SoundKind.OST: _OST_pool,
	Enums.SoundKind.SFX: _SFX_pool,
	Enums.SoundKind.VO: _VO_pool,
}

var _used_player: Dictionary[StringName, AudioStreamPlayer]
var _sound_fader := SoundFader.new()

func set_config(config: SoundPlayConfig) -> void:
	var stream_player = _get_stream_player(config.kind)
	if stream_player == null:
		push_error("can not set config on null instance")
		return
	# i'm adding a id to player map to easly stop, pause, etc by config id
	_used_player[config.id] = stream_player
	
	stream_player.finished.connect(_on_player_finished.bind(config.id))
	return

func _get_stream_player(soudkind: Enums.SoundKind) -> AudioStreamPlayer:
	var dict := _stream_player_map[soudkind]
	var config : SoundPlayConfig
	var lowest_priority_config_overwritable: SoundPlayConfig = null
	for audio_player in dict.keys():
		config = dict[audio_player]
		#if no config is asign it mean that the player is free
		if config == null:
			return audio_player
		
		# if config allow overwrite we store the lowest priority config
		if config.allow_overwrite:
			if lowest_priority_config_overwritable == null:
				lowest_priority_config_overwritable = config
	
	if lowest_priority_config_overwritable != null:
		var player = _used_player[lowest_priority_config_overwritable.id]
		stop(lowest_priority_config_overwritable.id)
		return player
	else:
		push_error("can not find usable AudioStreamPlayer")
		return null

func _on_player_finished(id: StringName) -> void:
	player_finished.emit(id)
	return

func _id_registered(id: StringName) -> bool:
	if not _used_player.has(id):
		push_error("id not valid")
		return false
	else:
		return true

func stop(id: StringName) -> void:
	if not _id_registered(id):
		return
	_used_player[id].stop()
	_on_player_finished(id)
	return

func play(id: StringName) -> void:
	if not _id_registered(id):
		return
	var player = _used_player[id]
	player.play()


func pause(id: StringName) -> void:
	if not _id_registered(id):
		return
	var player = _used_player[id]
	player.stream_paused = true

func resume(id: StringName) -> void:
	if not _id_registered(id):
		return
	var player = _used_player[id]
	player.stream_paused = false

func stop_kind(kind: Enums.SoundKind) -> void:
	var dict_to_stop = _stream_player_map[kind]
	for player in dict_to_stop.keys():
		if dict_to_stop[player] != null:
			stop(player)
	return

func stop_all() -> void:
	stop_kind(Enums.SoundKind.OST)
	stop_kind(Enums.SoundKind.SFX)
	stop_kind(Enums.SoundKind.VO)
	
