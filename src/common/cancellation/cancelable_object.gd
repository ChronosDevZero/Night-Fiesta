class_name CancelableObject
extends RefCounted
## Compose on owners: lifetime `object_token` + `on_cancel` (host destroys itself).
## Jobs use `create_linked_token()` — cancel host → cancel jobs → work returns.
##
## Lifetime bind:
##   mint_root(callback)              — free-standing root (e.g. Orchestrator)
##   bind_parent(parent, callback)    — link from parent(s)
##   bind(parent, callback)           — parent == null → mint_root; else bind_parent
##   ensure_bound(callback)           — if still null, mint_root (safety)


var object_token: CancellationToken
var on_cancel: Callable = Callable()

var _registration: CancellationRegistration


## Free-standing lifetime root. No token parent.
func mint_root(callback: Callable) -> void:
	if object_token != null:
		push_error("CancelableObject.mint_root: already set (no rebind)")
		return
	on_cancel = callback
	object_token = CancellationToken.new()
	_wire_on_cancel()


## Link from one parent token or an Array of parents (multi-parent = any).
func bind_parent(parent_or_parents: Variant, callback: Callable) -> void:
	init(parent_or_parents, callback)


## Optional parent: null → mint_root; otherwise bind_parent.
func bind(parent: CancellationToken, callback: Callable) -> void:
	if parent == null:
		mint_root(callback)
	else:
		bind_parent(parent, callback)


## If no object_token yet, mint_root. Uses callback if given, else existing on_cancel.
func ensure_bound(callback: Callable = Callable()) -> void:
	if object_token != null:
		return
	if callback.is_valid():
		mint_root(callback)
		return
	if on_cancel.is_valid():
		mint_root(on_cancel)
		return
	push_error("CancelableObject.ensure_bound: no on_cancel callback")
	mint_root(Callable())


func init(parent_or_parents: Variant, callback: Callable) -> void:
	set_object_token(parent_or_parents)
	set_on_cancel(callback)


func set_object_token(parent_or_parents: Variant) -> void:
	if object_token != null:
		push_error("CancelableObject.set_object_token: already set (no rebind)")
		return

	object_token = _link_from(parent_or_parents)
	if object_token == null:
		return
	_wire_on_cancel()


func set_on_cancel(callback: Callable) -> void:
	on_cancel = callback
	_wire_on_cancel()


func create_linked_token(extra_parents: Array = []) -> CancellationToken:
	ensure_bound()
	if object_token == null:
		push_error("CancelableObject.create_linked_token: object_token is null")
		return CancellationToken.new()

	var parents: Array = []
	parents.append(object_token)
	for i: int in range(extra_parents.size()):
		parents.append(extra_parents[i])
	return CancellationToken.create_linked_many(parents)


func _link_from(parent_or_parents: Variant) -> CancellationToken:
	if parent_or_parents == null:
		push_error("CancelableObject.set_object_token: parent is null (use mint_root / bind)")
		return null

	if parent_or_parents is CancellationToken:
		return CancellationToken.create_linked(parent_or_parents as CancellationToken)

	if parent_or_parents is Array:
		var parents: Array = parent_or_parents as Array
		if parents.is_empty():
			push_error("CancelableObject.set_object_token: parents array is empty")
			return null
		return CancellationToken.create_linked_many(parents)

	push_error(
		"CancelableObject.set_object_token: expected CancellationToken or Array, got %s"
		% type_string(typeof(parent_or_parents))
	)
	return null


func _wire_on_cancel() -> void:
	if _registration != null:
		_registration = _registration.dispose()

	if object_token == null:
		return
	if not on_cancel.is_valid():
		return

	_registration = object_token.set_on_cancelled(_invoke_on_cancel)


func _invoke_on_cancel() -> void:
	if on_cancel.is_valid():
		on_cancel.call()
