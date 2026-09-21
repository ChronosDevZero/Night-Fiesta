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
const _CONSTANCE_INTAKE: String = _INSTRUCTIONS_DIR + "constance_intake.txt"
const _CONSTANCE_MEDIUM: String = _INSTRUCTIONS_DIR + "constance_medium.txt"
const _CONSTANCE_CONCLUDE: String = _INSTRUCTIONS_DIR + "constance_conclude.txt"
const _RANDY_INTAKE: String = _INSTRUCTIONS_DIR + "randy_intake.txt"
const _RANDY_MEDIUM: String = _INSTRUCTIONS_DIR + "randy_medium.txt"
const _RANDY_CONCLUDE: String = _INSTRUCTIONS_DIR + "randy_conclude.txt"


static func build_scene_nodes() -> SceneNodeTree:
	var randy_conclude: SceneNode = SceneNode.new(
		Enums.SceneId.RANDY_CONCLUDE,
		_RANDY_CONCLUDE,
		null,
	)
	var randy_medium: SceneNode = SceneNode.new(
		Enums.SceneId.RANDY_MEDIUM,
		_RANDY_MEDIUM,
		randy_conclude,
	)
	var randy_intake: SceneNode = SceneNode.new(
		Enums.SceneId.RANDY_INTAKE,
		_RANDY_INTAKE,
		randy_medium,
	)
	var constance_conclude: SceneNode = SceneNode.new(
		Enums.SceneId.CONSTANCE_CONCLUDE,
		_CONSTANCE_CONCLUDE,
		randy_intake,
	)
	var constance_medium: SceneNode = SceneNode.new(
		Enums.SceneId.CONSTANCE_MEDIUM,
		_CONSTANCE_MEDIUM,
		constance_conclude,
	)
	var constance_intake: SceneNode = SceneNode.new(
		Enums.SceneId.CONSTANCE_INTAKE,
		_CONSTANCE_INTAKE,
		constance_medium,
	)
	var michael_conclude: SceneNode = SceneNode.new(
		Enums.SceneId.MICHAEL_CONCLUDE,
		_MICHAEL_CONCLUDE,
		constance_intake,
	)
	var michael_medium: SceneNode = SceneNode.new(
		Enums.SceneId.MICHAEL_MEDIUM,
		_MICHAEL_MEDIUM,
		michael_conclude,
	)
	var michael_intake: SceneNode = SceneNode.new(
		Enums.SceneId.MICHAEL_INTAKE,
		_MICHAEL_INTAKE,
		michael_medium,
	)
	var pepper_conclude: SceneNode = SceneNode.new(
		Enums.SceneId.PEPPER_CONCLUDE,
		_PEPPER_CONCLUDE,
		michael_intake,
	)
	var pepper_medium: SceneNode = SceneNode.new(
		Enums.SceneId.PEPPER_MEDIUM,
		_PEPPER_MEDIUM,
		pepper_conclude,
	)
	var pepper_intake: SceneNode = SceneNode.new(
		Enums.SceneId.PEPPER_INTAKE,
		_PEPPER_INTAKE,
		pepper_medium,
	)
	var intro: SceneNode = SceneNode.new(
		Enums.SceneId.INTRO,
		_INTRO,
		pepper_intake,
	)
	return SceneNodeTree.new(intro)
