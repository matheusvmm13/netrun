class_name SimReport
extends RefCounted
## Renders merged SimStats as the Markdown balance report (GDD 19).

var s: Dictionary = {}
var lines: PackedStringArray = []

static func render(bot_name: String, stats: Dictionary, _options: Dictionary = {}) -> String:
	var report := SimReport.new()
	report.s = stats
	report._render(bot_name)
	return "\n".join(report.lines)

func _g(d: Dictionary, k: String) -> float:
	return float(d.get(k, 0.0))

func _sub(k: String) -> Dictionary:
	return s.get(k, {})

func _pct(a: float, b: float) -> String:
	return "%.1f%%" % (100.0 * a / b) if b > 0.0 else "n/a"

func _q(arr: Array, p: float) -> float:
	if arr.is_empty():
		return 0.0
	var a: Array = arr.duplicate()
	a.sort()
	return float(a[mini(a.size() - 1, int(p * float(a.size())))])

## One compact line for tuning sweeps.
static func summary(stats: Dictionary) -> String:
	var r := SimReport.new()
	r.s = stats
	return r._summary()

func _summary() -> String:
	var jobs: float = _g(s, "jobs")
	var wins: float = _g(s, "wins")
	var clear: PackedStringArray = []
	var unused: PackedStringArray = []
	var breach: PackedStringArray = []
	var paid: PackedStringArray = []
	for li in range(1, LevelTable.FINAL_LEVEL + 1):
		var k: String = str(li)
		var reached: float = _g(_sub("reached"), k)
		var cleared: float = _g(_sub("cleared"), k)
		clear.append("%.0f" % (100.0 * cleared / maxf(1.0, reached)))
		unused.append("%.1f" % (_g(_sub("unused_runs_cleared_sum"), k) / maxf(1.0, cleared)))
		breach.append("%.0f" % (100.0 * _g(_sub("level_with_breach"), k) / maxf(1.0, reached)))
		paid.append("%.0f" % (100.0 * _g(_sub("main_ice_levels_paid"), k) / maxf(1.0, _g(_sub("main_ice_levels"), k))))
	var dw: Dictionary = _sub("daemon_end_won")
	var top: PackedStringArray = []
	var dead: PackedStringArray = []
	var ranked: Array = []
	for id in DaemonCatalogue.ids():
		ranked.append([float(_g(dw, String(id))) / maxf(1.0, wins), String(id)])
		var loadout: float = _g(_sub("daemon_end"), String(id)) / maxf(1.0, jobs)
		if loadout < 0.15:
			dead.append("%s %.0f" % [String(id), 100.0 * loadout])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in 3:
		top.append("%s %.0f" % [ranked[i][1], 100.0 * ranked[i][0]])
	var cw: Dictionary = _sub("card_end_won")
	var card_max: float = 0.0
	var card_max_id: String = ""
	for id in CardCatalogue.special_ids():
		var share: float = _g(cw, String(id)) / maxf(1.0, wins)
		if share > card_max:
			card_max = share
			card_max_id = String(id)
	var ice_loss: PackedStringArray = []
	for li in range(2, LevelTable.FINAL_LEVEL + 1):
		var kk: String = str(li)
		ice_loss.append("%.0f" % (100.0 * _g(_sub("loss_sum"), kk) / maxf(1.0, _g(_sub("ice_runs"), kk))))
	var pom: Array = s.get("peak_over_median", [])
	var bd: Dictionary = _sub("boss_daemons")
	var boss_total: float = 0.0
	for k in bd:
		boss_total += float(bd[k])
	var secured: String = ""
	var ex: Dictionary = stats_extraction()
	if not ex.is_empty():
		secured = " | secured %.1f avg payout %.2f lost trace/runs %.1f/%.1f" % [
			100.0 * _secured_jobs(ex) / _g(ex, "jobs"), _g(ex, "haul") / _g(ex, "jobs"),
			100.0 * _g(ex, "lost_trace") / _g(ex, "jobs"), 100.0 * _g(ex, "lost_runs") / _g(ex, "jobs")]
	var last_pay: float = _g(s, "pays_last_run") / maxf(1.0, _g(s, "pays"))
	return "win %.1f | clear %s | unused %s | breach %s | mainpaid L3/L4 %s/%s | daemons(win) %s low[%s] | ram3 %.0f | cardmax %s %.0f rare %.0f | peak/med %.1f | paylast %.0f | ice L2-4 %s" % [
		100.0 * wins / maxf(1.0, jobs), "/".join(clear), "/".join(unused), "/".join(breach), paid[2], paid[3], ", ".join(top),
		",".join(dead), 100.0 * _g(bd, "3") / maxf(1.0, boss_total), card_max_id, 100.0 * card_max,
		100.0 * _g(s, "won_with_rare_card") / maxf(1.0, wins), _q(pom, 0.5), 100.0 * last_pay, "/".join(ice_loss)] + secured

