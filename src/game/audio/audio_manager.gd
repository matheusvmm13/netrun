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

var _session: Node
var _music_now: StringName = &""
var _active: AudioStreamPlayer
var _fade: Tween
var _next_voice := 0
## Music level the current moment asks for, in dB. 0 is normal.
var ducked_to := 0.0
var _duck: Tween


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


static func music(track: StringName, session: Node = null) -> void:
	var a := instance()
	if a != null:
		a._bind_session(session)
		a.play_music(track)


## A replacement scene can claim the same track before the previous scene exits.
func _bind_session(session: Node) -> void:
	if _session == session:
		return
	if is_instance_valid(_session):
		_session.tree_exiting.disconnect(stop_all)
	_session = session
	if session != null:
		session.tree_exiting.connect(stop_all)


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
	if _duck:
		_duck.kill()
	ducked_to = 0.0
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


## Release both sides of an interrupted crossfade and all pooled effects.
func stop_all() -> void:
	_bind_session(null)
	if _fade:
		_fade.kill()
		_fade = null
	for player: AudioStreamPlayer in [_music_a, _music_b]:
		player.stop()
		player.stream = null
	for voice in _pool:
		voice.stop()
		voice.stream = null
	_music_now = &""
	_active = _music_a
	_next_voice = 0


## Lowers the music under a big moment. duck(0.0) brings it back. A crossfade always wins.
static func duck(db: float, seconds := 0.08) -> void:
	var a := instance()
	if a == null or is_equal_approx(a.ducked_to, db):
		return
	a.ducked_to = db
	if a._duck:
		a._duck.kill()
	if a._active == null or (a._fade and a._fade.is_running()):
		return
	a._duck = a.create_tween()
	a._duck.tween_property(a._active, "volume_db", db, seconds)


func current_music() -> StringName:
	return _music_now


static func note(step: int) -> void:
	var manager := instance()
	if manager != null:
		manager.play_sfx(&"score_tick", 0.0, 0.8 + 0.1 * mini(step, 12))
