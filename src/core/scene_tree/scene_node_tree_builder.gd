extends RefCounted
class_name SceneNodeTreeBuilder

const _INSTRUCTIONS_DIR: String = "res://assets/scene_instructions/"
const _MAIN_MENU: String = _INSTRUCTIONS_DIR + "main_menu/main_menu.txt"
const _INTRO: String = _INSTRUCTIONS_DIR + "intro/intro.txt"
const _INTRO_LINE: String = _INSTRUCTIONS_DIR + "intro/intro_line.txt"
const _PEPPER_INTAKE: String = _INSTRUCTIONS_DIR + "characters/pepper_intake.txt"
const _PEPPER_MEDIUM: String = _INSTRUCTIONS_DIR + "characters/pepper_medium.txt"
const _PEPPER_CONCLUDE: String = _INSTRUCTIONS_DIR + "characters/pepper_conclude.txt"
const _MICHAEL_INTAKE: String = _INSTRUCTIONS_DIR + "characters/michael_intake.txt"
const _MICHAEL_MEDIUM: String = _INSTRUCTIONS_DIR + "characters/michael_medium.txt"
const _MICHAEL_CONCLUDE: String = _INSTRUCTIONS_DIR + "characters/michael_conclude.txt"
const _MARY_INTAKE: String = _INSTRUCTIONS_DIR + "characters/mary_intake.txt"
const _MARY_MEDIUM: String = _INSTRUCTIONS_DIR + "characters/mary_medium.txt"
const _MARY_CONCLUDE: String = _INSTRUCTIONS_DIR + "characters/mary_conclude.txt"
const _CONSTANCE_INTAKE: String = _INSTRUCTIONS_DIR + "characters/constance_intake.txt"
const _CONSTANCE_MEDIUM: String = _INSTRUCTIONS_DIR + "characters/constance_medium.txt"
const _CONSTANCE_CONCLUDE: String = _INSTRUCTIONS_DIR + "characters/constance_conclude.txt"
const _RANDY_INTAKE: String = _INSTRUCTIONS_DIR + "characters/randy_intake.txt"
const _RANDY_MEDIUM: String = _INSTRUCTIONS_DIR + "characters/randy_medium.txt"
const _RANDY_CONCLUDE: String = _INSTRUCTIONS_DIR + "characters/randy_conclude.txt"
const _ENDING_SACRIFICE: String = _INSTRUCTIONS_DIR + "endings/sacrifice_ending.txt"
const _ENDING_SINNER: String = _INSTRUCTIONS_DIR + "endings/sinner_ending.txt"
const _ENDING_ESCAPE: String = _INSTRUCTIONS_DIR + "endings/escape_ending.txt"
const _ENDING_APOCALYPSE: String = _INSTRUCTIONS_DIR + "endings/apocalypse_ending.txt"


static func build_scene_nodes(game_state: GameState) -> SceneNodeTree:
	var menu: SceneNode = SceneNode.new(Enums.SceneId.MAIN_MENU, _MAIN_MENU, null)
	var endings: Dictionary = _build_ending_nodes(false, menu)
	var randy_conclude: SceneNode = null
	var next_node: SceneNode = null
	var beats: Array[Dictionary] = _night_beats()
	for i in range(beats.size() - 1, -1, -1):
		var beat: Dictionary = beats[i]
		next_node = SceneNode.new(
			beat["id"] as Enums.SceneId,
			beat["path"] as String,
			next_node,
		)
		if beat["id"] == Enums.SceneId.RANDY_CONCLUDE:
			randy_conclude = next_node
	_wire_ending_resolver(randy_conclude, endings, game_state)
	menu.next = next_node
	var tree := SceneNodeTree.new(menu)
	_index_chain(tree, menu)
	for key: Variant in endings:
		tree.index_node(endings[key] as SceneNode)
	return tree