func _render(bot_name: String) -> void:
	var jobs: float = _g(s, "jobs")
	var wins: float = _g(s, "wins")
	var p: float = wins / jobs
	var ci: float = 1.96 * sqrt(p * (1.0 - p) / jobs)
	lines.append("### Bot `%s`: %d jobs" % [bot_name, int(jobs)])
	lines.append("")
	lines.append("- Job win rate: **%.1f%%** (95%% CI +-%.1f)" % [100.0 * p, 100.0 * ci])
	lines.append("")
	lines.append("| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |")
	lines.append("|---|---|---|---|---|---|---|")
	var reached: Dictionary = _sub("reached")
	var cleared: Dictionary = _sub("cleared")
	for li in range(1, LevelTable.FINAL_LEVEL + 1):
		var k: String = str(li)
		var r: float = _g(reached, k)
		var c: float = _g(cleared, k)
		var ru: Dictionary = _sub("runs_used_cleared").get(k, {})
		var run_sum: float = 0.0
		var run_n: float = 0.0
		for rk in ru:
			run_sum += float(rk) * float(ru[rk])
			run_n += float(ru[rk])
		var unused: float = _g(_sub("unused_runs_cleared_sum"), k)
		var ratios: Array = _sub("score_ratio").get(k, [])
		var hs: Array = _sub("hand_scores").get(k, [])
		lines.append("| L%d | %s | %s (%d/%d) | %.2f | %.2f | %.2f - %.2f - %.2f | %d / %d / %d / %d |" % [
			li, _pct(r, jobs), _pct(c, r), int(c), int(r), run_sum / maxf(1.0, run_n), unused / maxf(1.0, c),
			_q(ratios, 0.1), _q(ratios, 0.5), _q(ratios, 0.9), _q(hs, 0.1), _q(hs, 0.5), _q(hs, 0.9), _q(hs, 1.0)])
	lines.append("")
	lines.append("Cumulative job win from per-level rates: %s" % _pct(wins, jobs))
	lines.append("")
	_render_extraction()
	_render_power(jobs)
	_render_builds()
	_render_intrusion()
	_render_usage(jobs, wins)
	_render_ice(jobs)
	_render_flow(jobs)

func stats_extraction() -> Dictionary:
	return _sub("extraction")

func _secured_jobs(ex: Dictionary) -> float:
	var n: float = _g(ex, "won")
	for li in range(1, LevelTable.FINAL_LEVEL):
		n += _g(ex, "out_%d" % li)
	return n

## A share of Jobs with its 95% range.
func _rate(a: float, n: float) -> String:
	var p: float = a / n if n > 0.0 else 0.0
	return "%.1f ±%.1f%%" % [100.0 * p, 100.0 * 1.96 * sqrt(p * (1.0 - p) / maxf(1.0, n))]

