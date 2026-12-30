class_name DirectorPresentationBridge
extends RefCounted
## ObjectCollection waiters for Novel presentation refs.
## Holds live handlers; SceneDirector remains the public façade.


var transition_handler: TransitionHandler
var dialogue_runner: DialogueRunner
var background_stage: BackgroundStage
var actor_handler: ActorHandler
var log_handler: LogHandler
var overlay_stage: OverlayStage
var screen_text_stage: ScreenTextStage

var _ref_request: RefRequestRegistration
var _bookmark: DialogueBookmark
var _log_history: LogHistory


func request(host: Node) -> void:
	var service: IObjectCollectionService = ServicesManager.get_service(
		Enums.ServiceType.OBJECT_COLLECTION
	) as IObjectCollectionService
	if service == null:
		push_error("DirectorPresentationBridge: ObjectCollectionService missing")
		return
	var needs: Dictionary = {
		Enums.RefObjectName.BACKGROUND_STAGE: _on_ref_background_stage,
		Enums.RefObjectName.ACTOR_HANDLER: _on_ref_actor_handler,
		Enums.RefObjectName.TRANSITION_HANDLER: _on_ref_transition_handler,
		Enums.RefObjectName.DIALOGUE_RUNNER: _on_ref_dialogue_runner,
		Enums.RefObjectName.LOG_HANDLER: _on_ref_log_handler,
		Enums.RefObjectName.OVERLAY_STAGE: _on_ref_overlay_stage,
		Enums.RefObjectName.SCREEN_TEXT_STAGE: _on_ref_screen_text_stage,
	}
	_ref_request = service.request(needs, host)


func dispose() -> void:
	if _ref_request != null:
		_ref_request = _ref_request.dispose()


func set_bookmark(bookmark: DialogueBookmark) -> void:
	_bookmark = bookmark
	if dialogue_runner != null:
		dialogue_runner.set_dialogue_bookmark(bookmark)


func set_log_history(history: LogHistory) -> void:
	_log_history = history
	if log_handler != null:
		log_handler.set_log_history(history)


func _on_ref_background_stage(obj: Object) -> void:
	background_stage = obj as BackgroundStage


func _on_ref_actor_handler(obj: Object) -> void:
	actor_handler = obj as ActorHandler


func _on_ref_transition_handler(obj: Object) -> void:
	transition_handler = obj as TransitionHandler


func _on_ref_dialogue_runner(obj: Object) -> void:
	dialogue_runner = obj as DialogueRunner
	if dialogue_runner != null and _bookmark != null:
		dialogue_runner.set_dialogue_bookmark(_bookmark)


func _on_ref_log_handler(obj: Object) -> void:
	log_handler = obj as LogHandler
	if log_handler != null and _log_history != null:
		log_handler.set_log_history(_log_history)


func _on_ref_overlay_stage(obj: Object) -> void:
	overlay_stage = obj as OverlayStage


func _on_ref_screen_text_stage(obj: Object) -> void:
	screen_text_stage = obj as ScreenTextStage
