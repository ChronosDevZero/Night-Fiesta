class_name SceneSpawner
extends RefCounted
## Director-owned. Instantiates / despawns plan packed scenes under shell StageSlot.
## No owner token — roots link from Director scene_token.


var _slot: Node
## file_name (with extension) → live instance
var _instances: Dictionary[StringName, Node] = {}


func _init(stage_slot: Node) -> void:
	if stage_slot == null:
		push_error("SceneSpawner: stage_slot is null")
	_slot = stage_slot


func ensure_spawned(
	file_name: StringName,
	packed: PackedScene,
	parent_token: CancellationToken,
) -> Node:
	if file_name == &"":
		push_error("SceneSpawner.ensure_spawned: file_name is empty")
		return null
	if _slot == null:
		push_error("SceneSpawner.ensure_spawned: stage_slot is null")
		return null
	if _instances.has(file_name):
		var existing: Node = _instances[file_name]
		if is_instance_valid(existing) and existing.is_inside_tree():
			return existing
		_instances.erase(file_name)
	if packed == null:
		push_error("SceneSpawner.ensure_spawned: packed is null for %s" % file_name)
		return null
	var instance: Node = packed.instantiate()
	if instance == null:
		push_error("SceneSpawner.ensure_spawned: instantiate failed for %s" % file_name)
		return null
	instance.name = String(file_name).get_basename()
	_bind_new_instance_token(instance, parent_token)
	_slot.add_child(instance)
	_instances[file_name] = instance
	if not instance.tree_exiting.is_connected(_on_instance_tree_exiting.bind(file_name)):
		instance.tree_exiting.connect(_on_instance_tree_exiting.bind(file_name))
	return instance


func despawn_packed_not_in(plan: Dictionary) -> void:
	var keep: Dictionary[StringName, bool] = {}
	if plan.has(Enums.AssetType.PACKED_SCENE):
		var rows: Array = plan[Enums.AssetType.PACKED_SCENE] as Array
		for item: Variant in rows:
			var row: SceneResourceItem = item as SceneResourceItem
			if row == null:
				continue
			keep[row.file_name] = true
	var drop_names: Array[StringName] = []
	for file_name: StringName in _instances.keys():
		if not keep.has(file_name):
			drop_names.append(file_name)
	for file_name: StringName in drop_names:
		_cancel_and_drop(file_name)


func get_instance(file_name: StringName) -> Node:
	if not _instances.has(file_name):
		return null
	var instance: Node = _instances[file_name]
	if not is_instance_valid(instance):
		_instances.erase(file_name)
		return null
	return instance


func despawn_all() -> void:
	despawn_packed_not_in({})


func _bind_new_instance_token(instance: Node, parent_token: CancellationToken) -> void:
	if instance.has_method(&"bind_scene_token"):
		instance.call(&"bind_scene_token", parent_token)
		return
	if instance.has_method(&"bind_object_token"):
		instance.call(&"bind_object_token", parent_token)
		return
	push_error(
		"SceneSpawner: %s missing bind_scene_token / bind_object_token" % instance.name
	)


func _cancel_and_drop(file_name: StringName) -> void:
	if not _instances.has(file_name):
		return
	var instance: Node = _instances[file_name]
	_instances.erase(file_name)
	if not is_instance_valid(instance):
		return
	if instance.has_method(&"cancel_object_token"):
		instance.call(&"cancel_object_token")
		return
	push_error(
		"SceneSpawner: %s missing cancel_object_token (cannot drop)" % instance.name
	)


func _on_instance_tree_exiting(file_name: StringName) -> void:
	if _instances.has(file_name):
		_instances.erase(file_name)
