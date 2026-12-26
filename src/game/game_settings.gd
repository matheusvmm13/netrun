class_name GameSettings
extends RefCounted
## Player options: reduced motion, timing games, Music / SFX volume and mute. Stored in user://settings.cfg and applied to Juice and
## the Music / SFX / Master buses (default_bus_layout.tres).

const PATH := "user://settings.cfg"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_MASTER := &"Master"

static var reduced_motion := false
static var music_volume := 0.7
static var sfx_volume := 0.8
static var muted := false
## The moving marker on the target. Without it every Run has no timing bonus.
static var timing_games := true


static func load_and_apply() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		reduced_motion = bool(cfg.get_value("display", "reduced_motion", reduced_motion))
		timing_games = bool(cfg.get_value("play", "timing_games", timing_games))
		music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
		muted = bool(cfg.get_value("audio", "muted", muted))
	apply()


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "reduced_motion", reduced_motion)
	cfg.set_value("play", "timing_games", timing_games)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.save(PATH)


static func apply() -> void:
	Juice.reduced_motion = reduced_motion
	_set_bus(BUS_MUSIC, music_volume, false)
	_set_bus(BUS_SFX, sfx_volume, false)
	_set_bus(BUS_MASTER, 1.0, muted)


static func set_reduced_motion(on: bool) -> void:
	reduced_motion = on
	apply()
	save()


static func set_timing_games(on: bool) -> void:
	timing_games = on
	save()


static func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	apply()
	save()


static func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	apply()
	save()


static func set_muted(on: bool) -> void:
	muted = on
	apply()
	save()


static func _set_bus(bus_name: StringName, linear: float, mute: bool) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, mute or linear <= 0.0)
