class_name SoundCueHelper
extends RefCounted
## Director-owned façade over [SoundService]. Only gameplay caller for VN audio.


const DIALOGUE_VO_ID: StringName = &"dialogue_vo"
const LOG_VO_REPLAY_ID: StringName = &"log_vo_replay"
const _OST_FADE_DEFAULT_SEC: float = 0.5

var _director: Object
## Active plays started through this helper (id → SoundKind as int).
var _active_kinds: Dictionary = {}
var _vo_tracker: DialogueVoTracker = DialogueVoTracker.new()


func _init(p_director: Object) -> void:
	if p_director == null:
		push_error("SoundCueHelper: director is null")
		return
	_director = p_director


func play_ost(
	file_name: StringName,
	fade_in_sec: float = _OST_FADE_DEFAULT_SEC,
	from_position: float = 0.0,
	volume_db: float = 0.0,
) -> void:
	if file_name == &"":
		push_error("SoundCueHelper.play_ost: file_name is empty")
		return
	if _active_kinds.has(file_name):
		return
	_play(
		Enums.AssetType.BGM,
		file_name,
		Enums.SoundKind.OST,
		file_name,
		fade_in_sec,
		_OST_FADE_DEFAULT_SEC,
		Vector2.ZERO,
		from_position,
		volume_db,
	)


func play_sfx(
	file_name: StringName,
	fade_in_sec: float = 0.0,
	position: Vector2 = Vector2.ZERO,
	volume_db: float = 0.0,
	loop: bool = false,
) -> void:
	if file_name == &"":
		push_error("SoundCueHelper.play_sfx: file_name is empty")
		return
	_play(
		Enums.AssetType.SFX,
		file_name,
		Enums.SoundKind.SFX,
		file_name,
		fade_in_sec,
		0.0,
		position,
		0.0,
		volume_db,
		loop,
	)


func play_vo(
	file_name: StringName,
	fade_in_sec: float = 0.0,
	volume_db: float = 0.0,
) -> void:
	if file_name == &"":
		push_error("SoundCueHelper.play_vo: file_name is empty")
		return
	_vo_tracker.note_play_vo(file_name, volume_db)
	# Fixed id so consecutive instruction VO cuts the previous line.
	_play(
		Enums.AssetType.VOICE,
		file_name,
		Enums.SoundKind.VO,
		DIALOGUE_VO_ID,
		fade_in_sec,
		0.0,
		Vector2.ZERO,
		0.0,
		volume_db,
		false,
	)


func play_dialogue_vo(file_name: StringName, volume_db: float = 0.0) -> void:
	if file_name == &"":
		push_error("SoundCueHelper.play_dialogue_vo: file_name is empty")
		return
	_vo_tracker.note_dialogue_vo(file_name, volume_db)
	_play(
		Enums.AssetType.VOICE,
		file_name,
		Enums.SoundKind.VO,
		DIALOGUE_VO_ID,
		0.0,
		0.0,
		Vector2.ZERO,
		0.0,
		volume_db,
		false,
	)


## Consume pending log VO as `{ "file": StringName, "volume_db": float }`.
func take_pending_log_vo() -> Dictionary:
	return _vo_tracker.take_pending_log_vo()


## Consume stashed choice VO from a multi-play mutation batch (same dict shape).
func take_pending_choice_vo() -> Dictionary:
	return _vo_tracker.take_pending_choice_vo()


func play_log_vo(file_name: StringName, volume_db: float = 0.0) -> void:
	if file_name == &"":
		push_error("SoundCueHelper.play_log_vo: file_name is empty")
		return
	_play(
		Enums.AssetType.VOICE,
		file_name,
		Enums.SoundKind.VO,
		LOG_VO_REPLAY_ID,
		0.0,
		0.0,
		Vector2.ZERO,
		0.0,
		volume_db,
		false,
	)


func _play(
	asset_type: Enums.AssetType,
	file_name: StringName,
	kind: Enums.SoundKind,
	play_id: StringName,
	p_fade_in_sec: float,
	p_fade_out_sec: float,
	pos: Vector2,
	from_position: float = 0.0,
	volume_db: float = 0.0,
	loop: Variant = null,
) -> void:
	var sound: SoundService = _get_sound()
	if sound == null:
		return
	var stream: AudioStream = _resolve_stream(asset_type, file_name)
	if stream == null:
		return
	var config: SoundPlayConfig = sound.make_play_config(
		stream,
		kind,
		play_id,
		pos,
		loop,
		volume_db,
		1.0,
		from_position,
		false,
		0,
		p_fade_in_sec,
		p_fade_out_sec,
	)
	var result_id: StringName = sound.play(config)
	if result_id == &"":
		return
	_active_kinds[play_id] = kind as int


func _get_sound() -> SoundService:
	var sound: SoundService = (
		ServicesManager.get_service(Enums.ServiceType.SOUND) as SoundService
	)
	if sound == null:
		push_error("SoundCueHelper: SoundService missing")
		return null
	return sound


