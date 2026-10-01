class_name InstructionCompiler
extends RefCounted
## Sole entry: lines → `Array[InstructionStep]`. Kind bodies live in compile_* modules.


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
	var tokens: PackedStringArray = InstructionCompileUtil.bracket_tokens(stripped)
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
			return InstructionCompileBeats.compile_transition(tokens, should_wait, director, raw)
		"flash":
			return InstructionCompileBeats.compile_flash(tokens, should_wait, director, raw)
		"builder":
			return InstructionCompileBeats.compile_builder(tokens, should_wait, director, raw)
		"spawner":
			return InstructionCompileBeats.compile_spawner(tokens, should_wait, director, raw)
		"dialogue":
			return InstructionCompileBeats.compile_dialogue(tokens, should_wait, director, raw)
		"background":
			return InstructionCompileBeats.compile_background(tokens, should_wait, director, raw)
		"actor":
			return InstructionCompileActor.compile(tokens, should_wait, director, raw)
		"delay":
			return InstructionCompileBeats.compile_delay(tokens, should_wait, director, raw)
		"sound":
			return InstructionCompileSound.compile(tokens, should_wait, director, raw)
		"overlay":
			return InstructionCompileOverlay.compile(tokens, should_wait, director, raw)
		"screen_text":
			return InstructionCompileScreenText.compile(tokens, should_wait, director, raw)
		"balloon":
			return InstructionCompileBalloon.compile(tokens, should_wait, director, raw)
		"main_menu":
			return InstructionCompileBeats.compile_main_menu(tokens, should_wait, director, raw)
		"credits":
			return InstructionCompileBeats.compile_credits(tokens, should_wait, director, raw)
		"clear_log":
			return InstructionCompileUtil.bind_method(
				director, "clear_log", [], should_wait, raw
			)
		"end_scene":
			return InstructionCompileUtil.bind_method(
				director, "request_end_scene", [], should_wait, raw
			)
		"end_game", "quit":
			return InstructionCompileUtil.bind_method(
				director, "request_end_game", [], should_wait, raw
			)
		_:
			push_error("InstructionCompiler: unknown kind '%s' in '%s'" % [kind, raw])
			return null
