extends RefCounted
class_name InstructionCompiler

const _TOKEN_RE := "\\[([^\\]]+)\\]"


static func compile(lines: PackedStringArray, director: SceneDirector) -> Array[InstructionStep]:
	var out: Array[InstructionStep] = []
	if director == null:
		push_error("InstructionCompiler: director is null")
		return out
	for line: String in lines:
		var step: InstructionStep = _compile_line(line, director)
		if step != null:
			out.append(step)
	return out


static func _compile_line(raw: String, director: SceneDirector) -> InstructionStep:
	var stripped: String = raw.strip_edges()
	if stripped.is_empty() or stripped.begins_with("#"):
		return null
	var tokens: PackedStringArray = _bracket_tokens(stripped)
	if tokens.is_empty():
		push_error("InstructionCompiler: no bracket tokens in '%s'" % raw)
		return null
	var should_wait: bool = tokens[tokens.size() - 1] == "wait"
	if should_wait:
		tokens = tokens.slice(0, tokens.size() - 1)
	if tokens.is_empty():
		push_error("InstructionCompiler: only [wait] on line '%s'" % raw)
		return null
	var kind: String = tokens[0]
	match kind:
		"transition":
			return _compile_transition(tokens, should_wait, director, raw)
		"builder":
			return _compile_builder(tokens, should_wait, director, raw)
		"spawner":
			return _compile_spawner(tokens, should_wait, director, raw)
		"dialogue":
			return _compile_dialogue(tokens, should_wait, director, raw)
		"background":
			return _compile_background(tokens, should_wait, director, raw)
		"actor":
			return _compile_actor(tokens, should_wait, director, raw)
		"delay":
			return _compile_delay(tokens, should_wait, director, raw)
		"clear_log":
			return _bind_method(director, "clear_log", [], should_wait, raw)
		"end_scene":
			return _bind_method(director, "request_end_scene", [], should_wait, raw)
		"end_game", "quit":
			return _bind_method(director, "request_end_game", [], should_wait, raw)
		_:
			push_error("InstructionCompiler: unknown kind '%s' in '%s'" % [kind, raw])
			return null


