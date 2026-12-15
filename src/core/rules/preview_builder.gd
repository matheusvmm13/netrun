class_name PreviewBuilder
extends RefCounted
## Read-only preview of a draft run (GDD 17.3). It calls the same functions as the engine's resolver,
## so the previewed Hand Score, Net Score and Database result are the resolved ones.

## Returns {valid, reason, computation, options}. Each option is {paid_uids, settlement}; the first is "pay nothing".
static func build(job: JobState, target_id: int, card_uids: Array) -> Dictionary:
	var level: LevelState = job.level
	if level == null:
		return {"valid": false, "reason": "no level"}
	var target: TargetNode = level.target(target_id)
	if target == null:
		return {"valid": false, "reason": "unknown target"}
	var cards: Array = []
	for uid in card_uids:
		var c: CardInstance = level.find_play_card(int(uid))
		if c == null:
			return {"valid": false, "reason": "card not playable"}
		cards.append(c)
	if cards.is_empty() or cards.size() > LevelTable.MAX_PLAY_CARDS:
		return {"valid": false, "reason": "1 to 5 cards"}
	return build_for_cards(job, target, cards)

static func build_for_cards(job: JobState, target: TargetNode, cards: Array) -> Dictionary:
	var comp: RunComputation = RunResolver.compute(job, job.level, target, cards)
	var options: Array = []
	var payable: Array[IceInstance] = ScrapeRules.payable_ice(job, comp, target)
	for subset in ScrapeRules.all_subsets(payable):
		var st: Settlement = ScrapeRules.settle(job, comp, target, subset)
		if st.valid:
			options.append({"paid_uids": st.paid_uids, "settlement": st})
	if options.is_empty():
		options.append({"paid_uids": [], "settlement": ScrapeRules.settle(job, comp, target, [])})
	return {"valid": true, "reason": "", "computation": comp, "options": options}

static func option_for(preview: Dictionary, paid_uids: Array) -> Dictionary:
	var want: Array = paid_uids.duplicate()
	want.sort()
	for opt in preview["options"]:
		var have: Array = opt["paid_uids"].duplicate()
		have.sort()
		if have == want:
			return opt
	return {}
