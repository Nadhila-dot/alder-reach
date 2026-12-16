extends "res://scripts/sandbox/threat.gd"
# A false bell draws the listener toward a patch of cold ground.
var pulse:=0.
func arrive():
	lifetime=16.
	voice.stream=preload("res://assets/sound/haunts/bell.wav")
	voice.pitch_scale=.73
	voice.volume_db=-9.

func act(dt:float)->bool:
	pulse-=dt
	if pulse<=0.:
		if DisplayServer.get_name()!="headless":voice.play()
		pulse=4.
		voice.pitch_scale+=.06
	var distance:float=island.actor().distance_to(Vector2(position.x,position.z))
	island.chill=1.-smoothstep(3.,15.,distance)
	if distance<4.:
		island.hurt(16.)
		return true
	return distance>48.
