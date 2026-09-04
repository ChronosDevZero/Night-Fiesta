extends Node

enum ServiceType {
	NONE,
	BACKGROUND_TASK,
	DATA,
}

enum BackgroundTaskState {
	RUNNING,
	SUCCEEDED,
	CANCELLED,
	FAILED,
}
