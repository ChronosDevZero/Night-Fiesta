extends Node

enum ServiceType {
	NONE,
	BACKGROUND_TASK,
	DATA,
	INPUT,
	SOUND,
}

enum DataType {
	NONE,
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

enum InputKind {
	MOUSE_POSITION,
	MOUSE_LEFT_JUST_PRESSED,
	MIDDLE_MOUSE_BUTTON,
	MOUSE_WHEEL_SCROLL,
	ENTER,
}

enum SceneId {
	NONE,
	LINE,
	TENT,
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
