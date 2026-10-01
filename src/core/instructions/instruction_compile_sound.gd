class_name InstructionCompileSound
extends RefCounted
## `[sound]` play / volume / stop / stop_kind / stop_loops / stop_all.


static func compile(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() < 2:
		push_error("InstructionCompileSound: sound expects an action, got '%s'" % raw)
		return null
	var action: String = tokens[1]
	match action:
		"play":
			return _compile_play(tokens, should_wait, director, raw)
		"volume":
			return _compile_volume(tokens, should_wait, director, raw)
		"stop":
			return _compile_stop(tokens, should_wait, director, raw)
		"stop_kind":
			return _compile_stop_kind(tokens, should_wait, director, raw)
		"stop_loops":
			return _compile_stop_loops(tokens, should_wait, director, raw)
		"stop_all":
			if tokens.size() != 2:
				push_error(
					"InstructionCompileSound: sound stop_all expects [sound] [stop_all], got '%s'"
					% raw
				)
				return null
			return InstructionCompileUtil.bind_method(
				director, "run_sound_stop_all", [], should_wait, raw
			)
		_:
			push_error("InstructionCompileSound: unknown sound action '%s' in '%s'" % [action, raw])
			return null


static func _compile_play(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	var work: PackedStringArray = tokens.duplicate()
	var loop: bool = false
	if work.size() >= 5 and work[work.size() - 1] == "loop":
		loop = true
		work = work.slice(0, work.size() - 1)
	if work.size() < 4 or work.size() > 7:
		push_error(
			"InstructionCompileSound: sound play expects [sound] [play] [ost|sfx|voice] [file] [fade_in?] [from_sec?] [volume_linear?] [loop?], got '%s'"
			% raw
		)
		return null
	var play_kind: Enums.SoundKind = InstructionTokenMap.sound_kind_from_string(work[2])
	if play_kind == Enums.SoundKind.NONE:
		push_error(
			"InstructionCompileSound: unknown sound kind '%s' in '%s'" % [work[2], raw]
		)
		return null
	if work[3].is_empty():
		push_error("InstructionCompileSound: sound file_name is empty in '%s'" % raw)
		return null
	var fade_in_sec: float = -1.0
	var from_position: float = 0.0
	var volume_linear: float = 1.0
	if work.size() >= 5:
		if not work[4].is_valid_float():
			push_error(
				"InstructionCompileSound: sound play fade_in must be a float, got '%s' in '%s'"
				% [work[4], raw]
			)
			return null
		fade_in_sec = work[4].to_float()
		if fade_in_sec < 0.0:
			push_error(
				"InstructionCompileSound: sound play fade_in must be >= 0, got '%s'" % raw
			)
			return null
	if work.size() >= 6:
		if not work[5].is_valid_float():
			push_error(
				"InstructionCompileSound: sound play from_sec must be a float, got '%s' in '%s'"
				% [work[5], raw]
			)
			return null
		from_position = work[5].to_float()
		if from_position < 0.0:
			push_error(
				"InstructionCompileSound: sound play from_sec must be >= 0, got '%s'" % raw
			)
			return null
	if work.size() == 7:
		if not work[6].is_valid_float():
			push_error(
				"InstructionCompileSound: sound play volume_linear must be a float, got '%s' in '%s'"
				% [work[6], raw]
			)
			return null
		volume_linear = work[6].to_float()
		if volume_linear <= 0.0:
			push_error(
				"InstructionCompileSound: sound play volume_linear must be > 0, got '%s'" % raw
			)
			return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_sound_play",
		[play_kind, StringName(work[3]), fade_in_sec, from_position, volume_linear, loop],
		should_wait,
		raw,
	)


static func _compile_volume(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 4 and tokens.size() != 5:
		push_error(
			"InstructionCompileSound: sound volume expects [sound] [volume] [file] [factor] [fade_sec?], got '%s'"
			% raw
		)
		return null
	if tokens[2].is_empty():
		push_error("InstructionCompileSound: sound file_name is empty in '%s'" % raw)
		return null
	if not tokens[3].is_valid_float():
		push_error(
			"InstructionCompileSound: sound volume factor must be a float, got '%s' in '%s'"
			% [tokens[3], raw]
		)
		return null
	var factor: float = tokens[3].to_float()
	if factor <= 0.0:
		push_error(
			"InstructionCompileSound: sound volume factor must be > 0, got '%s'" % raw
		)
		return null
	var fade_sec: float = 0.0
	if tokens.size() == 5:
		if not tokens[4].is_valid_float():
			push_error(
				"InstructionCompileSound: sound volume fade_sec must be a float, got '%s' in '%s'"
				% [tokens[4], raw]
			)
			return null
		fade_sec = tokens[4].to_float()
		if fade_sec < 0.0:
			push_error(
				"InstructionCompileSound: sound volume fade_sec must be >= 0, got '%s'" % raw
			)
			return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_sound_volume",
		[StringName(tokens[2]), factor, fade_sec],
		should_wait,
		raw,
	)


static func _compile_stop(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 3 and tokens.size() != 4:
		push_error(
			"InstructionCompileSound: sound stop expects [sound] [stop] [file] [fade_out?], got '%s'"
			% raw
		)
		return null
	if tokens[2].is_empty():
		push_error("InstructionCompileSound: sound file_name is empty in '%s'" % raw)
		return null
	var fade_out_sec: float = -1.0
	if tokens.size() == 4:
		if not tokens[3].is_valid_float():
			push_error(
				"InstructionCompileSound: sound stop fade_out must be a float, got '%s' in '%s'"
				% [tokens[3], raw]
			)
			return null
		fade_out_sec = tokens[3].to_float()
		if fade_out_sec < 0.0:
			push_error(
				"InstructionCompileSound: sound stop fade_out must be >= 0, got '%s'" % raw
			)
			return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_sound_stop",
		[StringName(tokens[2]), fade_out_sec],
		should_wait,
		raw,
	)


static func _compile_stop_kind(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 3 and tokens.size() != 4:
		push_error(
			"InstructionCompileSound: sound stop_kind expects [sound] [stop_kind] [ost|sfx|voice] [fade_out?], got '%s'"
			% raw
		)
		return null
	var stop_kind: Enums.SoundKind = InstructionTokenMap.sound_kind_from_string(tokens[2])
	if stop_kind == Enums.SoundKind.NONE:
		push_error(
			"InstructionCompileSound: unknown sound kind '%s' in '%s'" % [tokens[2], raw]
		)
		return null
	var stop_kind_fade: float = 0.0
	if tokens.size() == 4:
		if not tokens[3].is_valid_float():
			push_error(
				"InstructionCompileSound: sound stop_kind fade_out must be a float, got '%s' in '%s'"
				% [tokens[3], raw]
			)
			return null
		stop_kind_fade = tokens[3].to_float()
		if stop_kind_fade < 0.0:
			push_error(
				"InstructionCompileSound: sound stop_kind fade_out must be >= 0, got '%s'" % raw
			)
			return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_sound_stop_kind",
		[stop_kind, stop_kind_fade],
		should_wait,
		raw,
	)


static func _compile_stop_loops(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	# [sound] [stop_loops] [fade_out?] — looping SFX beds only
	if tokens.size() != 2 and tokens.size() != 3:
		push_error(
			"InstructionCompileSound: sound stop_loops expects [sound] [stop_loops] [fade_out?], got '%s'"
			% raw
		)
		return null
	var fade_out_sec: float = 0.0
	if tokens.size() == 3:
		if not tokens[2].is_valid_float():
			push_error(
				"InstructionCompileSound: sound stop_loops fade_out must be a float, got '%s' in '%s'"
				% [tokens[2], raw]
			)
			return null
		fade_out_sec = tokens[2].to_float()
		if fade_out_sec < 0.0:
			push_error(
				"InstructionCompileSound: sound stop_loops fade_out must be >= 0, got '%s'" % raw
			)
			return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_sound_stop_loops",
		[Enums.SoundKind.SFX, fade_out_sec],
		should_wait,
		raw,
	)
