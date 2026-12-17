@tool
class_name FictionCopy
extends Resource
## Runner vs Corp copy for the demo: the player's handle and the short lines the Runner and the Corp speak.
## The shared instance is `src/ui/theme/fiction_copy.tres`. `%s` / `%d` slots are filled by the screens;
## keep net log lines to one terminal row (about 30 characters with the speaker).

@export_group("Runner")
@export var runner_handle: String
@export var hub_tagline: String
@export var hub_cta: String
## Corp name, target score.
@export var hub_next_target: String

@export_group("Endings")
@export var access_granted_head: String
## Spoken by the Runner. Corp name.
@export var access_granted_line: String
@export var connection_lost_head: String
## Spoken by the Corp.
@export var connection_lost_line: String

@export_group("Net log")
@export var log_jack_in: String
@export var log_session: String
## Main Server gain.
@export var log_main_gain: String
## Database name.
@export var log_breach: String
## Database name.
@export var log_breach_held: String
## Database name.
@export var log_probe: String
## ICE name, subroutine id.
@export var log_ice_fired: String
@export var log_run_cut: String

@export_group("Reward")
@export var reward_head: String
## Database name.
@export var reward_sub: String


func runner_says(line: String) -> String:
	return "%s // %s" % [runner_handle, line]


static func corp_says(line: String) -> String:
	return "CORP // " + line


static func ice_says(line: String) -> String:
	return "ICE // " + line


static func probe_says(line: String) -> String:
	return "PROBE // " + line