## Average Payout over all Jobs with its 95% range.
func _payout(ex: Dictionary) -> String:
	var n: float = _g(ex, "jobs")
	var mean: float = _g(ex, "haul") / n
	var variance: float = maxf(0.0, _g(ex, "haul_sq") / n - mean * mean)
	return "%.2f ±%.2f" % [mean, 1.96 * sqrt(variance / n)]

const JACK_OUT_COLUMNS: Array[String] = ["Secured a Payout", "Jacked Out", "after L1", "after L2", "after L3",
	"Won", "Lost to Trace", "Lost out of Runs", "Avg Payout (all Jobs)"]

## One row of the Jack Out policy comparison, cells in JACK_OUT_COLUMNS order.
static func jack_out_row(stats: Dictionary) -> String:
	var r := SimReport.new()
	r.s = stats
	var ex: Dictionary = r.stats_extraction()
	var n: float = r._g(ex, "jobs")
	var secured: float = r._secured_jobs(ex)
	var cells: PackedStringArray = [r._rate(secured, n), r._rate(secured - r._g(ex, "won"), n)]
	for li in range(1, LevelTable.FINAL_LEVEL):
		cells.append(r._rate(r._g(ex, "out_%d" % li), n))
	for key in ["won", "lost_trace", "lost_runs"]:
		cells.append(r._rate(r._g(ex, key), n))
	cells.append(r._payout(ex))
	return " | ".join(cells)

## Demo Jobs only: where the Job ended and what Payout came out of it.
func _render_extraction() -> void:
	var ex: Dictionary = stats_extraction()
	if ex.is_empty():
		return
	var n: float = _g(ex, "jobs")
	var secured: float = _secured_jobs(ex)
	var exits: PackedStringArray = []
	for li in range(1, LevelTable.FINAL_LEVEL):
		exits.append("after L%d %s" % [li, _rate(_g(ex, "out_%d" % li), n)])
	lines.append("**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)")
	lines.append("")
	lines.append("- Secured a Payout: **%s** of Jobs (won %s, Jacked Out %s)" % [
		_rate(secured, n), _rate(_g(ex, "won"), n), _rate(secured - _g(ex, "won"), n)])
	lines.append("- Jack Out layer: %s" % ", ".join(exits))
	lines.append("- Lost the Payout: to Trace %s, out of Runs %s, other %s" % [
		_rate(_g(ex, "lost_trace"), n), _rate(_g(ex, "lost_runs"), n), _rate(_g(ex, "lost_other"), n)])
	lines.append("- Average Payout secured: **%s** over all Jobs, %.2f over Jobs that secured one" % [
		_payout(ex), _g(ex, "haul") / maxf(1.0, secured)])
	lines.append("- Creds per Job: %.1f earned before the Market, %.1f after it, %.1f from selling Daemons, %.1f spent; %.1f unspent in a secured Payout" % [
		_g(ex, "creds_before_market") / n, _g(ex, "creds_after_market") / n, _g(ex, "creds_sold") / n, _g(ex, "creds_spent") / n,
		_g(ex, "unspent") / maxf(1.0, secured)])
	var hubs: Dictionary = _sub("hubs")
	for li in range(1, LevelTable.FINAL_LEVEL):
		var cells: PackedStringArray = []
		for band in 5:
			var odds: Dictionary = hubs.get("%d|%d" % [li, band], {})
			if not odds.is_empty():
				cells.append("%s %s of %d" % ["60+" if band == 4 else "%d-%d" % [band * 15, band * 15 + 14],
					_pct(_g(odds, "cleared"), _g(odds, "went")), int(_g(odds, "went"))])
		if cells.is_empty():
			continue
		lines.append("- Cleared L%d after going deeper, by Trace at the hub: %s" % [li + 1, ", ".join(cells)])
	lines.append("")

