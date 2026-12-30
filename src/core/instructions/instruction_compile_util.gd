class_name InstructionCompileUtil
extends RefCounted
## Shared bind + bracket token helpers for instruction kind modules.


const TOKEN_RE := "\\[([^\\]]+)\\]"


static func bind_method(
	director: SceneDirector,
	method_name: StringName,
	args: Array,
	should_wait: bool,
	raw: String,
) -> InstructionStep:
	if not director.has_method(method_name):
		push_error(
			"InstructionCompileUtil: director missing %s for '%s'" % [method_name, raw]
		)
		return null
	var action: Callable = Callable(director, method_name)
	if not args.is_empty():
		action = action.bindv(args)
	return InstructionStep.new(action, should_wait)


static func bracket_tokens(line: String) -> PackedStringArray:
	var regex := RegEx.new()
	var err: Error = regex.compile(TOKEN_RE)
	if err != OK:
		push_error("InstructionCompileUtil: regex compile failed")
		return PackedStringArray()
	var tokens: PackedStringArray = PackedStringArray()
	for m: RegExMatch in regex.search_all(line):
		tokens.append(m.get_string(1).strip_edges())
	return tokens


## Named palette / #rrggbb. Invalid → Color with a < 0.
static func parse_color(token: String, raw: String) -> Color:
	var lower: String = token.to_lower()
	match lower:
		"white":
			return Color.WHITE
		"black":
			return UiPalette.BLACK
		"cream":
			return UiPalette.CREAM
		"gold":
			return UiPalette.GOLD
		"gold_rest":
			return UiPalette.GOLD_REST
		"blue":
			return Color(0.42, 0.68, 1.0, 1.0)
		_:
			if token.begins_with("#") and Color.html_is_valid(token):
				return Color.html(token)
			push_error(
				"InstructionCompileUtil: unknown color '%s' in '%s'" % [token, raw]
			)
			return Color(0, 0, 0, -1.0)
