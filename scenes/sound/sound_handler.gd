class_name SoundHandler
extends Node
## Shell audio: play/stop/pause/fade via [SoundPlayerPool] + [SoundFader].
##
## Loop: restart on `finished` while the slot is still marked looping (one approach for all
## stream types — avoids mutating shared AudioStream resources).


signal sound_finished(id: StringName)

const _SILENT_DB: float = -80.0

@onready var _ost_players: Array[AudioStreamPlayer] = [
	$OstPlayers/Ost0,
	$OstPlayers/Ost1,
	$OstPlayers/Ost2,
	$OstPlayers/Ost3,
	$OstPlayers/Ost4,
	$OstPlayers/Ost5,
]

@onready var _sfx_players: Array[AudioStreamPlayer2D] = [
	$SfxPlayers/Sfx0,
	$SfxPlayers/Sfx1,
	$SfxPlayers/Sfx2,
	$SfxPlayers/Sfx3,
	$SfxPlayers/Sfx4,
	$SfxPlayers/Sfx5,
	$SfxPlayers/Sfx6,
	$SfxPlayers/Sfx7,
	$SfxPlayers/Sfx8,
	$SfxPlayers/Sfx9,
	$SfxPlayers/Sfx10,
	$SfxPlayers/Sfx11,
]

@onready var _vo_players: Array[AudioStreamPlayer2D] = [
	$VoPlayers/Vo0,
	$VoPlayers/Vo1,
	$VoPlayers/Vo2,
	$VoPlayers/Vo3,
]

var _fader := SoundFader.new()
var _pool := SoundPlayerPool.new()


func _ready() -> void:
	_pool.setup(_ost_players, _sfx_players, _vo_players)
	_pool.assign_buses()
	_pool.configure_vo_for_dialogue()
	_pool.slot_released.connect(_on_pool_slot_released)


func _on_pool_slot_released(id: StringName) -> void:
	sound_finished.emit(id)


func has_play(id: StringName) -> bool:
	return _pool.has_play(id)


func play(config: SoundPlayConfig) -> bool:
	if config == null or config.stream == null:
		push_error("SoundHandler.play: invalid config")
		return false
	if config.kind == Enums.SoundKind.NONE:
		push_error("SoundHandler.play: kind is NONE")
		return false
	if config.id == &"":
		push_error("SoundHandler.play: id is empty (service must mint)")
		return false
	if _pool.has_play(config.id):
		_pool.release(config.id, true)
	var player: Node = _pool.acquire(config.kind, config.allow_overwrite)
	if player == null:
		return false
	_pool.bind(config, player, _on_player_finished.bind(config.id))
	_apply_player_config(player, config)
	_start_playback(config, player)
	return true


func _apply_player_config(player: Node, config: SoundPlayConfig) -> void:
	if player is AudioStreamPlayer:
		var ost: AudioStreamPlayer = player as AudioStreamPlayer
		ost.stream = config.stream
		ost.pitch_scale = config.pitch_scale
		ost.volume_db = config.volume_db
		ost.stream_paused = false
	elif player is AudioStreamPlayer2D:
		var spatial: AudioStreamPlayer2D = player as AudioStreamPlayer2D
		spatial.stream = config.stream
		spatial.pitch_scale = config.pitch_scale
		spatial.volume_db = config.volume_db
		spatial.position = config.position
		spatial.stream_paused = false


func _start_playback(config: SoundPlayConfig, player: Node) -> void:
	if config.fade_in_sec > 0.0:
		_set_volume_db(player, _SILENT_DB)
		_play_player(player, config.from_position)
		_fade_in_async(config.id, player, config.volume_db, config.fade_in_sec)
	else:
		_set_volume_db(player, config.volume_db)
		_play_player(player, config.from_position)


func _fade_in_async(
	id: StringName,
	player: Node,
	to_db: float,
	duration_sec: float,
) -> void:
	await _fader.fade_in(self, player, to_db, duration_sec)
	if not _pool.has_play(id):
		return
	var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
	if slot == null or slot.player != player:
		return


func _play_player(player: Node, from_position: float) -> void:
	if player is AudioStreamPlayer:
		(player as AudioStreamPlayer).play(from_position)
	elif player is AudioStreamPlayer2D:
		(player as AudioStreamPlayer2D).play(from_position)


