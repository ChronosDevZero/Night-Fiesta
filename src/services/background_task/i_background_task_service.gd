class_name IBackgroundTaskService
extends IService


func create_task(
	_work: Callable,
	_token: CancellationToken = null,
	_on_error: Callable = Callable()
) -> BackgroundTask:
	push_error("IBackgroundTaskService.create_task() must be overridden.")
	return null


func create_void_task(_work: Callable, _token: CancellationToken = null) -> BackgroundTask:
	push_error("IBackgroundTaskService.create_void_task() must be overridden.")
	return null
