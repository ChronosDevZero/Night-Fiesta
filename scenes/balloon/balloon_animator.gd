class_name BalloonAnimator
extends RefCounted
## Forwards in/out plays to BalloonDialogueBox and BalloonChoices.


var _dialogue_box: BalloonDialogueBox
var _choices: BalloonChoices


func _init(dialogue_box: BalloonDialogueBox, choices: BalloonChoices) -> void:
	_dialogue_box = dialogue_box
	_choices = choices


func play_dialogue_box_in() -> void:
	await _dialogue_box.play_in()


func play_dialogue_box_out() -> void:
	await _dialogue_box.play_out()


func play_choices_in() -> void:
	await _choices.play_in()


func play_choices_out() -> void:
	await _choices.play_out()
