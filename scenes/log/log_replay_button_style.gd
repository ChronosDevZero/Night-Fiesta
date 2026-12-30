class_name LogReplayButtonStyle
extends RefCounted
## Shared speaker-icon styling for log VO replay buttons.


const ICON: Texture2D = preload("res://assets/ui/speaker_icon.png")
const BUTTON_SIZE := Vector2(28, 28)
const ICON_NORMAL := Color(0.88, 0.7, 0.12, 1)
const ICON_HOVER := Color(0.88, 0.44, 0.56, 1)
const ICON_PRESSED := Color(0.96, 0.9, 0.7, 1)


static func apply(button: Button) -> void:
	if button == null:
		return
	button.text = ""
	button.icon = ICON
	button.expand_icon = true
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = BUTTON_SIZE
	button.add_theme_color_override("icon_normal_color", ICON_NORMAL)
	button.add_theme_color_override("icon_hover_color", ICON_HOVER)
	button.add_theme_color_override("icon_pressed_color", ICON_PRESSED)
	button.add_theme_color_override("icon_disabled_color", Color(ICON_NORMAL, 0.35))
