class_name InstructionCompileBalloon
extends RefCounted
## `[balloon]` hide / show (box gap; does not advance the line).


static func compile(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	if tokens.size() != 2:
		push_error(
			"InstructionCompileBalloon: expects [balloon] [hide|show], got '%s'" % raw
		)
		return null
	match tokens[1]:
		"hide":
			return InstructionCompileUtil.bind_method(
				director, "run_balloon_hide", [], should_wait, raw
			)
		"show":
			return InstructionCompileUtil.bind_method(
				director, "run_balloon_show", [], should_wait, raw
			)
		_:
			push_error(
				"InstructionCompileBalloon: unknown action '%s' in '%s'" % [tokens[1], raw]
			)
			return null
