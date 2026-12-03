extends Node

const START_MOOD := 60
const START_FUNDS := 10000
const SPEECH_DAYS := 7
const EVIDENCE_MAX := 3
const TAX_BASE := 6000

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

const APPROACHES := ["Blame", "Point out", "Defend"]

const ACTIONS := [
	{"title": "Intelligence operation", "funds": 4000, "days": 3, "reliability": "++++-", "reliable": true},
	{"title": "Expert advice", "funds": 2000, "days": 1, "reliability": "+++", "reliable": true},
	{"title": "Confident advice", "funds": 500, "days": 1, "reliability": "---", "reliable": false},
	{"title": "Social media", "funds": 2000, "days": 1, "reliability": "++++", "reliable": true},
]

const PROBLEMS := [
	{
		"title": "The Border Incident",
		"memo": "A fishing boat was fired on in the bay before dawn. Two countries blame each other, and the morning papers already have photographs.",
		"culprit": 1,
		"approach": "Point out",
		"mistake": 0,
		"mistakes": ["They forged the patrol log", "They apologized too late"],
		"intel_clue": "A duty officer's log places Country B's patrol boats in the bay at 04:10, forty minutes before the shooting.",
		"countries": [
			{
				"name": "Country A",
				"dossier": "Coastal neighbour. Its fishing fleet had the most to lose that night, and its coast guard is small.",
				"facts": [
					{"text": "Country A's harbour log shows its boats stayed in port that night.", "is_true": false},
					{"text": "Country A's radio traffic is calm until 06:00, two hours after the shooting.", "is_true": false},
					{"text": "Country A has asked for an independent inquiry.", "is_true": false},
				],
			},
			{
				"name": "Country B",
				"dossier": "Its patrol boats control the bay. Its minister gave three different accounts before lunch.",
				"facts": [
					{"text": "Country B's patrol log is dated twice, in two different inks.", "is_true": true},
					{"text": "A fisherman photographed B's boats inside the exclusion zone at dawn.", "is_true": true},
					{"text": "Country B repainted its patrol numbers last week.", "is_true": false},
				],
			},
			{
				"name": "Country C",
				"dossier": "Landlocked. Sells weapons to both sides and denies it in writing.",
				"facts": [
					{"text": "Country C's export licence lists forty patrol rifles for the bay.", "is_true": false},
					{"text": "Country C's broker flew out on the morning of the incident.", "is_true": false},
					{"text": "Country C offered to mediate the dispute.", "is_true": false},
				],
			},
		],
	},
	{
		"title": "The Grain Shortage",
		"memo": "The northern granaries are empty and the capital has four days of bread. A convoy of aid never reached the border.",
		"culprit": 2,
		"approach": "Blame",
		"mistake": 0,
		"mistakes": ["They sold the aid convoy", "They lost the paperwork"],
		"intel_clue": "The bill of lading was signed by Country C's broker, then sold a second time at a private auction.",
		"countries": [
			{
				"name": "Country A",
				"dossier": "The convoy crossed its territory. Its drivers were paid in cash and refuse to talk.",
				"facts": [
					{"text": "A's drivers photographed the convoy crossing the border intact.", "is_true": false},
					{"text": "A's highway receipts are stamped at every toll booth.", "is_true": false},
					{"text": "A's border office is understaffed this month.", "is_true": false},
				],
			},
			{
				"name": "Country B",
				"dossier": "Its warehouses were the last stop on the manifest, and its night guard was sent home early.",
				"facts": [
					{"text": "B's customs stamp is missing from the manifest.", "is_true": false},
					{"text": "B's warehouse receipts match every crate on the list.", "is_true": false},
					{"text": "B's night guard was paid double for that shift.", "is_true": false},
				],
			},
			{
				"name": "Country C",
				"dossier": "Its broker arranged the shipment and the insurance, then left the country.",
				"facts": [
					{"text": "Country C's broker sold the same convoy twice, to two buyers.", "is_true": true},
					{"text": "Country C's port log shows the ship left empty.", "is_true": true},
					{"text": "Country C denies owning the brokerage.", "is_true": false},
				],
			},
		],
	},
	{
		"title": "The Leaked Cable",
		"memo": "A secret cable is on every front page. The press says it came from your embassy, and the streets are demanding a resignation.",
		"culprit": 0,
		"approach": "Point out",
		"mistake": 0,
		"mistakes": ["They leaked it themselves", "They blamed the press"],
		"intel_clue": "The cable's tracking number was opened from Country A's foreign ministry, not from the newsroom.",
		"countries": [
			{
				"name": "Country A",
				"dossier": "Its foreign ministry denies everything. Its night clerk booked a flight the same evening.",
				"facts": [
					{"text": "The cable's access log shows an open from A's foreign ministry at 22:14.", "is_true": true},
					{"text": "The ministry's night clerk booked a flight that same evening.", "is_true": true},
					{"text": "The embassy shredder ran for six minutes.", "is_true": false},
				],
			},
			{
				"name": "Country B",
				"dossier": "Its press attaché hosted the journalist for dinner, and its archive holds the same cable, unopened.",
				"facts": [
					{"text": "B's press attaché hosted the journalist for dinner.", "is_true": false},
					{"text": "B's archive holds the same cable, still sealed.", "is_true": false},
					{"text": "B's parliament asked for the file.", "is_true": false},
				],
			},
			{
				"name": "Country C",
				"dossier": "Its newspaper printed the cable first, and its editor refuses to name the source.",
				"facts": [
					{"text": "C's intelligence service has a copy.", "is_true": false},
					{"text": "C's newspaper printed the cable first.", "is_true": false},
					{"text": "C's editor refuses to name the source.", "is_true": false},
				],
			},
		],
	},
]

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
	var data: Dictionary = ACTIONS[index]
	return funds >= int(data["funds"]) and days_left >= int(data["days"])


