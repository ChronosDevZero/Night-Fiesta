class_name SoundFader
extends RefCounted
## Tweens volume on a pool player owned by [SoundHandler].
## Fades use linear gain (not linear dB) so duration matches perceived loudness.


const SILENT_DB: float = -80.0
const _SILENT_LINEAR: float = 0.0001

## player.get_instance_id() → active Tween
var _active_tweens: Dictionary = {}


func fade_in(host: Node, player: Node, to_db: float, duration_sec: float) -> void:
	await fade_to(host, player, to_db, duration_sec, true)


func fade_out(host: Node, player: Node, duration_sec: float) -> void:
	await fade_to(host, player, SILENT_DB, duration_sec, false)
	_set_volume_db(player, SILENT_DB)


func fade_to(
	host: Node,
	player: Node,
	to_db: float,
	duration_sec: float,
	from_silent: bool = false,
) -> void:
	if host == null or player == null:
		return
	_kill_tween(player)
	if duration_sec <= 0.0:
		_set_volume_db(player, to_db)
		return
	var from_linear: float
	if from_silent:
		_set_volume_db(player, SILENT_DB)
		from_linear = _SILENT_LINEAR
	else:
		from_linear = maxf(db_to_linear(_get_volume_db(player)), _SILENT_LINEAR)
	var to_linear: float = maxf(db_to_linear(to_db), _SILENT_LINEAR)
	var tween: Tween = host.create_tween()
	_active_tweens[player.get_instance_id()] = tween
	tween.tween_method(
		func(linear: float) -> void: _set_volume_db(player, linear_to_db(linear)),
		from_linear,
		to_linear,
		duration_sec,
	)
	await tween.finished
	if _active_tweens.get(player.get_instance_id()) == tween:
		_active_tweens.erase(player.get_instance_id())


func _kill_tween(player: Node) -> void:
	if player == null:
		return
	var key: int = player.get_instance_id()
	if not _active_tweens.has(key):
		return
	var tween: Tween = _active_tweens[key] as Tween
	_active_tweens.erase(key)
	if tween != null and tween.is_valid():
		tween.kill()


func _get_volume_db(player: Node) -> float:
	if player is AudioStreamPlayer:
		return (player as AudioStreamPlayer).volume_db
	if player is AudioStreamPlayer2D:
		return (player as AudioStreamPlayer2D).volume_db
	return 0.0


func _set_volume_db(player: Node, volume_db: float) -> void:
	if player is AudioStreamPlayer:
		(player as AudioStreamPlayer).volume_db = volume_db
	elif player is AudioStreamPlayer2D:
		(player as AudioStreamPlayer2D).volume_db = volume_db