static func _compile_transition(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 2:
		push_error("InstructionCompiler: transition expects [transition] [name], got '%s'" % raw)
		return null
	var transition_id: Enums.TransitionId = InstructionTokenMap.transition_from_string(tokens[1])
	if transition_id == Enums.TransitionId.NONE:
		push_error("InstructionCompiler: unknown transition '%s' in '%s'" % [tokens[1], raw])
		return null
	return _bind_method(director, "run_transition", [transition_id], should_wait, raw)


static func _compile_builder(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 4 or tokens[1] != "wait_resource":
		push_error(
			"InstructionCompiler: builder expects [builder] [wait_resource] [type] [name], got '%s'"
			% raw
		)
		return null
	var asset_type: Enums.AssetType = InstructionTokenMap.asset_type_from_string(tokens[2])
	if asset_type == Enums.AssetType.NONE:
		push_error("InstructionCompiler: unknown resource_type '%s' in '%s'" % [tokens[2], raw])
		return null
	return _bind_method(
		director,
		"wait_for_resource",
		[asset_type, StringName(tokens[3])],
		should_wait,
		raw,
	)


static func _compile_spawner(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 3 or tokens[1] != "ensure":
		push_error(
			"InstructionCompiler: spawner expects [spawner] [ensure] [file_name], got '%s'"
			% raw
		)
		return null
	if tokens[2].is_empty():
		push_error("InstructionCompiler: spawner file_name is empty in '%s'" % raw)
		return null
	return _bind_method(
		director,
		"ensure_spawned",
		[StringName(tokens[2])],
		should_wait,
		raw,
	)


static func _compile_dialogue(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 4 or tokens[1] != "play":
		push_error(
			"InstructionCompiler: dialogue expects [dialogue] [play] [file_name] [cue], got '%s'"
			% raw
		)
		return null
	if tokens[3].is_empty():
		push_error("InstructionCompiler: dialogue cue is empty in '%s'" % raw)
		return null
	return _bind_method(
		director,
		"play_dialogue",
		[StringName(tokens[2]), tokens[3]],
		should_wait,
		raw,
	)


static func _compile_background(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 3 or tokens[1] != "set":
		push_error(
			"InstructionCompiler: background expects [background] [set] [file_name], got '%s'"
			% raw
		)
		return null
	if tokens[2].is_empty():
		push_error("InstructionCompiler: background file_name is empty in '%s'" % raw)
		return null
	return _bind_method(
		director,
		"set_background",
		[StringName(tokens[2])],
		should_wait,
		raw,
	)


static func _compile_actor(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() < 2:
		push_error("InstructionCompiler: actor expects an action, got '%s'" % raw)
		return null
	var action: String = tokens[1]
	if action == "clear":
		if tokens.size() != 2:
			push_error("InstructionCompiler: actor clear expects [actor] [clear], got '%s'" % raw)
			return null
		return _bind_method(director, "clear_actors", [], should_wait, raw)
	var transition_id: Enums.ActorTransitionId = InstructionTokenMap.actor_transition_from_string(
		action
	)
	if transition_id == Enums.ActorTransitionId.NONE:
		push_error("InstructionCompiler: unknown actor action '%s' in '%s'" % [action, raw])
		return null
	if transition_id == Enums.ActorTransitionId.FADE_IN:
		if tokens.size() != 4 and tokens.size() != 5:
			push_error(
				"InstructionCompiler: actor fade_in expects [actor] [fade_in] [file] [slot] [zoom?], got '%s'"
				% raw
			)
			return null
		if tokens[2].is_empty():
			push_error("InstructionCompiler: actor file_name is empty in '%s'" % raw)
			return null
		var slot: Enums.ActorSlot = InstructionTokenMap.actor_slot_from_string(tokens[3])
		if slot == Enums.ActorSlot.NONE:
			push_error("InstructionCompiler: unknown actor slot '%s' in '%s'" % [tokens[3], raw])
			return null
		var zoom: float = 1.0
		if tokens.size() == 5:
			if not tokens[4].is_valid_float():
				push_error(
					"InstructionCompiler: actor zoom must be a float, got '%s' in '%s'"
					% [tokens[4], raw]
				)
				return null
			zoom = tokens[4].to_float()
			if zoom <= 0.0:
				push_error(
					"InstructionCompiler: actor zoom must be > 0, got '%s' in '%s'"
					% [tokens[4], raw]
				)
				return null
		return _bind_method(
			director,
			"run_actor_transition",
			[StringName(tokens[2]), transition_id, slot, zoom],
			should_wait,
			raw,
		)
	if transition_id == Enums.ActorTransitionId.FADE_OUT:
		if tokens.size() != 3:
			push_error(
				"InstructionCompiler: actor fade_out expects [actor] [fade_out] [file], got '%s'"
				% raw
			)
			return null
		if tokens[2].is_empty():
			push_error("InstructionCompiler: actor file_name is empty in '%s'" % raw)
			return null
		return _bind_method(
			director,
			"run_actor_transition",
			[StringName(tokens[2]), transition_id, Enums.ActorSlot.NONE],
			should_wait,
			raw,
		)
	push_error("InstructionCompiler: unsupported actor transition in '%s'" % raw)
	return null


static func _compile_delay(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 2:
		push_error("InstructionCompiler: delay expects [delay] [milliseconds], got '%s'" % raw)
		return null
	if not tokens[1].is_valid_int():
		push_error("InstructionCompiler: delay ms must be an int, got '%s' in '%s'" % [tokens[1], raw])
		return null
	var milliseconds: int = tokens[1].to_int()
	if milliseconds < 0:
		push_error("InstructionCompiler: delay ms must be >= 0, got '%s'" % raw)
		return null
	return _bind_method(director, "delay_ms", [milliseconds], should_wait, raw)


static func _bind_method(
	director: SceneDirector,
	method_name: StringName,
	args: Array,
	should_wait: bool,
	raw: String,
) -> InstructionStep:
	if not director.has_method(method_name):
		push_error(
			"InstructionCompiler: director missing %s for '%s'" % [method_name, raw]
		)
		return null
	var action: Callable = Callable(director, method_name)
	if not args.is_empty():
		action = action.bindv(args)
	return InstructionStep.new(action, should_wait)


static func _bracket_tokens(line: String) -> PackedStringArray:
	var regex := RegEx.new()
	var err: Error = regex.compile(_TOKEN_RE)
	if err != OK:
		push_error("InstructionCompiler: regex compile failed")
		return PackedStringArray()
	var tokens: PackedStringArray = PackedStringArray()
	for m: RegExMatch in regex.search_all(line):
		tokens.append(m.get_string(1).strip_edges())
	return tokens
