extends RefCounted
class_name SceneNodeTreeBuilder

const _INSTRUCTIONS_DIR: String = "res://assets/scene_instructions/"
const _LINE_INSTRUCTIONS: String = _INSTRUCTIONS_DIR + "line.txt"
const _TENT_INSTRUCTIONS: String = _INSTRUCTIONS_DIR + "tent.txt"


static func build_example() -> SceneNodeTree:
	var tent: SceneNode = SceneNode.new(
		Enums.SceneId.TENT,
		_TENT_INSTRUCTIONS,
		null,
	)
	var line: SceneNode = SceneNode.new(
		Enums.SceneId.LINE,
		_LINE_INSTRUCTIONS,
		tent,
	)
	return SceneNodeTree.new(line)
