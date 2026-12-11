extends RefCounted
const PATH := "user://player_profile.cfg"
var wins := 0
var losses := 0
var xp := 0
var hits := 0
var top_speed := 0.0
var racket_kind := 0
var tension := 24
var shuttle_kind := 0
var outfit := 0
var match_target := 11
var ai_style := 0
func load_data() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	wins = maxi(0,int(c.get_value("career","wins",0)))
	losses = maxi(0,int(c.get_value("career","losses",0)))
	xp = maxi(0,int(c.get_value("career","xp",0)))
	hits = maxi(0,int(c.get_value("career","hits",0)))
	top_speed = maxf(0,float(c.get_value("career","top_speed",0.0)))
	racket_kind = clampi(int(c.get_value("equipment","racket",0)),0,2)
	tension = clampi(int(c.get_value("equipment","tension",24)),20,30)
	shuttle_kind = clampi(int(c.get_value("equipment","shuttle",0)),0,1)
	outfit = clampi(int(c.get_value("equipment","outfit",0)),0,2)
	match_target = 21 if int(c.get_value("settings","target",11)) == 21 else 11
	ai_style = clampi(int(c.get_value("settings","style",0)),0,2)
func save_data() -> void:
	var c := ConfigFile.new()
	c.set_value("career","wins",wins)
	c.set_value("career","losses",losses)
	c.set_value("career","xp",xp)
	c.set_value("career","hits",hits)
	c.set_value("career","top_speed",top_speed)
	c.set_value("equipment","racket",racket_kind)
	c.set_value("equipment","tension",tension)
	c.set_value("equipment","shuttle",shuttle_kind)
	c.set_value("equipment","outfit",outfit)
	c.set_value("settings","target",match_target)
	c.set_value("settings","style",ai_style)
	c.save(PATH)
func record_hit(speed: float) -> void:
	hits += 1
	top_speed = maxf(top_speed,speed)
func record_match(won: bool) -> void:
	if won:
		wins += 1
		xp += 100
	else:
		losses += 1
		xp += 25
	save_data()
