class_name SettingsDefaults
extends RefCounted
## Constants + default keybinds for [SettingsValues] snapshots.


const ACTION_ENTER: StringName = &"enter"
const ACTION_TOGGLE_LOG: StringName = &"toggle_log"
const ACTION_TOGGLE_SETTINGS: StringName = &"toggle_settings"
const ACTION_TOGGLE_PAUSE: StringName = &"toggle_pause"
const ACTION_MENU_UP: StringName = &"menu_up"
const ACTION_MENU_DOWN: StringName = &"menu_down"
const ACTION_MENU_LEFT: StringName = &"menu_left"
const ACTION_MENU_RIGHT: StringName = &"menu_right"

const UI_SCALE_MIN: float = 0.85
const UI_SCALE_MAX: float = 1.25
const VOLUME_PERCENT_MIN: int = 0
const VOLUME_PERCENT_MAX: int = 100
const FONT_DIALOGUE_MIN: int = 16
const FONT_DIALOGUE_MAX: int = 36
const FONT_LOG_MIN: int = 12
const FONT_LOG_MAX: int = 24
const FONT_CHOICES_MIN: int = 14
const FONT_CHOICES_MAX: int = 28

const DEFAULT_DIALOGUE_FONT: int = 24
const DEFAULT_LOG_FONT: int = 16
const DEFAULT_CHOICES_FONT: int = 20
const DEFAULT_UI_SCALE: float = 1.0
const DEFAULT_VOLUME_PERCENT: int = 100

## Remappable InputMap action names (keyboard only).
static var REMAPPABLE_ACTIONS: Array[StringName] = [
	ACTION_ENTER,
	ACTION_TOGGLE_LOG,
	ACTION_TOGGLE_SETTINGS,
	ACTION_TOGGLE_PAUSE,
	ACTION_MENU_UP,
	ACTION_MENU_DOWN,
	ACTION_MENU_LEFT,
	ACTION_MENU_RIGHT,
]


static func default_keybinds() -> Dictionary:
	return {
		ACTION_ENTER: KEY_ENTER,
		ACTION_TOGGLE_LOG: KEY_TAB,
		ACTION_TOGGLE_SETTINGS: KEY_S,
		ACTION_TOGGLE_PAUSE: KEY_ESCAPE,
		ACTION_MENU_UP: KEY_UP,
		ACTION_MENU_DOWN: KEY_DOWN,
		ACTION_MENU_LEFT: KEY_LEFT,
		ACTION_MENU_RIGHT: KEY_RIGHT,
	}