## Demo Jobs: whether the build grows into big hands.
func _render_power(jobs: float) -> void:
	var d: Dictionary = _sub("power")
	if d.is_empty():
		return
	lines.append("**Growth**")
	lines.append("")
	var best: Dictionary = d.get("best", {})
	var one_run: Dictionary = d.get("one_run", {})
	var bests: PackedStringArray = []
	var quick: PackedStringArray = []
	for li in range(1, LevelTable.FINAL_LEVEL + 1):
		var k := str(li)
		bests.append("L%d %d" % [li, int(_q(best.get(k, []), 0.5))])
		quick.append("L%d %s" % [li, _pct(_g(one_run, k), _g(_sub("cleared"), k))])
	lines.append("- Best Hand Score on the Main Server (median): %s, so L4 is **%.1fx** L1" % [", ".join(bests),
		_q(best.get("4", []), 0.5) / maxf(1.0, _q(best.get("1", []), 0.5))])
	var steps: PackedStringArray = []
	for step in ["500", "1000", "2000"]:
		steps.append("%s+ in %s" % [step, _pct(_g(d.get("reached", {}), step), jobs)])
	lines.append("- Jobs with a hand of: %s" % ", ".join(steps))
	lines.append("- Clears that took one Run: %s" % ", ".join(quick))
	var credit: Dictionary = d.get("credit", {})
	var credits: PackedStringArray = []
	for k: String in credit:
		credits.append("L%s %s Daemons, %s upgrades (a protocol ran in %s of hands, at x3 or more in %s; a build of 2+ pieces behind %s)" % [k, _pct(_g(credit[k], "daemons"), _g(credit[k], "hands")), _pct(_g(credit[k], "upgrades"), _g(credit[k], "hands")), _pct(_g(credit[k], "protocol"), _g(credit[k], "hands")), _pct(_g(credit[k], "protocol3"), _g(credit[k], "hands")), _pct(_g(credit[k], "built"), _g(credit[k], "hands"))])
	credits.sort()
	lines.append("- Power a Main Server hand would lose without them: %s" % "; ".join(credits))
	var b: Dictionary = _sub("builds")
	var upgraded: Dictionary = b.get("upgraded", {})
	if not upgraded.is_empty():
		var total := 0.0
		var shares: PackedStringArray = []
		for script: String in Protocols.SCRIPTS:
			total += _g(upgraded, script)
			if upgraded.has(script):
				shares.append("%s %s" % [script, _pct(_g(b.get("upgraded_won", {}), script), _g(s, "wins"))])
		lines.append("- Script upgrades per Job: **%.2f**. Winning Jobs that upgraded: %s" % [total / jobs, ", ".join(shares)])
	lines.append("")


## Demo Jobs with reward offers: how often the player shapes the build.
func _render_builds() -> void:
	var b: Dictionary = _sub("builds")
	if b.is_empty():
		return
	var n: float = _g(b, "jobs")
	lines.append("**Build choices and Databases**")
	lines.append("")
	lines.append("- Build decisions per Job (offers taken or skipped, plus Market buys): **%.1f** over all Jobs, %.1f over Jobs that reached the vault (%s of those had 8 or more)" % [
		_g(b, "decisions") / n, _g(b, "vault_decisions") / maxf(1.0, _g(b, "vault_jobs")), _pct(_g(b, "vault_eight"), _g(b, "vault_jobs"))])
	lines.append("- Breached the Visible Database on Public Gateway: **%s** of Jobs" % _pct(_g(b, "l1_visible"), n))
	lines.append("- Cards Purged at the Market: **%.2f** per Job that reached it" % (_g(b, "purges") / maxf(1.0, _g(b, "market_jobs"))))
	lines.append("- Held a special card or Daemon when the Market opened: **%s** of Jobs that reached it" % _pct(_g(b, "market_piece"), _g(b, "market_jobs")))
	var offered: Dictionary = b.get("offered", {})
	var taken: Dictionary = b.get("taken", {})
	var parts: PackedStringArray = []
	for source in ["jack_in", "clear", "database"]:
		parts.append("%s %s of %d" % [source, _pct(_g(taken, source), _g(offered, source)), int(_g(offered, source))])
	lines.append("- Offers taken: " + ", ".join(parts))
	var breached: Dictionary = b.get("breached", {})
	lines.append("- Databases breached per Job: visible %.2f, encrypted %.2f, hidden %.2f" % [
		_g(breached, "visible") / n, _g(breached, "encrypted") / n, _g(breached, "hidden") / n])
	lines.append("")


