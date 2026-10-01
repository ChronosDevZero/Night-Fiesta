class_name MenuModeController
extends RefCounted
## Shared overlay mode for pause + title menus.
## [member Mode.CREDITS] is title-only — pause never enters it.


enum Mode {
	MAIN,
	CONFIRM,
	SETTINGS,
	CREDITS,
}

var mode: int = Mode.MAIN


func is_main() -> bool:
	return mode == Mode.MAIN


func is_confirm() -> bool:
	return mode == Mode.CONFIRM


func is_settings() -> bool:
	return mode == Mode.SETTINGS


func is_credits() -> bool:
	return mode == Mode.CREDITS


func set_main() -> void:
	mode = Mode.MAIN


func set_confirm() -> void:
	mode = Mode.CONFIRM


func set_settings() -> void:
	mode = Mode.SETTINGS


func set_credits() -> void:
	mode = Mode.CREDITS


func reset() -> void:
	mode = Mode.MAIN
