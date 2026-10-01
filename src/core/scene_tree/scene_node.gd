extends RefCounted
class_name SceneNode

var scene_id: Enums.SceneId
var instruction_path: String
var next: SceneNode
## Optional. When valid, used instead of [member next] after scene_finished.
var resolve_next: Callable = Callable()


func _init(
	p_scene_id: Enums.SceneId,
	p_instruction_path: String,
	p_next: SceneNode = null,
) -> void:
	scene_id = p_scene_id
	instruction_path = p_instruction_path
	next = p_next


func get_following() -> SceneNode:
	if resolve_next.is_valid():
		return resolve_next.call() as SceneNode
	return next
