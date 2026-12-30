class_name SaveCoordinator
extends RefCounted
## Cancelable background save. Pack on main via [DataService]; write on a worker.
## Not a ServicesManager service — Orchestrator (or similar) owns an instance.
##
## New [method request_save] cancels any in-flight write, then after that task
## settles starts a fresh pack+write so two workers never share the temp path.


signal became_idle(play_sfx: bool)
## Fired on every [method request_save] (including re-issues) so UI can restart feedback.
signal save_started

var _data: DataService
var _bg: BackgroundTaskService
var _task: BackgroundTask
var _token: CancellationToken
var _busy: bool = false
var _want_save: bool = false
## True if any request in this write cycle asked for the save SFX.
var _play_sfx_on_idle: bool = false


func _init(
	p_data: DataService = null,
	p_bg: BackgroundTaskService = null,
) -> void:
	_data = p_data
	_bg = p_bg
	if _data == null:
		_data = ServicesManager.get_service(Enums.ServiceType.DATA) as DataService
	if _bg == null:
		_bg = (
			ServicesManager.get_service(Enums.ServiceType.BACKGROUND_TASK)
			as BackgroundTaskService
		)
	if _data == null:
		push_error("SaveCoordinator: DataService missing")
	if _bg == null:
		push_error("SaveCoordinator: BackgroundTaskService missing")


func is_busy() -> bool:
	return _busy


## Snapshot owners on the calling thread, then write on a BackgroundTask.
## If a write is already running, cancel it and re-issue after it settles.
## [param play_sfx] — settings / explicit UI saves only; auto (scene/choice) stay quiet.
func request_save(play_sfx: bool = false) -> void:
	if _data == null or _bg == null:
		push_error("SaveCoordinator.request_save: services missing")
		return
	if play_sfx:
		_play_sfx_on_idle = true
	save_started.emit()
	_want_save = true
	if _busy:
		if _token != null:
			_token.cancel()
		return
	_start_write()


## Wait until no save is running (and no pending re-issue). Pass the live [SceneTree].
func await_idle(tree: SceneTree) -> void:
	if tree == null:
		push_error("SaveCoordinator.await_idle: tree is null")
		return
	while _busy or _want_save:
		await tree.process_frame


func _start_write() -> void:
	_want_save = false
	_busy = true
	var envelope: Dictionary = _data.build_save_envelope()
	_token = CancellationToken.new()
	var token: CancellationToken = _token
	# BackgroundTask calls work(token). Capture the envelope in a lambda — bind would
	# put Dictionary first and the token would land in that slot (typed call fails).
	var work := func(worker_token: CancellationToken) -> void:
		_data.write_save_envelope(envelope, worker_token)
	_task = _bg.create_void_task(work, token)
	var settled: Callable = _on_task_settled.bind(_task)
	_task.task_finished.connect(func(_result: Variant) -> void: settled.call(), CONNECT_ONE_SHOT)
	_task.task_cancelled.connect(func() -> void: settled.call(), CONNECT_ONE_SHOT)
	_task.task_failed.connect(func() -> void: settled.call(), CONNECT_ONE_SHOT)


func _on_task_settled(task: BackgroundTask) -> void:
	if task != _task:
		return
	_task = null
	_token = null
	if _want_save:
		_start_write()
		return
	_busy = false
	var play_sfx: bool = _play_sfx_on_idle
	_play_sfx_on_idle = false
	became_idle.emit(play_sfx)
