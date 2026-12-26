class_name SettingsPanel
extends VBoxContainer
## Options in the Menu popup: reduced motion, timing games, Music / SFX volume and mute (GameSettings).


@onready var _motion: CheckBox = $ReducedMotion
@onready var _timing: CheckBox = $TimingGames
@onready var _music: HSlider = $MusicRow/Slider
@onready var _sfx: HSlider = $SfxRow/Slider
@onready var _mute: CheckBox = $Mute


func _ready() -> void:
	sync()
	_motion.toggled.connect(GameSettings.set_reduced_motion)
	_timing.toggled.connect(GameSettings.set_timing_games)
	_music.value_changed.connect(GameSettings.set_music_volume)
	_sfx.value_changed.connect(func(v: float) -> void:
		GameSettings.set_sfx_volume(v)
		AudioManager.sfx(&"ui_press")
	)
	_mute.toggled.connect(GameSettings.set_muted)


## Shows the stored values without writing them back.
func sync() -> void:
	_motion.set_pressed_no_signal(GameSettings.reduced_motion)
	_timing.set_pressed_no_signal(GameSettings.timing_games)
	_music.set_value_no_signal(GameSettings.music_volume)
	_sfx.set_value_no_signal(GameSettings.sfx_volume)
	_mute.set_pressed_no_signal(GameSettings.muted)
