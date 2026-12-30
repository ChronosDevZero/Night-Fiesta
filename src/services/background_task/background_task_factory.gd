class_name BackgroundTaskFactory
extends RefCounted


func create(token: CancellationToken = null, on_error: Callable = Callable()) -> BackgroundTask:
	return BackgroundTask.new(token, on_error, true)


func create_void(token: CancellationToken = null) -> BackgroundTask:
	return BackgroundTask.new(token, Callable(), false)
