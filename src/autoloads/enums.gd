extends Node

enum ServiceType {
	NONE,
	BACKGROUND_TASK,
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
