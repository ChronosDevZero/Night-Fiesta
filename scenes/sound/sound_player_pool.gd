class_name SoundPlayerPool
extends RefCounted
## OST / SFX / VO player pools: acquire free player or steal lowest priority.


signal slot_released(id: StringName)

var _ost_pool: Array[AudioStreamPlayer] = []
var _sfx_pool: Array[AudioStreamPlayer2D] = []
var _vo_pool: Array[AudioStreamPlayer2D] = []
## StringName → PlaySlot
var _slots: Dictionary = {}


class PlaySlot:
	var player: Node
	var kind: Enums.SoundKind = Enums.SoundKind.NONE
	var priority: int = 0
	var started_msec: int = 0
	var fade_out_sec: float = 0.0
	var looping: bool = false
	## Volume at play time (before [sound] [volume] factors).
	var base_volume_db: float = 0.0
	var volume_factor: float = 1.0
	var finished_cb: Callable


func setup(
	ost: Array[AudioStreamPlayer],
	sfx: Array[AudioStreamPlayer2D],
	vo: Array[AudioStreamPlayer2D],
) -> void:
	_ost_pool = ost
	_sfx_pool = sfx
	_vo_pool = vo


func assign_buses() -> void:
	for player: AudioStreamPlayer in _ost_pool:
		player.bus = "OST"
	for player: AudioStreamPlayer2D in _sfx_pool:
		player.bus = "SFX"
	for player: AudioStreamPlayer2D in _vo_pool:
		player.bus = "VO"


## Dialogue VO is not world-positional; keep full volume regardless of camera.
func configure_vo_for_dialogue() -> void:
	for player: AudioStreamPlayer2D in _vo_pool:
		player.max_distance = 100000.0
		player.attenuation = 0.0


func has_play(id: StringName) -> bool:
	return _slots.has(id)


func get_slot(id: StringName) -> PlaySlot:
	if not _slots.has(id):
		return null
	return _slots[id] as PlaySlot


func ids_for_kind(kind: Enums.SoundKind) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _slots:
		var slot: PlaySlot = _slots[id] as PlaySlot
		if slot.kind == kind:
			ids.append(id)
	return ids


func ids_looping_for_kind(kind: Enums.SoundKind) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _slots:
		var slot: PlaySlot = _slots[id] as PlaySlot
		if slot.kind == kind and slot.looping:
			ids.append(id)
	return ids


func all_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _slots:
		ids.append(id)
	return ids


## Returns a free (or stolen) player, or null if none available.
func acquire(kind: Enums.SoundKind, allow_overwrite: bool) -> Node:
	var pool: Array = _pool_for(kind)
	if pool.is_empty():
		push_error("SoundPlayerPool: no pool for kind %s" % kind)
		return null
	for player: Node in pool:
		if _is_player_free(player):
			return player
	if not allow_overwrite:
		push_error("SoundPlayerPool.acquire: pool full for kind %s (allow_overwrite=false)" % kind)
		return null
	var steal_id: StringName = _find_steal_id(kind)
	if steal_id == &"":
		push_error("SoundPlayerPool.acquire: pool full and no steal target")
		return null
	var stolen: PlaySlot = _slots[steal_id] as PlaySlot
	var player: Node = stolen.player
	release(steal_id, true)
	return player


func bind(config: SoundPlayConfig, player: Node, finished_cb: Callable) -> PlaySlot:
	var slot := PlaySlot.new()
	slot.player = player
	slot.kind = config.kind
	slot.priority = config.priority
	slot.started_msec = Time.get_ticks_msec()
	slot.fade_out_sec = config.fade_out_sec
	slot.looping = config.loop
	slot.base_volume_db = config.volume_db
	slot.volume_factor = 1.0
	slot.finished_cb = finished_cb
	_slots[config.id] = slot
	if finished_cb.is_valid() and not player.finished.is_connected(finished_cb):
		player.finished.connect(finished_cb)
	return slot


func release(id: StringName, emit_released: bool) -> void:
	if not _slots.has(id):
		return
	var slot: PlaySlot = _slots[id] as PlaySlot
	slot.looping = false
	var player: Node = slot.player
	if player != null:
		if slot.finished_cb.is_valid() and player.finished.is_connected(slot.finished_cb):
			player.finished.disconnect(slot.finished_cb)
		_stop_player(player)
		_clear_player_stream(player)
	_slots.erase(id)
	if emit_released:
		slot_released.emit(id)


func _pool_for(kind: Enums.SoundKind) -> Array:
	match kind:
		Enums.SoundKind.OST:
			return _ost_pool
		Enums.SoundKind.SFX:
			return _sfx_pool
		Enums.SoundKind.VO:
			return _vo_pool
		_:
			return []


func _is_player_free(player: Node) -> bool:
	for id: StringName in _slots:
		var slot: PlaySlot = _slots[id] as PlaySlot
		if slot.player == player:
			return false
	return true


func _find_steal_id(kind: Enums.SoundKind) -> StringName:
	var best_id: StringName = &""
	var best: PlaySlot = null
	for id: StringName in _slots:
		var slot: PlaySlot = _slots[id] as PlaySlot
		if slot.kind != kind:
			continue
		if best == null \
			or slot.priority < best.priority \
			or (slot.priority == best.priority and slot.started_msec < best.started_msec):
			best = slot
			best_id = id
	return best_id


func _stop_player(player: Node) -> void:
	if player is AudioStreamPlayer:
		(player as AudioStreamPlayer).stop()
	elif player is AudioStreamPlayer2D:
		(player as AudioStreamPlayer2D).stop()


func _clear_player_stream(player: Node) -> void:
	if player is AudioStreamPlayer:
		(player as AudioStreamPlayer).stream = null
	elif player is AudioStreamPlayer2D:
		(player as AudioStreamPlayer2D).stream = null