## Demo Jobs: where Trace came from, and how many Interrupts did something.
func _render_intrusion() -> void:
	var d: Dictionary = _sub("intrusion")
	var runs: Dictionary = d.get("runs", {})
	if runs.is_empty():
		return
	var n: float = _g(d, "jobs")
	var by_level: Dictionary = d.get("trace_by_level", {})
	var by_source: Dictionary = d.get("trace_by_source", {})
	var levels: PackedStringArray = []
	for li in range(1, LevelTable.FINAL_LEVEL + 1):
		var k: String = str(li)
		levels.append("L%d %.1f per Run, %.1f per Server" % [li, _g(by_level, k) / maxf(1.0, _g(runs, k)),
			_g(by_level, k) / maxf(1.0, _g(_sub("reached"), k))])
	var sources: PackedStringArray = []
	for source in by_source:
		sources.append("%s %+.1f" % [source, float(by_source[source]) / n])
	lines.append("**Trace and Interrupts**")
	lines.append("")
	lines.append("- Trace from Runs: %s" % ", ".join(levels))
	lines.append("- Trace per Job by source (discards, rewards and cooling not included): %s" % ", ".join(sources))
	lines.append("- Interrupts per Job: %.1f granted, %.1f used on an ICE effect, %.2f suppressed by ICE" % [
		_g(d, "breaks_granted") / n, _g(d, "breaks_used") / n, _g(d, "breaks_suppressed") / n])
	var security: PackedStringArray = []
	for li in range(2, LevelTable.FINAL_LEVEL + 1):
		var outcomes: Dictionary = _sub("security").get(str(li), {})
		var total: float = _g(outcomes, "fired") + _g(outcomes, "cancelled") + _g(outcomes, "ended_early")
		security.append("L%d fired %s, cancelled %s, over before Run 3 %s" % [li, _pct(_g(outcomes, "fired"), total),
			_pct(_g(outcomes, "cancelled"), total), _pct(_g(outcomes, "ended_early"), total)])
	lines.append("- Security: %s" % "; ".join(security))
	lines.append("- ICE destroyed with Scrape per Job: %.2f" % (_g(s, "pays") / n))
	lines.append("")


func _render_usage(jobs: float, wins: float) -> void:
	lines.append("**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)")
	lines.append("")
	lines.append("| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |")
	lines.append("|---|---|---|---|")
	var de: Dictionary = _sub("daemon_end")
	var dw: Dictionary = _sub("daemon_end_won")
	for id in DaemonCatalogue.ids():
		var k: String = String(id)
		lines.append("| %s | %s | %s | %s |" % [k, _pct(_g(de, k), jobs), _pct(_g(dw, k), wins), _pct(_g(dw, k), _g(de, k))])
	var bd: Dictionary = _sub("boss_daemons")
	var boss_total: float = 0.0
	for k in bd:
		boss_total += float(bd[k])
	lines.append("")
	var boss_parts: PackedStringArray = []
	for k in bd:
		boss_parts.append("%sx: %s" % [k, _pct(float(bd[k]), boss_total)])
	lines.append("RAM at the boss (installed Daemons when L4 starts): " + ", ".join(boss_parts) + "  -> RAM full (3/3) in **%s** of boss attempts" % _pct(_g(bd, "3"), boss_total))
	lines.append("")
	lines.append("**Special cards** (share of winning decks containing at least one / win rate when in final deck)")
	lines.append("")
	lines.append("| Card | In winning decks | Win rate when in final deck |")
	lines.append("|---|---|---|")
	var ce: Dictionary = _sub("card_end")
	var cw: Dictionary = _sub("card_end_won")
	for id in CardCatalogue.special_ids():
		var k2: String = String(id)
		lines.append("| %s | %s | %s |" % [k2, _pct(_g(cw, k2), wins), _pct(_g(cw, k2), _g(ce, k2))])
	lines.append("")
	lines.append("Winning decks with a Rare special card: %s. Winning jobs: avg final deck size %.1f." % [_pct(_g(s, "won_with_rare_card"), wins), _g(s, "won_deck_size_sum") / maxf(1.0, wins)])
	var ice_loss: PackedStringArray = []
	for li in range(2, LevelTable.FINAL_LEVEL + 1):
		var kk: String = str(li)
		ice_loss.append("%.0f" % (100.0 * _g(_sub("loss_sum"), kk) / maxf(1.0, _g(_sub("ice_runs"), kk))))
	var pom: Array = s.get("peak_over_median", [])
	lines.append("Highest Hand Score / median Hand Score in winning jobs: median %.1fx, p10 %.1fx (target >= 3x)." % [_q(pom, 0.5), _q(pom, 0.1)])
	lines.append("")

