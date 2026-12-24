class_name ExtractionPanel
extends HBoxContainer
## The choice after a clear: what Jacking Out secures, and what going deeper pays, costs and risks.

var _leave: Label
var _deeper: Label


func _ready() -> void:
	size_flags_horizontal = SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 16)
	_leave = _column("JackOut", 320, DemoPalette.TEAL)
	_deeper = _column("GoDeeper", 500, DemoPalette.AMBER)
	hide()


func open(job: JobState) -> void:
	var secured := Extraction.payout(job)
	_leave.text = "JACK OUT\nSecure %d Payout\n%d from Servers  +  %d unspent %s\nThe Job ends here." % [
		secured, job.clear_rewards, Extraction.unspent(job), "Cred" if Extraction.unspent(job) == 1 else "Creds"]
	var next := job.level_number + 1
	var lines := PackedStringArray([
		"GO DEEPER  /  %s  /  TARGET %d" % [str(LevelTable.level(next).name).to_upper(), LevelTable.target_of(next, job.target_pct)],
		"A clear adds %d Payout or more%s" % [Extraction.next_gain(job),
			", minus what you spend" if job.level_number == NetworkRoutes.MARKET_AFTER_LEVEL else ""],
		"Trace %d / %d now, then +%d each Run before ICE" % [job.trace, RigRules.LIMIT, RigRules.base_trace(job, next)],
		"Security on Run 3: %s, +%d Trace" % [Protocols.ALERTS[next - 1], RigRules.SECURITY_TRACE],
		"Fail and you lose all %d." % secured])
	if job.level_number == NetworkRoutes.MARKET_AFTER_LEVEL:
		lines.append("The Market opens first. Entering it commits you.")
	_deeper.text = "\n".join(lines)
	show()


func _column(id: String, width: int, ink: Color) -> Label:
	var plate := StyleBoxFlat.new()
	plate.bg_color = DemoPalette.NAVY_1
	plate.border_color = ink
	plate.border_width_top = 3
	plate.set_content_margin_all(14)
	var panel := PanelContainer.new()
	panel.name = id
	panel.custom_minimum_size.x = width
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", plate)
	var label := Label.new()
	label.add_theme_color_override("font_color", DemoPalette.CREAM)
	label.add_theme_font_size_override("font_size", 16)
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.size_flags_vertical = SIZE_FILL
	panel.add_child(label)
	add_child(panel)
	return label
