extends Node

## Runs one game of Not Me!!!.
## All content and rules come from Data/game_data.json; nothing about a problem,
## action, score or tax rate is hardcoded here. Edit that file and the next run
## picks it up, including mid-session (see _refresh_data_if_changed).

const DATA_PATH := "res://Data/game_data.json"

const SCENES := {
	"menu": "res://Scenes/MainMenu.tscn",
	"briefing": "res://Scenes/ProblemStatement.tscn",
	"war_room": "res://Scenes/WarRoom.tscn",
	"intel": "res://Scenes/IntelReport.tscn",
	"argument": "res://Scenes/ArgumentForm.tscn",
	"verdict": "res://Scenes/SpeechVerdict.tscn",
	"taxes": "res://Scenes/TaxCollection.tscn",
	"game_over": "res://Scenes/GameOver.tscn",
}

# Loaded from the data file. The names are kept from the old constants so the
# screens can read them the same way.
var data: Dictionary = {}
var APPROACHES: Array = []
var ACTIONS: Array = []
var PROBLEMS: Array = []
var START_MOOD := 60
var START_FUNDS := 10000
var SPEECH_DAYS := 7
var EVIDENCE_MAX := 3
var MOOD_MIN := 0
var MOOD_MAX := 100

var speech_rules: Dictionary = {}
var tax_tiers: Array = []
var intel_copy: Dictionary = {}
var data_issues: Array[String] = []

var round_index := 0
var day_number := 1
var funds := START_FUNDS
var mood := START_MOOD
var days_left := SPEECH_DAYS
var problem: Dictionary = {}
var selected_country := -1
var evidence: Array[Dictionary] = []
var action: Dictionary = {}
var intel_lines: Array[Dictionary] = []
var last_result: Dictionary = {}
var last_taxes: Dictionary = {}
var taxes_round := -1
var rounds_survived := 0

var _data_mtime := 0


func _ready() -> void:
	reload_data()


func reload_data() -> void:
	var result := GameData.load_from(DATA_PATH)
	data = result["data"]
	data_issues.clear()
	for issue in result["issues"]:
		data_issues.append(str(issue))
		push_warning("game_data.json: " + str(issue))
	_data_mtime = FileAccess.get_modified_time(DATA_PATH)
	_apply(data)


func _apply(loaded: Dictionary) -> void:
	var settings: Dictionary = loaded["settings"]
	START_MOOD = int(settings["start_mood"])
	START_FUNDS = int(settings["start_funds"])
	SPEECH_DAYS = int(settings["days_per_round"])
	EVIDENCE_MAX = int(settings["evidence_max"])
	MOOD_MIN = int(settings["mood_min"])
	MOOD_MAX = int(settings["mood_max"])
	APPROACHES = loaded["approaches"]
	ACTIONS = loaded["actions"]
	PROBLEMS = loaded["problems"]
	speech_rules = loaded["speech"]
	tax_tiers = loaded["tax_tiers"]
	intel_copy = loaded["intel"]


func _refresh_data_if_changed() -> void:
	var mtime := FileAccess.get_modified_time(DATA_PATH)
	if mtime != 0 and mtime != _data_mtime:
		reload_data()
		print("game_data.json reloaded (%d problems, %d actions)." % [PROBLEMS.size(), ACTIONS.size()])


func ensure_run() -> void:
	if problem.is_empty():
		_reset_run()


func _reset_run() -> void:
	round_index = 0
	day_number = 1
	funds = START_FUNDS
	mood = START_MOOD
	days_left = SPEECH_DAYS
	problem = PROBLEMS[0]
	selected_country = -1
	evidence.clear()
	action = {}
	intel_lines.clear()
	last_result = {}
	last_taxes = {}
	taxes_round = -1
	rounds_survived = 0


func PlayGame(_problem_name: String = "Normal") -> int:
	_refresh_data_if_changed()
	_reset_run()
	change_scene(SCENES.briefing)
	return OK


func BackToMainMenu() -> void:
	change_scene(SCENES.menu)


func Retry() -> void:
	PlayGame("Normal")


func change_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)


func select_country(index: int) -> void:
	selected_country = index


func can_take_action(index: int) -> bool:
	if index < 0 or index >= ACTIONS.size():
		return false
	var entry: Dictionary = ACTIONS[index]
	return selected_country >= 0 and funds >= int(entry["funds"]) and days_left >= int(entry["days"])


func take_action(index: int) -> bool:
	if not can_take_action(index):
		return false
	var entry: Dictionary = ACTIONS[index]
	funds -= int(entry["funds"])
	days_left = maxi(days_left - int(entry["days"]), 0)
	action = entry.duplicate()
	action["index"] = index
	intel_lines = _build_intel(entry)
	return true


