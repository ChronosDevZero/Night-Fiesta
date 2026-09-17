extends RefCounted
class_name SceneNode

var scene_id: Enums.SceneId
var instruction_path: String
var next: SceneNode


func _init(
	p_scene_id: Enums.SceneId,
	p_instruction_path: String,
	p_next: SceneNode = null,
) -> void:
	scene_id = p_scene_id
	instruction_path = p_instruction_path
	next = p_next