func _render_ice(jobs: float) -> void:
	lines.append("**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)")
	lines.append("")
	lines.append("| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |")
	lines.append("|---|---|---|---|---|---|---|")
	var ice: Dictionary = _sub("ice")
	var mp: Dictionary = _sub("main_ice_present")
	var dp: Dictionary = _sub("db_ice_present")
	for id in IceCatalogue.ids():
		var k: String = String(id)
		var e: Dictionary = ice.get(k, {})
		var m: Dictionary = mp.get(k, {})
		var d: Dictionary = dp.get(k, {})
		lines.append("| %s | %d | %d | %d | %s | %d (%s) | %d (%s) |" % [
			k, IceCatalogue.DEFS[id]["tier"], int(_g(e, "runs")), int(_g(e, "paid")), _pct(_g(e, "paid"), _g(e, "runs")),
			int(_g(m, "levels")), _pct(_g(m, "cleared"), _g(m, "levels")), int(_g(d, "levels")), _pct(_g(d, "cleared"), _g(d, "levels"))])
	lines.append("")
	var subs: Dictionary = _sub("subs")
	var sb: Dictionary = _sub("subs_broken")
	var parts: PackedStringArray = []
	for k in subs:
		parts.append("%s %d (%d broken)" % [k, int(subs[k]), int(_g(sb, k))])
	lines.append("Subroutines fired: " + ", ".join(parts) + "; SEVER cancellations: %d" % int(_g(s, "severs")))
	lines.append("")

func _render_flow(jobs: float) -> void:
	lines.append("| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |")
	lines.append("|---|---|---|---|---|---|")
	for li in range(1, LevelTable.FINAL_LEVEL + 1):
		var k: String = str(li)
		var r: float = _g(_sub("reached"), k)
		var ir: float = _g(_sub("ice_runs"), k)
		lines.append("| L%d | %d / %d | %s | %s | %s | %s |" % [
			li, int(_g(_sub("main_runs"), k)), int(_g(_sub("db_runs"), k)), _pct(_g(_sub("level_with_breach"), k), r),
			_pct(_g(_sub("loss_sum"), k), ir), _pct(_g(_sub("floor_runs"), k), ir), _pct(_g(_sub("main_ice_levels_paid"), k), _g(_sub("main_ice_levels"), k))])
	lines.append("")
	lines.append("Scrape payments: %d total (%d on the Main Server, %d on Databases); **%s on the last run**. Salvage: %d drops, %d played." % [
		int(_g(s, "pays")), int(_g(s, "pays_main")), int(_g(s, "pays_db")), _pct(_g(s, "pays_last_run"), _g(s, "pays")), int(_g(s, "salvage_drops")), int(_g(s, "salvage_played"))])
	lines.append("Rejected commands (must be 0): %d" % int(_g(s, "rejected_commands")))
