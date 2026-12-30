class_name InstructionCompileOverlay
extends RefCounted
## `[overlay]` show / hide / clear.


static func compile(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() < 2:
		push_error("InstructionCompileOverlay: overlay expects an action, got '%s'" % raw)
		return null
	match tokens[1]:
		"show":
			return _compile_show(tokens, should_wait, director, raw)
		"hide":
			return _compile_hide(tokens, should_wait, director, raw)
		"fade":
			return _compile_fade(tokens, should_wait, director, raw)
		"black":
			return _compile_black(tokens, should_wait, director, raw)
		"clear":
			if tokens.size() != 2:
				push_error(
					"InstructionCompileOverlay: overlay clear expects [overlay] [clear], got '%s'"
					% raw
				)
				return null
			return InstructionCompileUtil.bind_method(
				director, "run_overlay_clear", [], should_wait, raw
			)
		_:
			push_error(
				"InstructionCompileOverlay: unknown action '%s' in '%s'" % [tokens[1], raw]
			)
			return null


static func _compile_show(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	# [overlay] [show] [id] [file] [z] [x] [y] [scale?] [rot_deg?]
	if tokens.size() < 7 or tokens.size() > 9:
		push_error(
			"InstructionCompileOverlay: show expects [overlay] [show] [id] [file] [z] [x] [y] [scale?] [rot_deg?], got '%s'"
			% raw
		)
		return null
	if tokens[2].is_empty() or tokens[3].is_empty():
		push_error("InstructionCompileOverlay: id/file empty in '%s'" % raw)
		return null
	if not tokens[4].is_valid_float() or not tokens[5].is_valid_float() or not tokens[6].is_valid_float():
		push_error("InstructionCompileOverlay: z/x/y must be floats in '%s'" % raw)
		return null
	var scale: float = 1.0
	var rot_deg: float = 0.0
	if tokens.size() >= 8:
		if not tokens[7].is_valid_float():
			push_error("InstructionCompileOverlay: scale must be a float in '%s'" % raw)
			return null
		scale = tokens[7].to_float()
		if scale <= 0.0:
			push_error("InstructionCompileOverlay: scale must be > 0 in '%s'" % raw)
			return null
	if tokens.size() == 9:
		if not tokens[8].is_valid_float():
			push_error("InstructionCompileOverlay: rot_deg must be a float in '%s'" % raw)
			return null
		rot_deg = tokens[8].to_float()
	return InstructionCompileUtil.bind_method(
		director,
		"run_overlay_show",
		[
			StringName(tokens[2]),
			StringName(tokens[3]),
			int(tokens[4].to_float()),
			tokens[5].to_float(),
			tokens[6].to_float(),
			scale,
			rot_deg,
		],
		should_wait,
		raw,
	)


static func _compile_hide(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 3:
		push_error(
			"InstructionCompileOverlay: hide expects [overlay] [hide] [id], got '%s'" % raw
		)
		return null
	if tokens[2].is_empty():
		push_error("InstructionCompileOverlay: id empty in '%s'" % raw)
		return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_overlay_hide",
		[StringName(tokens[2])],
		should_wait,
		raw,
	)


static func _compile_fade(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	# [overlay] [fade] [id] [in|out] [sec]
	if tokens.size() != 5:
		push_error(
			"InstructionCompileOverlay: fade expects [overlay] [fade] [id] [in|out] [sec], got '%s'"
			% raw
		)
		return null
	if tokens[2].is_empty():
		push_error("InstructionCompileOverlay: fade id empty in '%s'" % raw)
		return null
	if not tokens[4].is_valid_float():
		push_error("InstructionCompileOverlay: fade sec must be a float in '%s'" % raw)
		return null
	var duration_sec: float = tokens[4].to_float()
	if duration_sec < 0.0:
		push_error("InstructionCompileOverlay: fade sec must be >= 0 in '%s'" % raw)
		return null
	match tokens[3]:
		"in":
			return InstructionCompileUtil.bind_method(
				director,
				"run_overlay_fade_in",
				[StringName(tokens[2]), duration_sec],
				should_wait,
				raw,
			)
		"out":
			return InstructionCompileUtil.bind_method(
				director,
				"run_overlay_fade_out",
				[StringName(tokens[2]), duration_sec],
				should_wait,
				raw,
			)
		_:
			push_error(
				"InstructionCompileOverlay: fade expects in|out, got '%s' in '%s'"
				% [tokens[3], raw]
			)
			return null


static func _compile_black(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 3:
		push_error(
			"InstructionCompileOverlay: black expects [overlay] [black] [show|hide], got '%s'"
			% raw
		)
		return null
	match tokens[2]:
		"show":
			return InstructionCompileUtil.bind_method(
				director, "run_overlay_black_show", [], should_wait, raw
			)
		"hide":
			return InstructionCompileUtil.bind_method(
				director, "run_overlay_black_hide", [], should_wait, raw
			)
		_:
			push_error(
				"InstructionCompileOverlay: black expects show|hide, got '%s' in '%s'"
				% [tokens[2], raw]
			)
			return null