func _set_volume_db(player: Node, volume_db: float) -> void:
	if player is AudioStreamPlayer:
		(player as AudioStreamPlayer).volume_db = volume_db
	elif player is AudioStreamPlayer2D:
		(player as AudioStreamPlayer2D).volume_db = volume_db


func _on_player_finished(id: StringName) -> void:
	if not _pool.has_play(id):
		return
	var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
	if slot == null:
		return
	if slot.looping:
		_play_player(slot.player, 0.0)
		return
	_pool.release(id, true)


func stop(id: StringName, fade_out_sec: float = -1.0) -> void:
	if not _pool.has_play(id):
		return
	var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
	if slot == null:
		return
	var duration: float = fade_out_sec if fade_out_sec >= 0.0 else slot.fade_out_sec
	_stop_async(id, duration)


func _stop_async(id: StringName, duration_sec: float) -> void:
	if not _pool.has_play(id):
		return
	var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
	if slot == null:
		return
	var player: Node = slot.player
	slot.looping = false
	if duration_sec > 0.0:
		await _fader.fade_out(self, player, duration_sec)
		if _pool.get_slot(id) != slot:
			return
	_pool.release(id, true)


func pause(id: StringName) -> void:
	if not _pool.has_play(id):
		return
	var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
	if slot == null:
		return
	_set_stream_paused(slot.player, true)


func _set_stream_paused(player: Node, paused: bool) -> void:
	if player is AudioStreamPlayer:
		(player as AudioStreamPlayer).stream_paused = paused
	elif player is AudioStreamPlayer2D:
		(player as AudioStreamPlayer2D).stream_paused = paused


func resume(id: StringName) -> void:
	if not _pool.has_play(id):
		return
	var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
	if slot == null:
		return
	_set_stream_paused(slot.player, false)


func pause_kind(kind: Enums.SoundKind) -> void:
	if kind == Enums.SoundKind.NONE:
		push_error("SoundHandler.pause_kind: kind is NONE")
		return
	for id: StringName in _pool.ids_for_kind(kind):
		var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
		if slot != null:
			_set_stream_paused(slot.player, true)


func resume_kind(kind: Enums.SoundKind) -> void:
	if kind == Enums.SoundKind.NONE:
		push_error("SoundHandler.resume_kind: kind is NONE")
		return
	for id: StringName in _pool.ids_for_kind(kind):
		var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
		if slot != null:
			_set_stream_paused(slot.player, false)


func stop_kind(kind: Enums.SoundKind) -> void:
	for id: StringName in _pool.ids_for_kind(kind):
		_pool.release(id, true)


func stop_loops(kind: Enums.SoundKind) -> void:
	if kind == Enums.SoundKind.NONE:
		push_error("SoundHandler.stop_loops: kind is NONE")
		return
	for id: StringName in _pool.ids_looping_for_kind(kind):
		_pool.release(id, true)


func looping_ids(kind: Enums.SoundKind) -> Array[StringName]:
	if kind == Enums.SoundKind.NONE:
		return []
	return _pool.ids_looping_for_kind(kind)


func stop_all() -> void:
	for id: StringName in _pool.all_ids():
		_pool.release(id, true)


## Set loudness as a factor of the volume stored at play time (fade via [SoundFader]).
func set_volume_factor(id: StringName, factor: float, fade_sec: float = 0.0) -> void:
	if id == &"":
		push_error("SoundHandler.set_volume_factor: id is empty")
		return
	if factor <= 0.0:
		push_error("SoundHandler.set_volume_factor: factor must be > 0")
		return
	if not _pool.has_play(id):
		return
	var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
	if slot == null or slot.player == null:
		return
	slot.volume_factor = factor
	var base_linear: float = maxf(db_to_linear(slot.base_volume_db), 0.0001)
	var to_db: float = linear_to_db(base_linear * factor)
	_fade_volume_async(id, slot.player, to_db, fade_sec)


func _fade_volume_async(
	id: StringName,
	player: Node,
	to_db: float,
	duration_sec: float,
) -> void:
	await _fader.fade_to(self, player, to_db, duration_sec, false)
	if not _pool.has_play(id):
		return
	var slot: SoundPlayerPool.PlaySlot = _pool.get_slot(id)
	if slot == null or slot.player != player:
		return
