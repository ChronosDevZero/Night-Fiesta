extends RefCounted
class_name SceneNodeTreeBuilder

const _INSTRUCTIONS_DIR: String = "res://assets/scene_instructions/"
const _INTRO: String = _INSTRUCTIONS_DIR + "intro.txt"
const _PEPPER_INTAKE: String = _INSTRUCTIONS_DIR + "pepper_intake.txt"
const _PEPPER_MEDIUM: String = _INSTRUCTIONS_DIR + "pepper_medium.txt"
const _PEPPER_CONCLUDE: String = _INSTRUCTIONS_DIR + "pepper_conclude.txt"
const _MICHAEL_INTAKE: String = _INSTRUCTIONS_DIR + "michael_intake.txt"
const _MICHAEL_MEDIUM: String = _INSTRUCTIONS_DIR + "michael_medium.txt"
const _MICHAEL_CONCLUDE: String = _INSTRUCTIONS_DIR + "michael_conclude.txt"
const _MARY_INTAKE: String = _INSTRUCTIONS_DIR + "mary_intake.txt"
const _MARY_MEDIUM: String = _INSTRUCTIONS_DIR + "mary_medium.txt"
const _MARY_CONCLUDE: String = _INSTRUCTIONS_DIR + "mary_conclude.txt"
const _CONSTANCE_INTAKE: String = _INSTRUCTIONS_DIR + "constance_intake.txt"
const _CONSTANCE_MEDIUM: String = _INSTRUCTIONS_DIR + "constance_medium.txt"
const _CONSTANCE_CONCLUDE: String = _INSTRUCTIONS_DIR + "constance_conclude.txt"
const _RANDY_INTAKE: String = _INSTRUCTIONS_DIR + "randy_intake.txt"
const _RANDY_MEDIUM: String = _INSTRUCTIONS_DIR + "randy_medium.txt"
const _RANDY_CONCLUDE: String = _INSTRUCTIONS_DIR + "randy_conclude.txt"


static func build_scene_nodes() -> SceneNodeTree:
	var next_node: SceneNode = null
	var beats: Array[Dictionary] = _night_beats()
	for i in range(beats.size() - 1, -1, -1):
		var beat: Dictionary = beats[i]
		next_node = SceneNode.new(
			beat["id"] as Enums.SceneId,
			beat["path"] as String,
			next_node,
		)
	return SceneNodeTree.new(next_node)


static func build_debug_scene_nodes() -> DebugSceneNodeTree:
	var next_node: DebugSceneNode = null
	var beats: Array[Dictionary] = _night_beats()
	for i in range(beats.size() - 1, -1, -1):
		var beat: Dictionary = beats[i]
		next_node = DebugSceneNode.new(
			beat["id"] as Enums.SceneId,
			beat["path"] as String,
			next_node,
		)
	_wire_debug_prev(next_node)
	return DebugSceneNodeTree.new(next_node)


static func _wire_debug_prev(first: DebugSceneNode) -> void:
	var previous: DebugSceneNode = null
	var current: DebugSceneNode = first
	while current != null:
		current.prev = previous
		previous = current
		current = current.next as DebugSceneNode


static func _night_beats() -> Array[Dictionary]:
	return [
		{"id": Enums.SceneId.INTRO, "path": _INTRO},
		{"id": Enums.SceneId.PEPPER_INTAKE, "path": _PEPPER_INTAKE},
		{"id": Enums.SceneId.PEPPER_MEDIUM, "path": _PEPPER_MEDIUM},
		{"id": Enums.SceneId.PEPPER_CONCLUDE, "path": _PEPPER_CONCLUDE},
		{"id": Enums.SceneId.MICHAEL_INTAKE, "path": _MICHAEL_INTAKE},
		{"id": Enums.SceneId.MICHAEL_MEDIUM, "path": _MICHAEL_MEDIUM},
		{"id": Enums.SceneId.MICHAEL_CONCLUDE, "path": _MICHAEL_CONCLUDE},
		{"id": Enums.SceneId.MARY_INTAKE, "path": _MARY_INTAKE},
		{"id": Enums.SceneId.MARY_MEDIUM, "path": _MARY_MEDIUM},
		{"id": Enums.SceneId.MARY_CONCLUDE, "path": _MARY_CONCLUDE},
		{"id": Enums.SceneId.CONSTANCE_INTAKE, "path": _CONSTANCE_INTAKE},
		{"id": Enums.SceneId.CONSTANCE_MEDIUM, "path": _CONSTANCE_MEDIUM},
		{"id": Enums.SceneId.CONSTANCE_CONCLUDE, "path": _CONSTANCE_CONCLUDE},
		{"id": Enums.SceneId.RANDY_INTAKE, "path": _RANDY_INTAKE},
		{"id": Enums.SceneId.RANDY_MEDIUM, "path": _RANDY_MEDIUM},
		{"id": Enums.SceneId.RANDY_CONCLUDE, "path": _RANDY_CONCLUDE},
	]
