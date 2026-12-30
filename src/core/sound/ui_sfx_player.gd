class_name UiSfxPlayer
extends RefCounted
## One-shot UI SFX through the live [SoundHandler] on [SoundService] (SFX bus).
## Unique play ids so rapid clicks are not eaten by filename ids.


const _VOLUMES: Dictionary = {
	&"sfx_title_confirm.wav": 1.5,
	&"sfx_title_back.wav": 1.25,
	&"sfx_pause_open.wav": 0.75,
	&"sfx_pause_close.wav": 1.0,
	&"sfx_settings_open.wav": 1.5,
	&"sfx_settings_close.wav": 1.75,
	&"sfx_settings_tab_switch.wav": 3.25,
	&"sfx_settings_option_hovered.wav": 2.0,
	&"sfx_settings_apply.wav": 3.5,
	&"sfx_bus_mute_click.wav": 2.0,
	&"sfx_bus_unmute_click.wav": 1.0,
	&"sfx_save_write.wav": 2.25,
	&"sfx_balloon_in.wav": 4.25,
	&"sfx_balloon_out.wav": 4.25,
	&"sfx_dialogue_advance.wav": 2.5,
	&"sfx_choice_menu_in.wav": 1.75,
	&"sfx_choice_select.wav": 1.5,
	&"sfx_log_open.wav": 5.75,
	&"sfx_log_close.wav": 5.75,
	&"sfx_credits_open.wav": 0.75,
	&"sfx_fade_to_black.wav": 0.85,
	&"sfx_fade_from_black.wav": 0.85,
	&"sfx_info_gain.wav": 4.25,
}

static var _next_id: int = 1


static func play(file_name: StringName) -> void:
	if file_name == &"":
		push_error("UiSfxPlayer.play: file_name is empty")
		return
	if not _VOLUMES.has(file_name):
		push_error("UiSfxPlayer.play: unknown UI file %s" % file_name)
		return
	var sound: SoundService = (
		ServicesManager.get_service(Enums.ServiceType.SOUND) as SoundService
	)
	if sound == null:
		push_error("UiSfxPlayer.play: SoundService missing")
		return
	# Boot save can finish before menu/novel injects SoundHandler.
	if not sound.has_handler():
		return
	var stream: AudioStream = AssetLibrary.load_asset(file_name) as AudioStream
	if stream == null:
		push_error("UiSfxPlayer.play: failed to load %s" % file_name)
		return
	var volume_linear: float = float(_VOLUMES[file_name])
	var play_id: StringName = StringName("ui_%d" % _next_id)
	_next_id += 1
	var config: SoundPlayConfig = sound.make_play_config(
		stream,
		Enums.SoundKind.SFX,
		play_id,
		Vector2.ZERO,
		false,
		linear_to_db(volume_linear),
		1.0,
		0.0,
		true,
		0,
		0.0,
		0.0,
	)
	sound.play(config)


## Advance tick — silent while dialogue VO is the focus.
static func play_dialogue_advance() -> void:
	var sound: SoundService = (
		ServicesManager.get_service(Enums.ServiceType.SOUND) as SoundService
	)
	if sound != null and sound.has_play(SoundCueHelper.DIALOGUE_VO_ID):
		return
	play(&"sfx_dialogue_advance.wav")
