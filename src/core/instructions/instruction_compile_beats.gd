class_name InstructionCompileBeats
extends RefCounted
## Remaining kinds: transition, builder, spawner, dialogue, background, delay, menu, credits.


static func compile_transition(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 2:
		push_error(
			"InstructionCompileBeats: transition expects [transition] [name], got '%s'" % raw
		)
		return null
	var transition_id: Enums.TransitionId = InstructionTokenMap.transition_from_string(tokens[1])
	if transition_id == Enums.TransitionId.NONE:
		push_error(
			"InstructionCompileBeats: unknown transition '%s' in '%s'" % [tokens[1], raw]
		)
		return null
	return InstructionCompileUtil.bind_method(
		director, "run_transition", [transition_id], should_wait, raw
	)


static func compile_flash(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	# [flash] [color] [peak_a] [in_sec] [out_sec]
	if tokens.size() != 5:
		push_error(
			"InstructionCompileBeats: flash expects [flash] [color] [peak_a] [in_sec] [out_sec], got '%s'"
			% raw
		)
		return null
	var color: Color = InstructionCompileUtil.parse_color(tokens[1], raw)
	if color.a < 0.0:
		return null
	if (
		not tokens[2].is_valid_float()
		or not tokens[3].is_valid_float()
		or not tokens[4].is_valid_float()
	):
		push_error(
			"InstructionCompileBeats: flash peak_a/in_sec/out_sec must be floats in '%s'" % raw
		)
		return null
	var peak_a: float = tokens[2].to_float()
	var in_sec: float = tokens[3].to_float()
	var out_sec: float = tokens[4].to_float()
	if peak_a < 0.0 or peak_a > 1.0:
		push_error(
			"InstructionCompileBeats: flash peak_a must be 0..1 in '%s'" % raw
		)
		return null
	if in_sec < 0.0 or out_sec < 0.0:
		push_error(
			"InstructionCompileBeats: flash in_sec/out_sec must be >= 0 in '%s'" % raw
		)
		return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_flash",
		[color, peak_a, in_sec, out_sec],
		should_wait,
		raw,
	)


static func compile_builder(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 4 or tokens[1] != "wait_resource":
		push_error(
			"InstructionCompileBeats: builder expects [builder] [wait_resource] [type] [name], got '%s'"
			% raw
		)
		return null
	var asset_type: Enums.AssetType = InstructionTokenMap.asset_type_from_string(tokens[2])
	if asset_type == Enums.AssetType.NONE:
		push_error(
			"InstructionCompileBeats: unknown resource_type '%s' in '%s'" % [tokens[2], raw]
		)
		return null
	return InstructionCompileUtil.bind_method(
		director,
		"wait_for_resource",
		[asset_type, StringName(tokens[3])],
		should_wait,
		raw,
	)


static func compile_spawner(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 3 or tokens[1] != "ensure":
		push_error(
			"InstructionCompileBeats: spawner expects [spawner] [ensure] [file_name], got '%s'"
			% raw
		)
		return null
	if tokens[2].is_empty():
		push_error("InstructionCompileBeats: spawner file_name is empty in '%s'" % raw)
		return null
	return InstructionCompileUtil.bind_method(
		director,
		"ensure_spawned",
		[StringName(tokens[2])],
		should_wait,
		raw,
	)


static func compile_main_menu(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 2:
		push_error(
			"InstructionCompileBeats: main_menu expects [main_menu] [configure|await], got '%s'"
			% raw
		)
		return null
	match tokens[1]:
		"configure":
			return InstructionCompileUtil.bind_method(
				director, "run_configure_main_menu", [], should_wait, raw
			)
		"await":
			return InstructionCompileUtil.bind_method(
				director, "run_await_main_menu", [], should_wait, raw
			)
		_:
			push_error(
				"InstructionCompileBeats: main_menu expects [main_menu] [configure|await], got '%s'"
				% raw
			)
			return null


static func compile_credits(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 2 or tokens[1] != "play":
		push_error(
			"InstructionCompileBeats: credits expects [credits] [play], got '%s'" % raw
		)
		return null
	return InstructionCompileUtil.bind_method(
		director, "play_credits_from_meta", [], should_wait, raw
	)


static func compile_dialogue(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 4 or tokens[1] != "play":
		push_error(
			"InstructionCompileBeats: dialogue expects [dialogue] [play] [file_name] [cue], got '%s'"
			% raw
		)
		return null
	if tokens[3].is_empty():
		push_error("InstructionCompileBeats: dialogue cue is empty in '%s'" % raw)
		return null
	return InstructionCompileUtil.bind_method(
		director,
		"play_dialogue",
		[StringName(tokens[2]), tokens[3]],
		should_wait,
		raw,
	)


static func compile_background(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() < 2:
		push_error(
			"InstructionCompileBeats: background expects an action, got '%s'" % raw
		)
		return null
	match tokens[1]:
		"set":
			if tokens.size() != 3:
				push_error(
					"InstructionCompileBeats: background set expects [background] [set] [file], got '%s'"
					% raw
				)
				return null
			if tokens[2].is_empty():
				push_error("InstructionCompileBeats: background file_name is empty in '%s'" % raw)
				return null
			return InstructionCompileUtil.bind_method(
				director,
				"set_background",
				[StringName(tokens[2])],
				should_wait,
				raw,
			)
		"fade_in":
			if tokens.size() != 3 and tokens.size() != 4:
				push_error(
					"InstructionCompileBeats: background fade_in expects [background] [fade_in] [file] [sec?], got '%s'"
					% raw
				)
				return null
			if tokens[2].is_empty():
				push_error("InstructionCompileBeats: background file_name is empty in '%s'" % raw)
				return null
			var duration_sec: float = 0.8
			if tokens.size() == 4:
				if not tokens[3].is_valid_float():
					push_error(
						"InstructionCompileBeats: fade_in sec must be a float in '%s'" % raw
					)
					return null
				duration_sec = tokens[3].to_float()
				if duration_sec < 0.0:
					push_error(
						"InstructionCompileBeats: fade_in sec must be >= 0 in '%s'" % raw
					)
					return null
			return InstructionCompileUtil.bind_method(
				director,
				"fade_in_background",
				[StringName(tokens[2]), duration_sec],
				should_wait,
				raw,
			)
		_:
			push_error(
				"InstructionCompileBeats: unknown background action '%s' in '%s'"
				% [tokens[1], raw]
			)
			return null


static func compile_delay(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 2:
		push_error(
			"InstructionCompileBeats: delay expects [delay] [milliseconds], got '%s'" % raw
		)
		return null
	if not tokens[1].is_valid_int():
		push_error(
			"InstructionCompileBeats: delay ms must be an int, got '%s' in '%s'"
			% [tokens[1], raw]
		)
		return null
	var milliseconds: int = tokens[1].to_int()
	if milliseconds < 0:
		push_error("InstructionCompileBeats: delay ms must be >= 0, got '%s'" % raw)
		return null
	return InstructionCompileUtil.bind_method(
		director, "delay_ms", [milliseconds], should_wait, raw
	)