func _build_intel(entry: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var countries: Array = problem["countries"]
	var country: Dictionary = countries[clampi(selected_country, 0, countries.size() - 1)]
	var country_intel: Dictionary = country.get("intel", {})
	var copy := intel_copy.duplicate()
	copy.merge(entry.get("intel", {}), true)
	var action_intel: Dictionary = country_intel.get("actions", {}).get(str(entry.get("id", "")), {})
	copy.merge(action_intel, true)
	if bool(entry.get("reliable", true)):
		lines.append({"text": _fill(str(copy["source_line"]), {
			"country": str(country["name"]),
			"day": day_number,
		}), "is_true": false, "points": 0})
		var clue_text := str(problem["intel_clue"])
		var clue_true := true
		var clue_points := 0
		var country_clue: Dictionary = country_intel.get("clue", {})
		if not str(country_clue.get("text", "")).is_empty():
			clue_text = str(country_clue["text"])
			clue_true = bool(country_clue.get("is_true", false))
			clue_points = int(country_clue.get("points", 0))
		lines.append({"text": _fill(clue_text, {
			"country": str(country["name"]),
			"day": day_number,
		}), "is_true": clue_true, "points": clue_points})
		lines.append({"text": str(copy["reliable_caution_line"]), "is_true": false, "points": 0})
		lines.append({"text": str(copy["reliable_confirm_line"]), "is_true": false, "points": 0})
	else:
		lines.append({"text": str(copy["unreliable_panel_line"]), "is_true": false, "points": 0})
		var wrong: Dictionary = countries[(int(problem["culprit"]) + 1) % countries.size()]
		lines.append({"text": _fill(str(copy["unreliable_pundit_line"]), {
			"country": str(wrong["name"]),
		}), "is_true": false, "points": 0})
		lines.append({"text": str(copy["unreliable_note_line"]), "is_true": false, "points": 0})
	return lines


func _fill(template: String, values: Dictionary) -> String:
	var text := template
	for key in values:
		text = text.replace("{%s}" % key, str(values[key]))
	return text


func evidence_count_for(country: int) -> int:
	var count := 0
	for item in evidence:
		if int(item.get("country", -1)) == country:
			count += 1
	return count


func evidence_for(country: int) -> Array:
	var out: Array = []
	for item in evidence:
		if int(item.get("country", -1)) == country:
			out.append(item)
	return out


func remove_evidence(text: String) -> bool:
	for i in evidence.size():
		if str(evidence[i]["text"]) == text:
			evidence.remove_at(i)
			return true
	return false


func add_evidence(text: String, is_true: bool, country: int, points: int = 0) -> bool:
	for item in evidence:
		if str(item["text"]) == text:
			return false
	if evidence_count_for(country) >= EVIDENCE_MAX:
		return false
	evidence.append({"text": text, "is_true": is_true, "country": country, "points": points})
	return true


func give_speech(approach_name: String, country_index: int, mistake_index: int) -> Dictionary:
	var pts: Dictionary = problem.get("points", {})
	var approach_points := int(pts.get("approach", {}).get(approach_name, 0))
	var country_list: Array = pts.get("countries", [])
	var country_points := int(country_list[country_index]) if country_index >= 0 and country_index < country_list.size() else 0
	var mistake_list: Array = pts.get("mistakes", [])
	var mistake_points := int(mistake_list[mistake_index]) if mistake_index >= 0 and mistake_index < mistake_list.size() else 0
	var true_evidence := 0
	var evidence_points := 0
	for item in evidence:
		if bool(item["is_true"]) and int(item.get("country", -1)) == country_index:
			true_evidence += 1
			evidence_points += int(item.get("points", 0))
	var score := country_points + approach_points + mistake_points + evidence_points
	var approved := score >= int(speech_rules["approval_threshold"])
	var mood_before := mood
	var delta := _mood_delta_for(score)
	mood = clampi(mood + delta, MOOD_MIN, MOOD_MAX)
	last_result = {
		"score": score,
		"approved": approved,
		"delta": delta,
		"mood": mood,
		"mood_before": mood_before,
		"true_evidence": true_evidence,
		"breakdown": {
			"country": country_points,
			"approach": approach_points,
			"mistake": mistake_points,
			"evidence": evidence_points,
		},
	}
	return last_result


func _mood_delta_for(score: int) -> int:
	var delta := 0
	var best_min := -2147483648
	for entry in speech_rules.get("mood_deltas", []):
		var min_score := int(entry.get("min_score", 0))
		if score >= min_score and min_score > best_min:
			best_min = min_score
			delta = int(entry.get("delta", 0))
	return delta


func collect_taxes() -> Dictionary:
	if taxes_round == round_index:
		return last_taxes
	var tier := _tax_tier_for(mood)
	var willingness := str(tier.get("willingness", "Low"))
	var mood_before := int(last_result.get("mood_before", mood))
	var score := int(last_result.get("score", 0))
	var days_passed := maxi(SPEECH_DAYS - days_left, 1)
	var carried := funds
	var taxes := int(round(float(mood_before * 10 + score) * days_passed))
	funds = carried + taxes
	last_taxes = {
		"mood": mood,
		"willingness": willingness,
		"taxes": taxes,
		"carried": carried,
		"total": funds,
		"days_passed": days_passed,
	}
	taxes_round = round_index
	return last_taxes


func _tax_tier_for(current_mood: int) -> Dictionary:
	var best: Dictionary = {}
	for entry in tax_tiers:
		var min_mood := int(entry.get("min_mood", 0))
		if current_mood >= min_mood and (best.is_empty() or min_mood > int(best["min_mood"])):
			best = entry
	if best.is_empty() and not tax_tiers.is_empty():
		best = tax_tiers[tax_tiers.size() - 1]
	return best


func next_round() -> void:
	rounds_survived = round_index
	if mood <= MOOD_MIN:
		change_scene(SCENES.game_over)
		return
	_refresh_data_if_changed()
	round_index += 1
	day_number += SPEECH_DAYS
	days_left = SPEECH_DAYS
	evidence.clear()
	selected_country = -1
	action = {}
	intel_lines.clear()
	last_result = {}
	last_taxes = {}
	taxes_round = -1
	problem = PROBLEMS[round_index % PROBLEMS.size()]
	change_scene(SCENES.briefing)
