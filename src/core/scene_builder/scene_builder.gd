extends RefCounted
class_name SceneBuilder

var _catalogue: SceneBuildingItemsCatalogue
var _pending_tasks: int = 0
var _running: bool = false
var _tasks: Array[BackgroundTask] = []
var _play_token: CancellationToken
## Linked from director play_token. Reused on normal advance; reminted with play token.
var build_token: CancellationToken


func bind_play_token(play_token: CancellationToken) -> void:
	if play_token == null:
		push_error("SceneBuilder.bind_play_token: play_token is null")
		return
	_play_token = play_token
	build_token = CancellationToken.create_linked(_play_token)
	_pending_tasks = 0
	_running = false
	_tasks.clear()


func wipe_catalogue() -> void:
	_catalogue = null
	_pending_tasks = 0
	_running = false
	_tasks.clear()


func build(scene_id: Enums.SceneId) -> SceneBuildingItemsCatalogue:
	if _running:
		push_error("SceneBuilder: build already running")
		return _catalogue
	if build_token == null:
		push_error("SceneBuilder.build: build_token is null (bind_play_token first)")
		return _catalogue
	var plan: Dictionary = SceneConstructionPlan.plan_for(scene_id)
	var load_plan: Dictionary = {}
	if _catalogue == null:
		_catalogue = SceneBuildingItemsCatalogue.new()
		_seed_from_plan(_catalogue, plan)
		load_plan = plan
	else:
		load_plan = _reconcile_catalogue(plan)
	_running = true
	_pending_tasks = 0
	_tasks.clear()
	_start_type_jobs(load_plan)
	if _pending_tasks == 0:
		_running = false
	return _catalogue


func _seed_from_plan(catalogue: SceneBuildingItemsCatalogue, plan: Dictionary) -> void:
	for key: Variant in plan:
		var instructions: Array = plan[key] as Array
		for item: Variant in instructions:
			var row: SceneResourceItem = item as SceneResourceItem
			if row == null:
				continue
			var building_item := SceneBuildingItem.new(row.file_name, row.file_type)
			_bucket(catalogue, row.file_type)[row.file_name] = building_item


func _reconcile_catalogue(plan: Dictionary) -> Dictionary:
	var wanted: Dictionary = _wanted_names_by_type(plan)
	_drop_catalogue_not_in(wanted)
	var load_plan: Dictionary = {}
	for key: Variant in plan:
		var asset_type: Enums.AssetType = key as Enums.AssetType
		var instructions: Array = plan[key] as Array
		var to_load: Array[SceneResourceItem] = []
		for item: Variant in instructions:
			var row: SceneResourceItem = item as SceneResourceItem
			if row == null:
				continue
			var bucket: Dictionary = _bucket(_catalogue, row.file_type)
			if bucket.has(row.file_name):
				var existing: SceneBuildingItem = bucket[row.file_name] as SceneBuildingItem
				if existing.loaded and existing.resource != null:
					continue
				to_load.append(row)
				continue
			bucket[row.file_name] = SceneBuildingItem.new(row.file_name, row.file_type)
			to_load.append(row)
		if not to_load.is_empty():
			load_plan[asset_type] = to_load
	return load_plan


func _wanted_names_by_type(plan: Dictionary) -> Dictionary:
	var wanted: Dictionary = {}
	for key: Variant in plan:
		var asset_type: Enums.AssetType = key as Enums.AssetType
		var names: Dictionary[StringName, bool] = {}
		var instructions: Array = plan[key] as Array
		for item: Variant in instructions:
			var row: SceneResourceItem = item as SceneResourceItem
			if row == null:
				continue
			names[row.file_name] = true
		wanted[asset_type] = names
	return wanted


func _drop_catalogue_not_in(wanted: Dictionary) -> void:
	var types: Array[Enums.AssetType] = [
		Enums.AssetType.BACKGROUND,
		Enums.AssetType.ACTOR_SPRITE,
		Enums.AssetType.BGM,
		Enums.AssetType.SFX,
		Enums.AssetType.DIALOGUE,
		Enums.AssetType.PACKED_SCENE,
		Enums.AssetType.VOICE,
	]
	for asset_type: Enums.AssetType in types:
		var bucket: Dictionary = _bucket(_catalogue, asset_type)
		var keep_names: Dictionary = {}
		if wanted.has(asset_type):
			keep_names = wanted[asset_type] as Dictionary
		var drop_names: Array[StringName] = []
		for file_name: StringName in bucket.keys():
			if not keep_names.has(file_name):
				drop_names.append(file_name)
		for file_name: StringName in drop_names:
			bucket.erase(file_name)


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
	# BackgroundTask calls work(token); capture instructions in a lambda (bind would
	# put Array first and break when the worker passes only the token).
	var work := func(token: CancellationToken) -> bool:
		return _load_type(instructions, token)
	var task: BackgroundTask = service.create_task(work, build_token)
	_tasks.append(task)
	var on_done := func(_payload: Variant = null) -> void:
		_finish_type_task(task)
	task.task_finished.connect(on_done, CONNECT_ONE_SHOT)
	task.task_failed.connect(on_done, CONNECT_ONE_SHOT)
	task.task_cancelled.connect(on_done, CONNECT_ONE_SHOT)


func _load_type(instructions: Array, token: CancellationToken) -> bool:
	for item: Variant in instructions:
		if token != null and token.is_cancellation_requested():
			return true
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
	if build_token != null and build_token.is_cancellation_requested():
		return
	if _catalogue == null:
		return
	var bucket: Dictionary = _bucket(_catalogue, file_type)
	if not bucket.has(file_name):
		return
	var building_item: SceneBuildingItem = bucket[file_name]
	building_item.resource = loaded_resource
	building_item.loaded = loaded_resource != null


func _finish_type_task(task: BackgroundTask) -> void:
	_tasks.erase(task)
	# Hazard #6: late finish from a cancelled build must not touch current bookkeeping.
	if task.get_token() != build_token:
		return
	_pending_tasks -= 1
	if _pending_tasks > 0:
		return
	_running = false
