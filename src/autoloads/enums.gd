extends Node

enum ServiceType {
	NONE,
	BACKGROUND_TASK,
	DATA,
	INPUT,
	SOUND,
	OBJECT_COLLECTION,
	SETTINGS,
}

enum SettingsSection {
	NONE,
	INPUT,
	SOUND,
	UI,
	TEXT,
}

## Player-facing text speed. Instant → DialogueLabel.seconds_per_step = 0.
enum TextSpeed {
	SLOW,
	NORMAL,
	FAST,
	INSTANT,
}

enum RefObjectName {
	NONE,
	DIRECTOR,
	BACKGROUND_STAGE,
	ACTOR_HANDLER,
	TRANSITION_HANDLER,
	DIALOGUE_RUNNER,
	LOG_HANDLER,
	OVERLAY_STAGE,
	SCREEN_TEXT_STAGE,
}

enum DataType {
	NONE,
	GAME_STATE,
	META,
	BOOKMARK,
	LOG,
	SETTINGS,
}

enum BackgroundTaskState {
	RUNNING,
	SUCCEEDED,
	CANCELLED,
	FAILED,
}

enum TransitionId {
	NONE,
	FADE_TO_BLACK,
	FADE_FROM_BLACK,
}

enum ActorTransitionId {
	NONE,
	FADE_IN,
	FADE_OUT,
	EXPRESSION,
}

enum ActorSlot {
	NONE,
	LEFT,
	RIGHT,
	CENTER,
}

enum InputKind {
	MOUSE_POSITION,
	MOUSE_LEFT_JUST_PRESSED,
	MIDDLE_MOUSE_BUTTON,
	MOUSE_WHEEL_SCROLL,
	ENTER,
	TOGGLE_LOG,
	ESCAPE,
	UI_UP,
	UI_DOWN,
	UI_LEFT,
	UI_RIGHT,
	GOD_MODE_PREV,
	GOD_MODE_NEXT,
	GOD_MODE_REPLAY,
	## True this tick if mouse position changed since the previous tick.
	MOUSE_MOVED,
	TOGGLE_SETTINGS,
}

enum SceneId {
	NONE,
	INTRO,
	PEPPER_INTAKE,
	PEPPER_MEDIUM,
	PEPPER_CONCLUDE,
	MICHAEL_INTAKE,
	MICHAEL_MEDIUM,
	MICHAEL_CONCLUDE,
	MARY_INTAKE,
	MARY_MEDIUM,
	MARY_CONCLUDE,
	CONSTANCE_INTAKE,
	CONSTANCE_MEDIUM,
	CONSTANCE_CONCLUDE,
	RANDY_INTAKE,
	RANDY_MEDIUM,
	RANDY_CONCLUDE,
	ENDING_SACRIFICE,
	ENDING_SINNER,
	ENDING_ESCAPE,
	ENDING_APOCALYPSE,
	## Title hub — enum value at end so persisted night scene_ids stay stable.
	MAIN_MENU,
	## Intro beat 2 (line / renegotiate). Appended after MAIN_MENU for save stability.
	INTRO_LINE,
}

enum EndingId {
	NONE,
	SACRIFICE,
	SINNER,
	ESCAPE,
	APOCALYPSE,
}

enum AssetType {
	NONE,
	BACKGROUND,
	ACTOR_SPRITE,
	BGM,
	SFX,
	DIALOGUE,
	PACKED_SCENE,
	VOICE,
}

enum SoundKind {
	NONE,
	OST,
	SFX,
	VO,
}
