class_name BackgroundTaskService
extends IBackgroundTaskService

var _factory := BackgroundTaskFactory.new()


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.BACKGROUND_TASK


func create_task(
	work: Callable,
	token: CancellationToken = null,
	on_error: Callable = Callable()
) -> BackgroundTask:
	var task := _factory.create(token, on_error)
	task.start(work)
	return task


func create_void_task(work: Callable, token: CancellationToken = null) -> BackgroundTask:
	var task := _factory.create_void(token)
	task.start(work)
	return task
