extends SceneNode
class_name DebugSceneNode

## Doubly-linked scene node for god-mode nav (prev + inherited next).

var prev: DebugSceneNode



func _init(
	p_scene_id: Enums.SceneId,
	p_instruction_path: String,
	p_next: SceneNode = null,
	p_prev: DebugSceneNode = null,
) -> void:
	super(p_scene_id, p_instruction_path, p_next)
	prev = p_prev