func take_action(index: int) -> bool:
	if not can_take_action(index):
		return false
	var data: Dictionary = ACTIONS[index]
	funds -= int(data["funds"])
	days_left = maxi(days_left - int(data["days"]), 0)
	action = data.duplicate()
	action["index"] = index
	intel_lines = _build_intel(data)
	return true


func _build_intel(data: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var country: Dictionary = problem["countries"][selected_country]
	if bool(data["reliable"]):
		lines.append({"text": "Source: %s desk, day %d." % [country["name"], day_number], "is_true": false})
		lines.append({"text": problem["intel_clue"], "is_true": true})
		lines.append({"text": "Analysts caution that the file is still thin.", "is_true": false})
		lines.append({"text": "A second source corroborates the first report.", "is_true": false})
	else:
		lines.append({"text": "A television panel spent an hour on the crisis.", "is_true": false})
		var wrong: Dictionary = problem["countries"][(int(problem["culprit"]) + 1) % 3]
		lines.append({"text": "The pundit insists %s is behind everything." % wrong["name"], "is_true": false})
		lines.append({"text": "No documents were shown. The host called it a certainty.", "is_true": false})
	return lines


func add_evidence(text: String, is_true: bool, country: int) -> bool:
	if evidence.size() >= EVIDENCE_MAX:
		return false
	for item in evidence:
		if str(item["text"]) == text:
			return false
	evidence.append({"text": text, "is_true": is_true, "country": country})
	return true


func give_speech(approach_name: String, country_index: int, mistake_index: int) -> Dictionary:
	var true_evidence := 0
	for item in evidence:
		if bool(item["is_true"]):
			true_evidence += 1
	var score := 0
	if country_index == int(problem["culprit"]):
		score += 40
	if approach_name == str(problem["approach"]):
		score += 30
	if mistake_index == int(problem["mistake"]):
		score += 10
	score += mini(true_evidence, 2) * 10
	var approved := score >= 60
	var delta := 0
	if score >= 80:
		delta = 12
	elif approved:
		delta = 6
	elif score >= 40:
		delta = -10
	else:
		delta = -16
	mood = clampi(mood + delta, 0, 100)
	last_result = {
		"score": score,
		"approved": approved,
		"delta": delta,
		"mood": mood,
		"true_evidence": true_evidence,
	}
	return last_result


func collect_taxes() -> Dictionary:
	if taxes_round == round_index:
		return last_taxes
	var willingness := "Low"
	var rate := 0.15
	if mood >= 70:
		willingness = "High"
		rate = 0.6
	elif mood >= 40:
		willingness = "Medium"
		rate = 0.35
	var carried := funds
	var taxes := int(round(float(TAX_BASE) * rate))
	funds = carried + taxes
	last_taxes = {
		"mood": mood,
		"willingness": willingness,
		"taxes": taxes,
		"carried": carried,
		"total": funds,
		"rate": rate,
	}
	taxes_round = round_index
	return last_taxes


func next_round() -> void:
	rounds_survived = round_index
	if mood <= 0:
		change_scene(SCENES.game_over)
		return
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
