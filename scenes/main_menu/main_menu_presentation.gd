class_name MainMenuPresentation
extends RefCounted
## Runtime chrome after main-menu spawn: BG, theme SoundHandler inject.
## Fades go through shell TransitionHandler (ObjectCollection).


const THEME_FILE: StringName = &"Night_Fiesta_Main_Theme_v3.mp3"
const BG_FILE: StringName = &"main_menu_bg.png"
const THEME_PLAY_ID: StringName = &"main_menu_theme"
const VOID_HUM_FILE: StringName = &"amb_title_void_hum.wav"
const VOID_HUM_PLAY_ID: StringName = &"main_menu_void_hum"
## Under theme (~6 LU quieter pocket than bed-at-1.0).
const VOID_HUM_VOL: float = 0.5

var _host: Node
var _bg: TextureRect
var _main_panel: Control
var _confirm_panel: Control
var _endings_gallery: Control
var _sound_handler: SoundHandler


func setup(
	host: Node,
	bg: TextureRect,
	main_panel: Control,
	confirm_panel: Control,
	sound_handler: SoundHandler,
	endings_gallery: Control = null,
) -> void:
	_host = host
	_bg = bg
	_main_panel = main_panel
	_confirm_panel = confirm_panel
	_endings_gallery = endings_gallery
	_sound_handler = sound_handler


func is_fading() -> bool:
	var transition: TransitionHandler = _transition()
	return transition != null and transition.is_busy()


func load_background() -> void:
	var tex: Texture2D = AssetLibrary.load_asset(BG_FILE) as Texture2D
	if tex == null:
		push_error("MainMenuPresentation: failed to load %s" % BG_FILE)
		return
	if _bg != null:
		_bg.texture = tex


func inject_sound_and_theme() -> void:
	if _sound_handler == null:
		push_error("MainMenuPresentation: SoundHandler missing")
		return
	var service: SoundService = (
		ServicesManager.get_service(Enums.ServiceType.SOUND) as SoundService
	)
	if service == null:
		push_error("MainMenuPresentation: SoundService missing")
		return
	service.set_handler(_sound_handler)
	var stream: AudioStream = AssetLibrary.load_asset(THEME_FILE) as AudioStream
	if stream == null:
		push_error("MainMenuPresentation: failed to load %s" % THEME_FILE)
		return
	var config: SoundPlayConfig = service.make_play_config(
		stream,
		Enums.SoundKind.OST,
		THEME_PLAY_ID,
		Vector2.ZERO,
		true,
		linear_to_db(0.95),
		1.0,
		0.0,
		true,
		0,
		0.95,
		0.0,
	)
	service.play(config)
	var void_stream: AudioStream = AssetLibrary.load_asset(VOID_HUM_FILE) as AudioStream
	if void_stream == null:
		push_error("MainMenuPresentation: failed to load %s" % VOID_HUM_FILE)
		return
	var void_config: SoundPlayConfig = service.make_play_config(
		void_stream,
		Enums.SoundKind.SFX,
		VOID_HUM_PLAY_ID,
		Vector2.ZERO,
		true,
		linear_to_db(VOID_HUM_VOL),
		1.0,
		0.0,
		true,
		0,
		1.5,
		0.0,
	)
	service.play(void_config)


## Fade out title theme (Continue / New Game / ending replay).
func fade_out_theme(duration_sec: float = 1.2) -> void:
	var service: SoundService = (
		ServicesManager.get_service(Enums.ServiceType.SOUND) as SoundService
	)
	if service == null:
		return
	service.stop(THEME_PLAY_ID, duration_sec)
	service.stop(VOID_HUM_PLAY_ID, duration_sec)


## Hide menu chrome before hop / credits (shell BlackVoid stays underneath).
func hide_menu_chrome() -> void:
	if _bg != null:
		_bg.visible = false
	if _main_panel != null:
		_main_panel.visible = false
	if _confirm_panel != null:
		_confirm_panel.visible = false
	if _endings_gallery != null:
		_endings_gallery.visible = false


func restore_menu_visuals() -> void:
	load_background()
	if _bg != null:
		_bg.visible = true
		_bg.modulate = Color.WHITE
	if _main_panel != null:
		_main_panel.visible = true
	if _confirm_panel != null:
		_confirm_panel.visible = false


func fade_to_black() -> void:
	var transition: TransitionHandler = _transition()
	if transition == null:
		push_error("MainMenuPresentation.fade_to_black: TransitionHandler missing")
		return
	await transition.start_transition(Enums.TransitionId.FADE_TO_BLACK)


func fade_from_black() -> void:
	var transition: TransitionHandler = _transition()
	if transition == null:
		push_error("MainMenuPresentation.fade_from_black: TransitionHandler missing")
		return
	await transition.start_transition(Enums.TransitionId.FADE_FROM_BLACK)


func ensure_covered() -> void:
	var transition: TransitionHandler = _transition()
	if transition != null:
		transition.set_covered(true)


func ensure_uncovered() -> void:
	var transition: TransitionHandler = _transition()
	if transition != null:
		transition.set_covered(false)


func _transition() -> TransitionHandler:
	var service: IObjectCollectionService = ServicesManager.get_service(
		Enums.ServiceType.OBJECT_COLLECTION
	) as IObjectCollectionService
	if service == null:
		return null
	return service.get_object(Enums.RefObjectName.TRANSITION_HANDLER) as TransitionHandler
