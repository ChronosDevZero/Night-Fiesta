class_name InstructionCompileScreenText
extends RefCounted
## `[screen_text]` cinematic black card (+ optional delayed subtitle).


static func compile(
	tokens: PackedStringArray,
	should_wait: bool,
	director: SceneDirector,
	raw: String,
) -> InstructionStep:
	# [screen_text] [text] [font_size] [color] [font] [hold] [fade_in] [fade_out]
	# optional: [subtitle] [sub_size] [sub_in_delay] [sub_out_delay]
	# Underscores in subtitle → spaces (e.g. No_Mans_Land).
	if tokens.size() != 8 and tokens.size() != 12:
		push_error(
			"InstructionCompileScreenText: expects [screen_text] [text] [font_size] [color] [font] [hold_sec] [fade_in_sec] [fade_out_sec] ([subtitle] [sub_size] [sub_in_delay] [sub_out_delay])?, got '%s'"
			% raw
		)
		return null
	if tokens[1].is_empty():
		push_error("InstructionCompileScreenText: text is empty in '%s'" % raw)
		return null
	if not tokens[2].is_valid_float():
		push_error("InstructionCompileScreenText: font_size must be a number in '%s'" % raw)
		return null
	var font_size: int = int(tokens[2].to_float())
	if font_size <= 0:
		push_error("InstructionCompileScreenText: font_size must be > 0 in '%s'" % raw)
		return null
	var color: Color = InstructionCompileUtil.parse_color(tokens[3], raw)
	if color.a < 0.0:
		return null
	if tokens[4].is_empty():
		push_error("InstructionCompileScreenText: font is empty in '%s'" % raw)
		return null
	if (
		not tokens[5].is_valid_float()
		or not tokens[6].is_valid_float()
		or not tokens[7].is_valid_float()
	):
		push_error("InstructionCompileScreenText: hold/fade times must be floats in '%s'" % raw)
		return null
	var hold_sec: float = tokens[5].to_float()
	var fade_in_sec: float = tokens[6].to_float()
	var fade_out_sec: float = tokens[7].to_float()
	if hold_sec < 0.0 or fade_in_sec < 0.0 or fade_out_sec < 0.0:
		push_error("InstructionCompileScreenText: times must be >= 0 in '%s'" % raw)
		return null
	var subtitle: String = ""
	var sub_size: int = 36
	var sub_in_delay: float = 0.0
	var sub_out_delay: float = 0.0
	if tokens.size() == 12:
		if tokens[8].is_empty():
			push_error("InstructionCompileScreenText: subtitle is empty in '%s'" % raw)
			return null
		subtitle = tokens[8].replace("_", " ")
		if not tokens[9].is_valid_float():
			push_error("InstructionCompileScreenText: sub_size must be a number in '%s'" % raw)
			return null
		sub_size = int(tokens[9].to_float())
		if sub_size <= 0:
			push_error("InstructionCompileScreenText: sub_size must be > 0 in '%s'" % raw)
			return null
		if not tokens[10].is_valid_float() or not tokens[11].is_valid_float():
			push_error(
				"InstructionCompileScreenText: subtitle delays must be floats in '%s'" % raw
			)
			return null
		sub_in_delay = tokens[10].to_float()
		sub_out_delay = tokens[11].to_float()
		if sub_in_delay < 0.0 or sub_out_delay < 0.0:
			push_error("InstructionCompileScreenText: subtitle delays must be >= 0 in '%s'" % raw)
			return null
	return InstructionCompileUtil.bind_method(
		director,
		"run_screen_text",
		[
			tokens[1],
			font_size,
			color,
			hold_sec,
			fade_in_sec,
			fade_out_sec,
			subtitle,
			sub_size,
			sub_in_delay,
			sub_out_delay,
		],
		should_wait,
		raw,
	)
