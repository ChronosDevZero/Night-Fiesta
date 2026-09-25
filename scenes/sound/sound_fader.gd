class_name SoundFader
extends RefCounted

func fade_in(
	duration: float,
	player: AudioStreamPlayer,
	final_db: float = 0. 
	) -> void:
	var tween = Tween.new()
	tween.tween_property(player, "volume_db", final_db, duration)
	await tween.finished

func fade_out(
	duration: float,
	player: AudioStreamPlayer,
	final_db: float = -40. 
	) -> void:
	var tween = Tween.new()
	tween.tween_property(player, "volume_db", final_db, duration)
	await tween.finished
