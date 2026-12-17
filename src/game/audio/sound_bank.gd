@tool
class_name SoundBank
extends Resource
## Name → stream table for the Audio autoload. The shared instance is `src/game/audio/sound_bank.tres`;
## sources and licences are listed in `assets/audio/CREDITS.md`.

@export var sfx: Dictionary[StringName, AudioStream] = {}
@export var music: Dictionary[StringName, AudioStream] = {}
## Per-sound trim in dB, applied on top of the SFX bus.
@export var sfx_db: Dictionary[StringName, float] = {}