func _resolve_stream(asset_type: Enums.AssetType, file_name: StringName) -> AudioStream:
	if _director == null:
		push_error("SoundCueHelper: director is null")
		return null
	var catalogue: SceneBuildingItemsCatalogue = (
		_director.call(&"get_building_catalogue") as SceneBuildingItemsCatalogue
	)
	if catalogue == null:
		push_error("SoundCueHelper: catalogue is null")
		return null
	var item: SceneBuildingItem = catalogue.get_item(asset_type, file_name)
	if item == null:
		push_error("SoundCueHelper: missing %s in catalogue (type %s)" % [file_name, asset_type])
		return null
	if not item.loaded or item.resource == null:
		push_error("SoundCueHelper: %s not loaded" % file_name)
		return null
	var stream: AudioStream = item.resource as AudioStream
	if stream == null:
		push_error("SoundCueHelper: %s is not an AudioStream" % file_name)
		return null
	return stream


func stop(id: StringName, fade_out_sec: float = -1.0) -> void:
	if id == &"":
		push_error("SoundCueHelper.stop: id is empty")
		return
	var sound: SoundService = _get_sound()
	if sound == null:
		return
	var fade: float = fade_out_sec
	if fade < 0.0:
		fade = _default_fade_out(id)
	sound.stop(id, fade)
	_active_kinds.erase(id)


func _default_fade_out(id: StringName) -> float:
	if not _active_kinds.has(id):
		return 0.0
	if _active_kinds[id] == Enums.SoundKind.OST as int:
		return _OST_FADE_DEFAULT_SEC
	return 0.0


func stop_dialogue_vo() -> void:
	# Drop unconsumed pending so a silent line does not inherit the prior VO.
	_vo_tracker.clear()
	stop(DIALOGUE_VO_ID, 0.0)


func stop_log_vo() -> void:
	stop(LOG_VO_REPLAY_ID, 0.0)


func stop_kind(kind: Enums.SoundKind, fade_out_sec: float = 0.0) -> void:
	if kind == Enums.SoundKind.NONE:
		push_error("SoundCueHelper.stop_kind: kind is NONE")
		return
	var sound: SoundService = _get_sound()
	if sound == null:
		return
	if fade_out_sec > 0.0:
		var ids: Array[StringName] = _ids_of_kind(kind)
		for id: StringName in ids:
			sound.stop(id, fade_out_sec)
			_active_kinds.erase(id)
		return
	sound.stop_kind(kind)
	_erase_kind(kind)


## Stop looping plays of [param kind] only (beds). One-shots stay.
func stop_loops(kind: Enums.SoundKind, fade_out_sec: float = 0.0) -> void:
	if kind == Enums.SoundKind.NONE:
		push_error("SoundCueHelper.stop_loops: kind is NONE")
		return
	var sound: SoundService = _get_sound()
	if sound == null:
		return
	var ids: Array[StringName] = sound.looping_ids(kind)
	if fade_out_sec > 0.0:
		for id: StringName in ids:
			sound.stop(id, fade_out_sec)
			_active_kinds.erase(id)
		return
	sound.stop_loops(kind)
	for id: StringName in ids:
		_active_kinds.erase(id)


func _ids_of_kind(kind: Enums.SoundKind) -> Array[StringName]:
	var ids: Array[StringName] = []
	var kind_i: int = kind as int
	for id: StringName in _active_kinds:
		if _active_kinds[id] == kind_i:
			ids.append(id)
	return ids


func _erase_kind(kind: Enums.SoundKind) -> void:
	for id: StringName in _ids_of_kind(kind):
		_active_kinds.erase(id)


func stop_all(fade_out_sec: float = 0.0) -> void:
	var sound: SoundService = _get_sound()
	if sound == null:
		return
	if fade_out_sec > 0.0:
		var ids: Array[StringName] = []
		for id: StringName in _active_kinds:
			ids.append(id)
		for id: StringName in ids:
			sound.stop(id, fade_out_sec)
		_active_kinds.clear()
		return
	sound.stop_all()
	_active_kinds.clear()


## Factor multiplies the volume stored when this id started (1.0 = restore).
func set_volume_factor(id: StringName, factor: float, fade_sec: float = 0.0) -> void:
	if id == &"":
		push_error("SoundCueHelper.set_volume_factor: id is empty")
		return
	if factor <= 0.0:
		push_error("SoundCueHelper.set_volume_factor: factor must be > 0")
		return
	var sound: SoundService = _get_sound()
	if sound == null:
		return
	sound.set_volume_factor(id, factor, fade_sec)


func pause_vo() -> void:
	var sound: SoundService = _get_sound()
	if sound == null:
		return
	sound.pause_kind(Enums.SoundKind.VO)


func resume_vo() -> void:
	var sound: SoundService = _get_sound()
	if sound == null:
		return
	sound.resume_kind(Enums.SoundKind.VO)


## Drop tracking after Novel/SoundHandler is cancelled (pools already gone).
func clear_active_tracking() -> void:
	_active_kinds.clear()
