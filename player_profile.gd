extends RefCounted
const Rules = preload("res://game_rules.gd")
const PATH := "user://player_profile.cfg"
var shot_counts := PackedInt32Array([0,0,0,0,0,0,0,0])
var shot_peaks := PackedFloat32Array([0,0,0,0,0,0,0,0])
var match_winners := PackedInt32Array([0,0,0,0,0,0,0,0])
var net_errors := PackedInt32Array([0,0,0,0,0,0,0,0])
var out_errors := PackedInt32Array([0,0,0,0,0,0,0,0])
var landing_counts := PackedInt32Array([0,0,0,0,0,0])
var drill_bests := PackedInt32Array([-1,-1,-1])
var scored_rallies := 0
var rally_strokes := 0
var longest_scored_rally := 0
var career_victories := 0
var titles := 0
var wins := 0
var losses := 0
var xp := 0
var hits := 0
var top_speed := 0.0
var racket_kind := 0
var tension := 24
var shuttle_kind := 0
var outfit := 0
var best_of_three := false
var match_target := 11
var win_by_two := true
var difficulty := 0
var ai_style := 0
var vibration_enabled := true
var recovery_assist := false
var first_person := false
# Derive attributes from lifetime match XP, including existing saves.
var athlete_level: int:
	get:
		return 1+clampi(floori(xp/100.0),0,9)

var movement_bonus: float:
	get:
		return (athlete_level-1)*0.06

var recovery_rate: float:
	get:
		return 8.0+(athlete_level-1)*0.25

func load_data(path: String = PATH) -> void:
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return
	for i in range(shot_counts.size()):
		match_winners[i] = maxi(0,int(c.get_value("match_winners",str(i),0)))
		net_errors[i] = maxi(0,int(c.get_value("net_errors",str(i),0)))
		out_errors[i] = maxi(0,int(c.get_value("out_errors",str(i),0)))
		shot_counts[i] = maxi(0,int(c.get_value("shot_counts",str(i),0)))
		shot_peaks[i] = maxf(0,float(c.get_value("shot_peaks",str(i),0.0)))
	for zone in range(landing_counts.size()):
		landing_counts[zone] = maxi(0,int(c.get_value("landing_counts",str(zone),0)))
	for stroke in range(drill_bests.size()):
		drill_bests[stroke] = clampi(int(c.get_value("drill_bests",str(stroke),-1)),-1,20)
	scored_rallies = maxi(0,int(c.get_value("rallies","count",0)))
	rally_strokes = maxi(0,int(c.get_value("rallies","strokes",0)))
	longest_scored_rally = maxi(0,int(c.get_value("rallies","longest",0)))
	career_victories = maxi(0,int(c.get_value("career","career_victories",0)))
	titles = maxi(0,int(c.get_value("career","titles",0)))
	wins = maxi(0,int(c.get_value("career","wins",0)))
	losses = maxi(0,int(c.get_value("career","losses",0)))
	xp = maxi(0,int(c.get_value("career","xp",0)))
	hits = maxi(0,int(c.get_value("career","hits",0)))
	top_speed = maxf(0,float(c.get_value("career","top_speed",0.0)))
	racket_kind = clampi(int(c.get_value("equipment","racket",0)),0,2)
	tension = clampi(int(c.get_value("equipment","tension",24)),20,30)
	shuttle_kind = clampi(int(c.get_value("equipment","shuttle",0)),0,1)
	outfit = clampi(int(c.get_value("equipment","outfit",0)),0,2)
	best_of_three = c.get_value("settings","best_of_three",false) == true
	match_target = 21 if int(c.get_value("settings","target",11)) == 21 else 11
	win_by_two = c.get_value("settings","win_by_two",true) != false
	recovery_assist = c.get_value("settings","recovery_assist",false) == true
	first_person = c.get_value("settings","first_person",false) == true
	vibration_enabled = c.get_value("settings","vibration",true) != false
	difficulty = clampi(int(c.get_value("settings","difficulty",0)),0,2)
	ai_style = clampi(int(c.get_value("settings","style",0)),0,Rules.STYLES.size()-1)
func save_data(path: String = PATH) -> Error:
	var c := ConfigFile.new()
	for i in range(shot_counts.size()):
		c.set_value("match_winners",str(i),match_winners[i])
		c.set_value("net_errors",str(i),net_errors[i])
		c.set_value("out_errors",str(i),out_errors[i])
		c.set_value("shot_counts",str(i),shot_counts[i])
		c.set_value("shot_peaks",str(i),shot_peaks[i])
	for zone in range(landing_counts.size()):
		c.set_value("landing_counts",str(zone),landing_counts[zone])
	for stroke in range(drill_bests.size()):
		c.set_value("drill_bests",str(stroke),drill_bests[stroke])
	c.set_value("rallies","count",scored_rallies)
	c.set_value("rallies","strokes",rally_strokes)
	c.set_value("rallies","longest",longest_scored_rally)
	c.set_value("career","career_victories",career_victories)
	c.set_value("career","titles",titles)
	c.set_value("career","wins",wins)
	c.set_value("career","losses",losses)
	c.set_value("career","xp",xp)
	c.set_value("career","hits",hits)
	c.set_value("career","top_speed",top_speed)
	c.set_value("equipment","racket",racket_kind)
	c.set_value("equipment","tension",tension)
	c.set_value("equipment","shuttle",shuttle_kind)
	c.set_value("equipment","outfit",outfit)
	c.set_value("settings","best_of_three",best_of_three)
	c.set_value("settings","target",match_target)
	c.set_value("settings","win_by_two",win_by_two)
	c.set_value("settings","difficulty",difficulty)
	c.set_value("settings","style",ai_style)
	c.set_value("settings","recovery_assist",recovery_assist)
	c.set_value("settings","first_person",first_person)
	c.set_value("settings","vibration",vibration_enabled)
	var pending := path+".tmp"
	var file := FileAccess.open(pending,FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(c.encode_to_text())
	file.flush()
	var error := file.get_error()
	file.close()
	if not written or error != OK:
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(pending,path)

func record_hit(speed: float, kind: int) -> void:
	shot_counts[kind] += 1
	shot_peaks[kind] = maxf(shot_peaks[kind],speed)
	hits += 1
	top_speed = maxf(top_speed,speed)
func record_match(won: bool, final_round: bool = false) -> void:
	if won and final_round:
		titles += 1
	if won:
		wins += 1
		xp += 100
	else:
		losses += 1
		xp += 25
	save_data()
