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

enum DataType {
	#these are exemple for test
	GAME_STATE,
	CLIENT,
}
