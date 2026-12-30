class_name SettingsHost
extends RefCounted
## Duck-typed contract for nodes that embed [SettingsHandler] (pause + main menu).
## Hosts do **not** extend this class — they implement the surface below.
##
## Host must expose:
## - [code]get_input_registrar() -> InputRegistrar[/code] — settings input is routed by the host gate
## - a back handler for [signal SettingsHandler.back_requested]
##
## Host drives open / close / back:
## - [method SettingsHandler.open] / [method SettingsHandler.open_instant]
## - [method SettingsHandler.close] / [method SettingsHandler.close_instant] / [method SettingsHandler.force_close]
## - [method SettingsHandler.handle_input] while in [code]SETTINGS[/code] mode
## - [method SettingsHandler.can_commit] before closing with commit
## - [method SettingsHandler.bind_object_token] for cancel lifetime


## Connect [signal SettingsHandler.back_requested] and optionally bind the cancel token.
static func wire(
	settings: SettingsHandler,
	on_back: Callable,
	lifetime_token: CancellationToken = null,
) -> void:
	if settings == null:
		return
	if on_back.is_valid() and not settings.back_requested.is_connected(on_back):
		settings.back_requested.connect(on_back)
	if lifetime_token != null:
		settings.bind_object_token(lifetime_token)
