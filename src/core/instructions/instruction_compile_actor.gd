class_name InstructionCompileActor
extends RefCounted
## `[actor]` clear / fade_in / fade_out / expression.


static func compile(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() < 2:
		push_error("InstructionCompileActor: actor expects an action, got '%s'" % raw)
		return null
	var action: String = tokens[1]
	if action == "clear":
		if tokens.size() != 2:
			push_error(
				"InstructionCompileActor: actor clear expects [actor] [clear], got '%s'" % raw
			)
			return null
		return InstructionCompileUtil.bind_method(
			director, "clear_actors", [], should_wait, raw
		)
	var transition_id: Enums.ActorTransitionId = InstructionTokenMap.actor_transition_from_string(
		action
	)
	if transition_id == Enums.ActorTransitionId.NONE:
		push_error(
			"InstructionCompileActor: unknown actor action '%s' in '%s'" % [action, raw]
		)
		return null
	if (
		transition_id == Enums.ActorTransitionId.FADE_IN
		or transition_id == Enums.ActorTransitionId.EXPRESSION
	):
		return _compile_slot_transition(
			tokens, should_wait, director, raw, action, transition_id
		)
	if transition_id == Enums.ActorTransitionId.FADE_OUT:
		if tokens.size() != 3:
			push_error(
				"InstructionCompileActor: actor fade_out expects [actor] [fade_out] [file], got '%s'"
				% raw
			)
			return null
		if tokens[2].is_empty():
			push_error("InstructionCompileActor: actor file_name is empty in '%s'" % raw)
			return null
		return InstructionCompileUtil.bind_method(
			director,
			"run_actor_transition",
			[StringName(tokens[2]), transition_id, Enums.ActorSlot.NONE],
			should_wait,
			raw,
		)
	push_error("InstructionCompileActor: unsupported actor transition in '%s'" % raw)
	return null


static func _compile_slot_transition(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
	action: String,
	transition_id: Enums.ActorTransitionId,
) -> InstructionStep:
	if tokens.size() != 4 and tokens.size() != 5:
		push_error(
			(
				"InstructionCompileActor: actor %s expects [actor] [%s] [file] [slot] [zoom?], got '%s'"
				% [action, action, raw]
			)
		)
		return null
	if tokens[2].is_empty():
		push_error("InstructionCompileActor: actor file_name is empty in '%s'" % raw)
		return null
	var slot: Enums.ActorSlot = InstructionTokenMap.actor_slot_from_string(tokens[3])
	if slot == Enums.ActorSlot.NONE:
		push_error(
			"InstructionCompileActor: unknown actor slot '%s' in '%s'" % [tokens[3], raw]
		)
		return null
	# Expression may omit zoom (inherit occupant); fade_in defaults to 1.0.
	var zoom: float = -1.0 if transition_id == Enums.ActorTransitionId.EXPRESSION else 1.0
	if tokens.size() == 5:
		if not tokens[4].is_valid_float():
			push_error(
				"InstructionCompileActor: actor zoom must be a float, got '%s' in '%s'"
				% [tokens[4], raw]
			)
			return null
		zoom = tokens[4].to_float()
		if zoom <= 0.0:
			push_error(
				"InstructionCompileActor: actor zoom must be > 0, got '%s' in '%s'"
				% [tokens[4], raw]
			)
			return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_actor_transition",
		[StringName(tokens[2]), transition_id, slot, zoom],
		should_wait,
		raw,
	)
