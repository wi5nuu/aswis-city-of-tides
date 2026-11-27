extends Node3D
var rain: AudioStreamPlayer3D
var street: AudioStreamPlayer3D
var siren: AudioStreamPlayer3D
var surf: AudioStreamPlayer3D
func _loop(file: String, pos: Vector3, db: float, reach: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	var sample: AudioStreamWAV = load("res://ambience/"+file+".wav").duplicate()
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_end = roundi(sample.get_length()*sample.mix_rate)
	source.stream = sample
	source.unit_size = 12
	source.max_distance = reach
	source.volume_db = db
	add_child(source)
	source.position = pos
	source.play()
	return source
func _ready() -> void:
	surf = _loop("surf",Vector3(0,1,-135),-8,220)
	street = _loop("district",Vector3(8,4,8),-12,300)
	rain = _loop("rain",Vector3.ZERO,-80,120)
	siren = _loop("dispatch",Vector3.ZERO,-80,110)
func update_mix(pos: Vector3, patrol_pos: Vector3, weather: String, heat: int) -> void:
	rain.position = pos+Vector3.UP*3
	rain.volume_db = -17 if "rain" in weather.to_lower() or "storm" in weather.to_lower() else -80
	siren.position = patrol_pos
	siren.volume_db = -12 if heat>0 else -80