static func build_debug_scene_nodes(game_state: GameState) -> DebugSceneNodeTree:
	var menu: DebugSceneNode = DebugSceneNode.new(
		Enums.SceneId.MAIN_MENU,
		_MAIN_MENU,
		null,
	)
	var endings: Dictionary = _build_ending_nodes(true, menu)
	var randy_conclude: SceneNode = null
	var next_node: DebugSceneNode = endings[Enums.EndingId.SACRIFICE] as DebugSceneNode
	var beats: Array[Dictionary] = _night_beats()
	for i in range(beats.size() - 1, -1, -1):
		var beat: Dictionary = beats[i]
		next_node = DebugSceneNode.new(
			beat["id"] as Enums.SceneId,
			beat["path"] as String,
			next_node,
		)
		if beat["id"] == Enums.SceneId.RANDY_CONCLUDE:
			randy_conclude = next_node
	menu.next = next_node
	_wire_debug_prev(menu)
	_wire_ending_resolver(randy_conclude, endings, game_state)
	var tree := DebugSceneNodeTree.new(menu)
	_index_chain(tree, menu)
	for key: Variant in endings:
		tree.index_node(endings[key] as SceneNode)
	return tree


static func _build_ending_nodes(debug: bool, menu: SceneNode) -> Dictionary:
	var apocalypse: SceneNode
	var escape: SceneNode
	var sinner: SceneNode
	var sacrifice: SceneNode
	if debug:
		# God hop: … → Apocalypse → MainMenu → Intro → …
		apocalypse = DebugSceneNode.new(
			Enums.SceneId.ENDING_APOCALYPSE,
			_ENDING_APOCALYPSE,
			menu,
		)
		escape = DebugSceneNode.new(
			Enums.SceneId.ENDING_ESCAPE,
			_ENDING_ESCAPE,
			apocalypse,
		)
		sinner = DebugSceneNode.new(
			Enums.SceneId.ENDING_SINNER,
			_ENDING_SINNER,
			escape,
		)
		sacrifice = DebugSceneNode.new(
			Enums.SceneId.ENDING_SACRIFICE,
			_ENDING_SACRIFICE,
			sinner,
		)
	else:
		# Release: every ending follows to menu (no A→B→C hop).
		apocalypse = SceneNode.new(Enums.SceneId.ENDING_APOCALYPSE, _ENDING_APOCALYPSE, menu)
		escape = SceneNode.new(Enums.SceneId.ENDING_ESCAPE, _ENDING_ESCAPE, menu)
		sinner = SceneNode.new(Enums.SceneId.ENDING_SINNER, _ENDING_SINNER, menu)
		sacrifice = SceneNode.new(Enums.SceneId.ENDING_SACRIFICE, _ENDING_SACRIFICE, menu)
	var by_ending: Dictionary = {
		Enums.EndingId.SACRIFICE: sacrifice,
		Enums.EndingId.SINNER: sinner,
		Enums.EndingId.ESCAPE: escape,
		Enums.EndingId.APOCALYPSE: apocalypse,
	}
	for key: Variant in by_ending:
		var ending_node: SceneNode = by_ending[key] as SceneNode
		ending_node.resolve_next = func() -> SceneNode:
			return menu
	return by_ending


static func _wire_ending_resolver(
	randy_conclude: SceneNode,
	endings: Dictionary,
	game_state: GameState,
) -> void:
	if randy_conclude == null:
		push_error("SceneNodeTreeBuilder: RANDY_CONCLUDE node missing")
		return
	if game_state == null:
		push_error("SceneNodeTreeBuilder: game_state is null")
		return
	randy_conclude.resolve_next = func() -> SceneNode:
		var ending_id: Enums.EndingId = game_state.resolve_ending()
		if not endings.has(ending_id):
			push_error("SceneNodeTreeBuilder: no node for ending %s" % ending_id)
			return endings.get(Enums.EndingId.SACRIFICE) as SceneNode
		return endings[ending_id] as SceneNode


static func _wire_debug_prev(first: DebugSceneNode) -> void:
	var previous: DebugSceneNode = null
	var current: DebugSceneNode = first
	var seen: Dictionary = {}
	while current != null:
		var id: int = int(current.scene_id)
		if seen.has(id):
			break
		seen[id] = true
		current.prev = previous
		previous = current
		current = current.next as DebugSceneNode


static func _index_chain(tree: SceneNodeTree, first: SceneNode) -> void:
	var node: SceneNode = first
	var seen: Dictionary = {}
	while node != null:
		var id: int = int(node.scene_id)
		if seen.has(id):
			break
		seen[id] = true
		tree.index_node(node)
		node = node.next


static func _night_beats() -> Array[Dictionary]:
	return [
		{"id": Enums.SceneId.INTRO, "path": _INTRO},
		{"id": Enums.SceneId.INTRO_LINE, "path": _INTRO_LINE},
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
