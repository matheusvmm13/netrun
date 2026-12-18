class_name AudioManager
extends Node
## Audio autoload (`Audio`): plays SFX and music by name from the SoundBank, crossfading music between scenes.
## Static `sfx()` / `music()` are safe without the autoload (some tests and tools run without it): they do nothing.

const CROSSFADE := 1.2
const SILENT_DB := -60.0

@export var bank: SoundBank = preload("res://src/game/audio/sound_bank.tres")

@onready var _pool: Array[AudioStreamPlayer] = []
@onready var _music_a: AudioStreamPlayer = $MusicA
@onready var _music_b: AudioStreamPlayer = $MusicB

var _music_now: StringName = &""
var _active: AudioStreamPlayer
var _fade: Tween
var _next_voice := 0


func _ready() -> void:
	for child in $Sfx.get_children():
		if child is AudioStreamPlayer:
			_pool.append(child)
	_active = _music_a
	GameSettings.load_and_apply()


static func instance() -> AudioManager:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(^"Audio") as AudioManager


static func sfx(sound: StringName, pitch_jitter := 0.0) -> void:
	var a := instance()
	if a != null:
		a.play_sfx(sound, pitch_jitter)


static func music(track: StringName) -> void:
	var a := instance()
	if a != null:
		a.play_music(track)


func play_sfx(sound: StringName, pitch_jitter := 0.0, pitch := 1.0) -> void:
	var stream: AudioStream = bank.sfx.get(sound)
	if stream == null or _pool.is_empty():
		return
	var voice := _pool[_next_voice]
	_next_voice = (_next_voice + 1) % _pool.size()
	voice.stream = stream
	voice.volume_db = float(bank.sfx_db.get(sound, 0.0))
	voice.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	voice.play()


func play_music(track: StringName) -> void:
	if track == _music_now:
		return
	_music_now = track
	var stream: AudioStream = bank.music.get(track)
	var from := _active
	var to := _music_b if _active == _music_a else _music_a
	_active = to
	if _fade:
		_fade.kill()
	if stream == null and not from.playing:
		return
	_fade = create_tween().set_parallel(true)
	if stream != null:
		to.stream = stream
		to.volume_db = SILENT_DB
		to.play()
		_fade.tween_property(to, "volume_db", 0.0, CROSSFADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if from.playing:
		_fade.tween_property(from, "volume_db", SILENT_DB, CROSSFADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_fade.chain().tween_callback(from.stop)


func current_music() -> StringName:
	return _music_now


static func note(step: int) -> void:
	var manager := instance()
	if manager != null:
		manager.play_sfx(&"score_tick", 0.0, 0.8 + 0.12 * mini(step, 8))
