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
