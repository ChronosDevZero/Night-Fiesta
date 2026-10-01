class_name DirectorBalloonCommands
extends RefCounted
## Balloon hide/show gap — does not advance dialogue.


var _director: SceneDirector


func _init(p_director: SceneDirector) -> void:
	_director = p_director


func hide_box() -> void:
	var balloon: BalloonHandler = _get_balloon()
	if balloon == null:
		return
	await balloon.play_box_out()


func show_box() -> void:
	var balloon: BalloonHandler = _get_balloon()
	if balloon == null:
		return
	await balloon.play_box_in()


func _get_balloon() -> BalloonHandler:
	if _director._presentation.dialogue_runner == null:
		push_error("DirectorBalloonCommands: DialogueRunner missing")
		return null
	var balloon: BalloonHandler = _director._presentation.dialogue_runner.get_balloon()
	if balloon == null or not is_instance_valid(balloon):
		push_error("DirectorBalloonCommands: balloon missing")
		return null
	return balloon
