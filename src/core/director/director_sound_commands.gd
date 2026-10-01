class_name DirectorSoundCommands
extends RefCounted
## Instruction sound play/stop/volume — bodies for SceneDirector.run_sound_* façades.


var _director: SceneDirector


func _init(p_director: SceneDirector) -> void:
	_director = p_director


func play(
	kind: Enums.SoundKind,
	file_name: StringName,
	fade_in_sec: float = -1.0,
	from_position: float = 0.0,
	volume_linear: float = 1.0,
	loop: bool = false,
) -> void:
	var helper: SoundCueHelper = _director.get_sound_helper()
	if helper == null:
		return
	if file_name == &"":
		push_error("DirectorSoundCommands.play: file_name is empty")
		return
	if volume_linear <= 0.0:
		push_error("DirectorSoundCommands.play: volume_linear must be > 0")
		return
	var volume_db: float = linear_to_db(volume_linear)
	match kind:
		Enums.SoundKind.OST:
			var ost_fade: float = fade_in_sec if fade_in_sec >= 0.0 else 0.5
			helper.play_ost(file_name, ost_fade, from_position, volume_db)
		Enums.SoundKind.SFX:
			var sfx_fade: float = 0.0 if fade_in_sec < 0.0 else fade_in_sec
			helper.play_sfx(file_name, sfx_fade, Vector2.ZERO, volume_db, loop)
		Enums.SoundKind.VO:
			var vo_fade: float = 0.0 if fade_in_sec < 0.0 else fade_in_sec
			# Catch-up: stash for the land line; skipped lines clear the stash.
			if _director.is_midload_active() and _director._midload_helper != null:
				_director._midload_helper.stash_vo(file_name, vo_fade, volume_db)
				return
			helper.play_vo(file_name, vo_fade, volume_db)
		_:
			push_error("DirectorSoundCommands.play: kind is NONE")


func set_volume(file_name: StringName, factor: float, fade_sec: float = 0.0) -> void:
	var helper: SoundCueHelper = _director.get_sound_helper()
	if helper == null:
		return
	if file_name == &"":
		push_error("DirectorSoundCommands.set_volume: file_name is empty")
		return
	if factor <= 0.0:
		push_error("DirectorSoundCommands.set_volume: factor must be > 0")
		return
	if fade_sec < 0.0:
		push_error("DirectorSoundCommands.set_volume: fade_sec must be >= 0")
		return
	helper.set_volume_factor(file_name, factor, fade_sec)


func stop(file_name: StringName, fade_out_sec: float = -1.0) -> void:
	var helper: SoundCueHelper = _director.get_sound_helper()
	if helper == null:
		return
	helper.stop(file_name, fade_out_sec)


func stop_kind(kind: Enums.SoundKind, fade_out_sec: float = 0.0) -> void:
	var helper: SoundCueHelper = _director.get_sound_helper()
	if helper == null:
		return
	helper.stop_kind(kind, fade_out_sec)


func stop_loops(kind: Enums.SoundKind, fade_out_sec: float = 0.0) -> void:
	var helper: SoundCueHelper = _director.get_sound_helper()
	if helper == null:
		return
	helper.stop_loops(kind, fade_out_sec)


func stop_all() -> void:
	var helper: SoundCueHelper = _director.get_sound_helper()
	if helper == null:
		return
	helper.stop_all()
