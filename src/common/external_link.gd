class_name ExternalLink
extends RefCounted
## Opens a URL in the OS browser and freezes the SceneTree until focus returns
## (so music / gameplay do not keep running underneath).
##
## Does **not** minimize or change window mode. Exclusive fullscreen + minimize/restore
## can glitch the display (wrong colors / monitor drop) on some GPUs.


static var _frozen_for_link: bool = false
## Ignore spurious focus-in right after shell_open (browser steal / OS flicker).
static var _ignore_focus_until_msec: int = 0
const _FOCUS_GRACE_MSEC: int = 750


static func open(url: String, tree: SceneTree) -> void:
	if url.is_empty():
		return
	OS.shell_open(url)
	_ignore_focus_until_msec = Time.get_ticks_msec() + _FOCUS_GRACE_MSEC
	_frozen_for_link = true
	if tree != null:
		tree.paused = true


static func is_frozen_for_link() -> bool:
	return _frozen_for_link


## Call from a PROCESS_MODE_ALWAYS node on focus-in / application resume / poll.
static func on_focus_restored(tree: SceneTree) -> void:
	if not _frozen_for_link:
		return
	if Time.get_ticks_msec() < _ignore_focus_until_msec:
		return
	_unfreeze(tree)


## Poll while frozen: some restores skip focus notifications.
static func poll_while_frozen(tree: SceneTree) -> void:
	if not _frozen_for_link:
		return
	if Time.get_ticks_msec() < _ignore_focus_until_msec:
		return
	if not DisplayServer.window_is_focused(DisplayServer.MAIN_WINDOW_ID):
		return
	_unfreeze(tree)


static func _unfreeze(tree: SceneTree) -> void:
	_frozen_for_link = false
	_ignore_focus_until_msec = 0
	if tree != null:
		tree.paused = false
