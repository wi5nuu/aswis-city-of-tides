extends Node3D
## Arcade flight with a guided return to the same airfield.
const PARKING := Vector3(236,1.05,106)
var occupied := false
var active := false
var airborne := false
var speed := 0.0
var returning := false
var approach := 0
var yaw := 0.0
var pitch := 0.0
var bank := 0.0
var camera := Camera3D.new()
var airframe := Node3D.new()
var propeller := Node3D.new()
var models := preload("res://pilot/PilotModels.gd").new()
var motor := AudioStreamPlayer3D.new()

func _ready() -> void:
	add_child(airframe)
	airframe.add_child(propeller)
	propeller.position = Vector3(0,0,-3.1)
	var ivory := models.mat("efeadb",.28,.30)
	var teal := models.mat("208d90",.35,.28)
	var amber := models.mat("eabe73",.32,.33)
	var rubber := models.mat("242a2e")
	models.oval(airframe,Vector3.ZERO,Vector3(1.32,1.25,6.32),ivory)
	models.oval(airframe,Vector3(0,.46,-.48),Vector3(1.02,.94,2.12),models.mat("274650",.51,.19))
	models.box(airframe,Vector3(0,.04,-.15),Vector3(10.1,.15,1.47),teal)
	models.box(airframe,Vector3(0,.24,2.24),Vector3(3.5,.13,.92),teal)
	models.box(airframe,Vector3(0,.71,2.42),Vector3(.13,1.15,.89),amber)
	models.box(propeller,Vector3.ZERO,Vector3(.14,1.9,.08),rubber)
	for x in [-1,1]:
		models.oval(airframe,Vector3(x*.83,-.76,.22),Vector3(.21,.52,.52),rubber)
		models.box(airframe,Vector3(x*4.98,.045,-.14),Vector3(.19,.15,1.48),amber)
	models.oval(airframe,Vector3(0,-.73,-2.0),Vector3(.19,.51,.51),rubber)
	add_child(camera)
	camera.top_level = true
	camera.far = 1500
	add_child(motor)
	var sample: AudioStreamWAV = preload("res://pilot/motor.wav").duplicate()
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_end = roundi(sample.get_length()*sample.mix_rate)
	motor.stream = sample
	motor.volume_db = -16
	motor.max_distance = 38
	reset()

func reset() -> void:
	position = PARKING
	rotation = Vector3.ZERO
	yaw = 0
	pitch = 0
	bank = 0
	speed = 0
	occupied = false
	airborne = false
	returning = false
	set_active(false)

func board() -> void:
	occupied = true
	_update_camera(0)
	camera.make_current()

func set_active(enabled: bool) -> void:
	active = enabled and occupied
	if active and not motor.playing: motor.play()
	elif not active and motor.playing: motor.stop()

func tick(dt: float) -> void:
	if not active: return
	if returning:
		_return_step(dt)
	else:
		_fly(dt)
	airframe.rotation = Vector3(pitch,0,bank)
	rotation.y = yaw
	propeller.rotate_z(dt*(14+speed))
	motor.pitch_scale = .8+speed*.017
	_update_camera(dt)

func _fly(dt: float) -> void:
	var throttle := Input.get_axis("back","forward")
	speed = clampf(speed + (throttle*12.0 - (1.1 if throttle==0 else 0.0))*dt,16.0 if airborne else 0.0,56.0)
	var steer := Input.get_axis("right","left")
	var lift := Input.get_axis("sprint","jump")
	if not airborne:
		if speed>=18 and lift>0:
			airborne = true
			position.y += .06
		else:
			position.z = maxf(-102,position.z-speed*dt)
			if position.z<=-102:
				speed=0
				position=PARKING
			return
	if position.y<105: steer=0
	yaw += steer*.91*dt
	bank = lerpf(bank,-steer*.52,minf(dt*5,1))
	var climb := maxf(lift,.9) if position.y<110 else lift
	pitch = lerpf(pitch,climb*.26,minf(dt*4,1))
	var direction := -Vector3(sin(yaw),0,cos(yaw))
	position += (direction*speed + Vector3.UP*climb*13)*dt
	position.y = clampf(position.y,105 if position.y>=105 else PARKING.y+.05,145)
	if Vector2(position.x-75,position.z).length()>520:
		request_return()

func request_return() -> void:
	if airborne and not returning:
		returning = true
		approach = 0

func _return_step(dt: float) -> void:
	var goal := PARKING
	match approach:
		0: goal = Vector3(position.x,maxf(90,position.y),position.z)
		1: goal = Vector3(PARKING.x,maxf(90,position.y),252)
		2: goal = Vector3(PARKING.x,24,173)
		3: goal = Vector3(PARKING.x,PARKING.y,136)
	var delta := goal-position
	var flat := Vector2(delta.x,delta.z)
	if flat.length()>.1:
		yaw = lerp_angle(yaw,atan2(-delta.x,-delta.z),minf(dt*2,1))
	speed = move_toward(speed,[24,39,31,22,12][approach],dt*14)
	var travel_speed := 15.0 if approach==0 else speed
	position = position.move_toward(goal,dt*travel_speed)
	pitch = lerpf(pitch,clampf(delta.normalized().y*.21,-.25,.25),minf(dt*4,1))
	bank = move_toward(bank,0,dt)
	if position.distance_to(goal)<.08:
		if approach<4:
			approach += 1
		else:
			airborne = false
			returning = false
			speed = 0
			yaw = 0

func _update_camera(dt: float) -> void:
	var offset := Vector3(0,5,13).rotated(Vector3.UP,yaw)
	var desired := global_position+offset
	camera.global_position = desired if dt==0 else camera.global_position.lerp(desired,1-exp(-dt*7))
	camera.look_at(global_position+Vector3(0,1,-6).rotated(Vector3.UP,yaw))
