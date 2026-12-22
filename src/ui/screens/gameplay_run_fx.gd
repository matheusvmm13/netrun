class_name GameplayRunFx
extends RefCounted
## Cosmetic feedback after a live run resolves: popups, target hits, ICE flashes.


const POPUP_SCENE := preload("res://src/ui/components/score_popup.tscn")


var overlay: Control
var pad: ActionPad
var terminal: TerminalTarget
var screen: Control
var home: Vector2
var ice_shake_px := 3.0


func popup(anchor: Vector2, message: String, ink: Color) -> void:
	if not Juice.on():
		return
	var node := POPUP_SCENE.instantiate() as ScorePopup
	node.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.add_child(node)
	node.pop(anchor + Vector2(0.0, -24.0), message, ink)


func play_run_feedback(events: Array, target_uid: int, anchor_at: Callable, db_view: Callable) -> bool:
	var view: DatabaseNode = db_view.call(target_uid)
	var breached := false
	var ice_fired := false
	var flicker := &"output"
	for event in events:
		var ev := event as GameEvent
		match ev.type:
			&"SubroutineFired":
				if not bool(ev.data.get("broken", false)):
					ice_fired = true
			&"PenaltiesApplied":
				if int(ev.data.get("draw_penalty", 0)) > 0:
					flicker = &"draw"
				if int(ev.data.get("discards_lost", 0)) > 0:
					Juice.flicker(pad.discard_button)
			&"IceDestroyed":
				if view != null:
					view.play_ice_break()
				popup(anchor_at.call(target_uid) + Vector2(0, 72), "ICE SHATTERED", DemoPalette.TEAL)
				AudioManager.sfx(&"breach_hit")
			&"RunCancelled":
				flicker = &"output"
				popup(anchor_at.call(target_uid), "CUT", DemoPalette.PINK)
			&"ScoreApplied":
				var gain := int(ev.data.get("main_gain", 0))
				if gain > 0:
					popup(anchor_at.call(TargetNode.MAIN_ID), "+%d" % gain, DemoPalette.GREEN)
					AudioManager.sfx(&"score_pop")
			&"DatabaseBreached":
				breached = true
				popup(anchor_at.call(target_uid), "BREACH", DemoPalette.GREEN)
				terminal.tick_defense(0)
				if view != null:
					view.play_hit(true)
				AudioManager.sfx(&"breach_hit")
			&"BreachFailed":
				popup(anchor_at.call(target_uid), "HELD", DemoPalette.AMBER)
				if view != null:
					view.play_hit(false)
				AudioManager.sfx(&"breach_hit", 0.1)
	if ice_fired:
		AudioManager.sfx(&"ice_fire")
		if view != null:
			view.play_ice()
		terminal.flicker(flicker)
		Juice.shake(screen, home, ice_shake_px, 0.2)
	return breached