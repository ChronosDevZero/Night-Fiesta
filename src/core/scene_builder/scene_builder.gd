extends RefCounted
class_name SceneBuilder

var _catalogue: SceneBuildingItemsCatalogue
var _pending_tasks: int = 0
var _running: bool = false
var _tasks: Array[BackgroundTask] = []


func build(scene_id: Enums.SceneId) -> SceneBuildingItemsCatalogue:
	if _running:
		push_error("SceneBuilder: build already running")
		return _catalogue
	var plan: Dictionary = SceneConstructionPlan.plan_for(scene_id)
	var catalogue := SceneBuildingItemsCatalogue.new()
	_seed_from_plan(catalogue, plan)
	_catalogue = catalogue
	_running = true
	_pending_tasks = 0
	_tasks.clear()
	_start_type_jobs(plan)
	if _pending_tasks == 0:
		_running = false
	return catalogue

func _seed_from_plan(catalogue: SceneBuildingItemsCatalogue, plan: Dictionary) -> void:
	for key: Variant in plan:
		var instructions: Array = plan[key] as Array
		for item: Variant in instructions:
			var row: SceneResourceItem = item as SceneResourceItem
			if row == null:
				continue
			var building_item := SceneBuildingItem.new(row.file_name, row.file_type)
			_bucket(catalogue, row.file_type)[row.file_name] = building_item

func _bucket(catalogue: SceneBuildingItemsCatalogue, file_type: Enums.AssetType) -> Dictionary:
	return catalogue.bucket_for(file_type)

func _start_type_jobs(plan: Dictionary) -> void:
	for key: Variant in plan:
		var asset_type: Enums.AssetType = key as Enums.AssetType
		if asset_type == Enums.AssetType.NONE:
			continue
		var instructions: Array = plan[key] as Array
		if instructions.is_empty():
			continue
		_start_type_task(instructions)

func _start_type_task(instructions: Array) -> void:
	var service: BackgroundTaskService = ServicesManager.get_service(
		Enums.ServiceType.BACKGROUND_TASK
	) as BackgroundTaskService
	if service == null:
		push_error("SceneBuilder: BackgroundTaskService missing")
		return
	_pending_tasks += 1
	var task: BackgroundTask = service.create_task(_load_type.bind(instructions))
	_tasks.append(task)
	var on_done := func(_payload: Variant = null) -> void:
		_finish_type_task(task)
	task.task_finished.connect(on_done, CONNECT_ONE_SHOT)
	task.task_failed.connect(on_done, CONNECT_ONE_SHOT)
	task.task_cancelled.connect(on_done, CONNECT_ONE_SHOT)

func _load_type(instructions: Array) -> bool:
	for item: Variant in instructions:
		var row: SceneResourceItem = item as SceneResourceItem
		if row == null:
			continue
		call_deferred(
			&"_apply_load",
			row.file_name,
			row.file_type,
			AssetLibrary.load_asset(row.file_name),
		)
	return true


func _apply_load(
	file_name: StringName,
	file_type: Enums.AssetType,
	loaded_resource: Resource,
) -> void:
	var bucket: Dictionary = _bucket(_catalogue, file_type)
	if not bucket.has(file_name):
		return
	var building_item: SceneBuildingItem = bucket[file_name]
	building_item.resource = loaded_resource
	building_item.loaded = loaded_resource != null

func _finish_type_task(task: BackgroundTask) -> void:
	_tasks.erase(task)
	_pending_tasks -= 1
	if _pending_tasks > 0:
		return
	_running = false
