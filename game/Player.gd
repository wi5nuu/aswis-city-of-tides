extends CharacterBody3D

signal fired
signal melee(facing: Vector3)
signal pulse_hit(target: Object)

const Models = preload("res://pilot/PilotModels.gd")
const WALK_SPEED := 3.45
const RUN_SPEED := 6.9
const CLIP_SIZE := 8

var health := 100.0
var stamina := 100.0
var in_car := false
var speed_kmh := 0.0
var fuel := 85.0
var ammo := CLIP_SIZE
var first_person := false
var car: CharacterBody3D
var camera: Camera3D
var view_emitter: Node3D
var carried_emitter: Node3D
var sparring := false
var indoors := false
var swing_time := 0.0
var active := false
var _models := Models.new()
var _figure: Node3D
var _joints: Dictionary
var _auto: Dictionary
var _shape: CollisionShape3D
var _engine: AudioStreamPlayer3D
var _steps: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _pulse: AudioStreamPlayer3D
var _latch: AudioStreamPlayer3D
var _yaw := 0.0
var _pitch := .20
var _camera_idle := 0.0
var _phase := 0.0
var _last_step := 0
var _drive_speed := 0.0
var _steer := 0.0
var _travel := Vector3.ZERO
var _cooldown := 0.0
var _reload := 0.0
var _impact_clock := 0.0
var _camera_initialized := false
var _boarding := 0.0
var _board_from := Vector3.ZERO
var _board_target := Vector3.ZERO
var _boarding_enter := false
var _door_index := 0
var _wet_world: Node

func _ready() -> void:
	add_to_group("player")
	if "world" in get_parent():
		_wet_world = get_parent().get("world")
	floor_snap_length = .32
	floor_max_angle = deg_to_rad(49)
	collision_layer = 1
	collision_mask = 15
	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = 1.73
	_shape.shape = capsule
	_shape.position.y = .875
	add_child(_shape)
	_figure = _models.joint(self,Vector3.ZERO)
	_joints = _models.human(_figure)
	car = CharacterBody3D.new()
	car.name = "TernGT"
	add_child(car)
	car.top_level = true
	car.global_position = Vector3(1,1,5)
	car.floor_snap_length = .29
	car.collision_layer = 2
	car.collision_mask = 15
	var ch := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = Vector3(1.88,1.27,4.41)
	ch.shape = hull
	ch.position.y = .648
	car.add_child(ch)
	_auto = _models.car(car)
	camera = Camera3D.new()
	add_child(camera)
	camera.top_level = true
	camera.current = true
	view_emitter = _emitter(camera,Vector3(.19,-.16,-.43))
	carried_emitter = _emitter(_joints.elbows[1],Vector3(.015,-.245,-.055))
	carried_emitter.rotation.x = -.95
	camera.near = .09
	camera.fov = 64
	_engine = _sound(car,preload("res://pilot/motor.wav"),-14)
	var motor_loop := _engine.stream.duplicate() as AudioStreamWAV
	motor_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	motor_loop.loop_end = floori(motor_loop.get_length()*motor_loop.mix_rate)
	_engine.stream = motor_loop
	_horn = _sound(car,preload("res://pilot/horn.wav"),-7)
	_steps = _sound(self,preload("res://pilot/step.wav"),-12)
	_pulse = _sound(self,preload("res://pilot/pulse.wav"),-9)
	_latch = _sound(car,preload("res://pilot/latch.wav"),-10)
	_update_camera(1.0)

func _emitter(parent: Node3D, offset: Vector3) -> Node3D:
	var mount := _models.joint(parent,offset)
	var shell := _models.mat("354b55",.58,.34)
	var casing := _models.mat("242a2a",.12,.75)
	_models.box(mount,Vector3.ZERO,Vector3(.08,.09,.23),shell)
	_models.box(mount,Vector3(0,-.065,.048),Vector3(.057,.13,.071),casing).rotation.x = -.24
	_models.box(mount,Vector3(0,-.024,-.119),Vector3(.062,.055,.032),shell)
	_models.box(mount,Vector3(0,.053,-.084),Vector3(.021,.027,.032),casing)
	_models.box(mount,Vector3(0,.053,.084),Vector3(.071,.023,.03),casing)
	for z in [-.12,-.08,-.04]:
		_models.box(mount,Vector3(0,.017,z),Vector3(.084,.065,.013),_models.mat("59f5d9",.2,.3,1.7))
	return mount

func _sound(parent: Node3D, stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var audio := AudioStreamPlayer3D.new()
	audio.stream = stream
	audio.volume_db = db
	audio.max_distance = 55
	audio.attenuation_filter_cutoff_hz = 10000
	parent.add_child(audio)
	return audio

func set_active(enabled: bool) -> void:
	active = enabled
	if enabled: _cooldown = maxf(.15,_cooldown)
	if not is_node_ready():
		return
	if enabled and in_car:
		_engine.play()
	elif not enabled:
		_engine.stop()
		_horn.stop()
	_camera_initialized = false

func _unhandled_input(event: InputEvent) -> void:
	if active and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x*.0026
		_pitch = clampf(_pitch+event.relative.y*.0021,-.74,1.10)
		_camera_idle = 0.0

func _physics_process(dt: float) -> void:
	if not active:
		return
	_camera_idle += dt
	_cooldown = maxf(0.0,_cooldown-dt)
	_impact_clock = maxf(0.0,_impact_clock-dt)
	swing_time = maxf(0.0,swing_time-dt)
	if _reload > 0:
		_reload -= dt
		if _reload <= 0:
			ammo = CLIP_SIZE
	if Input.is_action_just_pressed("camera"):
		first_person = not first_person
		_camera_initialized = false
	if Input.is_action_just_pressed("vehicle") and _boarding <= 0:
		_try_board()
	if _boarding > 0:
		_boarding = maxf(0,_boarding-dt)
		var alpha := smoothstep(0,1,1-_boarding/.38)
		global_position = _board_from.lerp(_board_target,alpha)
		_figure.position.y = .12*sin(PI*alpha)
		_joints.chest.rotation.x = -.44*sin(PI*alpha)
		_joints.legs[_door_index].rotation.x = .77*sin(PI*alpha)
		_joints.shins[_door_index].rotation.x = -.95*sin(PI*alpha)
		_auto.doors[_door_index].rotation.y = (-1 if _door_index == 0 else 1)*.98*sin(PI*alpha)
		if _boarding <= 0:
			_finish_board()
	elif in_car:
		_drive(dt)
	else:
		_walk(dt)
		_park(dt)
	_update_camera(dt)
	if global_position.y < -6 or health <= 0:
		respawn()

func respawn() -> void:
	_boarding = 0
	_auto.doors[_door_index].rotation.y = 0
	in_car = false
	health = 100
	stamina = 100
	global_position = Vector3(4,1,8)
	velocity = Vector3.ZERO
	_shape.disabled = false
	_figure.position = Vector3.ZERO
	_engine.stop()
	if car.global_position.y < -5:
		car.global_position = Vector3(1,1,5)
		car.velocity = Vector3.ZERO
	_travel = Vector3.ZERO
	_drive_speed = 0
	speed_kmh = 0
	_camera_initialized = false
	_figure.visible = not first_person

func _walk(dt: float) -> void:
	var axis := Input.get_vector("left","right","forward","back")
	var direction := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,_yaw)
	var running := Input.is_action_pressed("sprint") and axis.length()>.1 and stamina>2 and not Input.is_action_pressed("aim")
	var target_speed := RUN_SPEED if running else WALK_SPEED
	if Input.is_action_pressed("aim"):
		target_speed *= .58
	stamina = clampf(stamina + (-15 if running else 12)*dt,0,100)
	velocity.x = move_toward(velocity.x,direction.x*target_speed,25*dt)
	velocity.z = move_toward(velocity.z,direction.z*target_speed,25*dt)
	if not is_on_floor():
		velocity.y = maxf(-50,velocity.y-21*dt)
	elif Input.is_action_just_pressed("jump") and stamina>8:
		velocity.y = 6.85
		stamina -= 8
	var before := velocity.y
	move_and_slide()
	if is_on_floor() and before < -13:
		health = maxf(0,health-(-before-12)*3.0)
	var flat_speed := Vector2(velocity.x,velocity.z).length()
	if Input.is_action_pressed("aim") or first_person:
		_figure.rotation.y = lerp_angle(_figure.rotation.y,_yaw,1-exp(-20*dt))
	elif direction.length_squared() > .01:
		_figure.rotation.y = lerp_angle(_figure.rotation.y,atan2(-direction.x,-direction.z),1-exp(-13*dt))
	_phase += dt*(2.3+flat_speed*1.94)
	var blend := clampf(flat_speed/4,0,1) if is_on_floor() else 0.0
	var stride := sin(_phase)*blend
	_joints.hips.position.y = .911+(.021*absf(cos(_phase))*blend)+.003*sin(Time.get_ticks_msec()*.002)
	_joints.chest.rotation = Vector3(-.075*blend,-.095*stride,.027*stride)
	for i in 2:
		var gait := stride*(1 if i==0 else -1)
		_joints.legs[i].rotation.x = -.70*gait+(.22 if not is_on_floor() else 0.0)
		_joints.shins[i].rotation.x = -.05-.77*maxf(0.0,-gait)-(.34 if not is_on_floor() else 0.0)
		_joints.arms[i].rotation.z = 0
		_joints.arms[i].rotation.x = .55*gait + (.95 if Input.is_action_pressed("aim") else 0.0)
		_joints.elbows[i].rotation.x = .20+.32*blend + (.48 if _reload>0 else 0.0)
	_figure.visible = not first_person
	var step := floori(_phase/PI)
	if step != _last_step and blend>.18:
		_steps.pitch_scale = randf_range(.85,1.12)
		_steps.play()
	_last_step = step
	carried_emitter.visible = not (sparring or indoors or swing_time>0)
	if swing_time>0 or is_guarding():
		_joints.arms[0].rotation.x = 1.14
		_joints.elbows[0].rotation.x = -.90
		_joints.arms[1].rotation.x = 1.14+sin(swing_time/.34*PI)*.65
		_joints.elbows[1].rotation.x = -.76+swing_time
	if indoors: return
	if Input.is_action_just_pressed("melee") or (sparring and Input.is_action_just_pressed("attack")):
		if swing_time<=0 and stamina>=8 and not is_guarding():
			stamina -= 8
			swing_time = .34
			_figure.rotation.y = _yaw
			melee.emit(-Vector3(sin(_yaw),0,cos(_yaw)))
		return
	if sparring: return
	if Input.is_action_just_pressed("reload") and ammo<CLIP_SIZE and _reload<=0:
		_reload = .85
		_latch.play()
	if Input.is_action_just_pressed("attack") and _cooldown<=0 and _reload<=0:
		if ammo>0:
			_fire_pulse()
		else:
			_reload = .85

func is_guarding() -> bool:
	return sparring and Input.is_action_pressed("aim")

func relocate(destination: Vector3, heading: float) -> void:
	global_position = destination
	velocity = Vector3.ZERO
	_yaw = heading
	_figure.rotation.y = heading
	_camera_initialized = false

func _park(dt: float) -> void:
	if car.is_on_floor() and car.velocity.length_squared()<.01:
		return
	car.velocity = Vector3(0,maxf(car.velocity.y-21*dt,-35),0)
	car.move_and_slide()

func can_enter_vehicle() -> bool:
	return not in_car and _boarding<=0 and global_position.distance_to(car.global_position)<=4.9

func _try_board() -> void:
	if not in_car and not can_enter_vehicle():
		return
	if in_car and absf(_drive_speed)>3:
		return
	var side := -1 if (global_position-car.global_position).dot(car.global_basis.x)<0 else 1
	if in_car:
		side = -1
		var origin := car.global_position+Vector3.UP
		var probe := PhysicsRayQueryParameters3D.create(origin,origin+car.global_basis.x*side*2.0,15,[car.get_rid(),get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(probe).is_empty():
			side = 1
			probe.to = origin+car.global_basis.x*side*2.0
			if not get_world_3d().direct_space_state.intersect_ray(probe).is_empty():
				return
	_boarding = .38
	_boarding_enter = not in_car
	_door_index = 0 if side < 0 else 1
	_board_from = global_position
	_board_target = car.to_global(Vector3(side*.35,.20,.0)) if _boarding_enter else car.to_global(Vector3(side*1.58,.16,.05))
	_shape.disabled = true
	_figure.visible = not first_person
	_figure.rotation.y = car.rotation.y
	velocity = Vector3.ZERO
	_drive_speed = 0
	_travel = Vector3.ZERO
	_latch.play()

func _finish_board() -> void:
	in_car = _boarding_enter
	_shape.disabled = in_car
	_figure.visible = not in_car and not first_person
	_figure.position = Vector3.ZERO
	if in_car:
		global_position = car.global_position
		_yaw = car.rotation.y
		_engine.play()
	else:
		_engine.stop()
	_drive_speed = 0
	speed_kmh = 0

func _pose_driver() -> void:
	_figure.visible = not first_person
	_figure.position = car.global_basis * Vector3(-.37,-.36,.15)
	_figure.rotation.y = car.rotation.y
	_joints.chest.rotation = Vector3(-.05,0,0)
	for i in 2:
		_joints.legs[i].rotation.x = 1.27
		_joints.shins[i].rotation.x = -1.54
		_joints.arms[i].rotation.x = .86
		_joints.elbows[i].rotation.x = .82
		if i == 0:
			_joints.arms[i].rotation.z = -.10 + _steer*.12
		else:
			_joints.arms[i].rotation.z = .10 + _steer*.12

func _drive(dt: float) -> void:
	_pose_driver()
	var throttle := Input.get_axis("back","forward")
	var steering := Input.get_axis("right","left")
	var handbrake := Input.is_action_pressed("jump")
	if fuel <= 0:
		throttle = 0
	var prev := _drive_speed
	if absf(throttle)>.1 and not handbrake:
		var braking := _drive_speed*throttle < -.1
		var power := 17.0 if braking else (7.7 if throttle>0 else 5.4)
		_drive_speed = clampf(_drive_speed+throttle*power*dt,-8.5,31.0)
	else:
		_drive_speed = move_toward(_drive_speed,0,(17.0 if handbrake else 2.5)*dt)
	_steer = move_toward(_steer,steering,dt*4)
	var turn := _steer * clampf(_drive_speed/7.2,-1,1) * (1.78 if handbrake else 1.16) / (1+.016*absf(_drive_speed))
	car.rotate_y(turn*dt)
	var forward := -car.global_basis.z
	var grip := 2.6 if handbrake else 8.4
	if is_instance_valid(_wet_world):
		var weather := str(_wet_world.get("weather_name")).to_lower()
		if "rain" in weather or "storm" in weather or "shower" in weather:
			grip *= .64
	_travel = _travel.lerp(forward*_drive_speed,1-exp(-dt*grip))
	car.velocity.x = _travel.x
	car.velocity.z = _travel.z
	car.velocity.y = -1.0 if car.is_on_floor() else maxf(-40,car.velocity.y-21*dt)
	car.move_and_slide()
	for i in car.get_slide_collision_count():
		var hit := car.get_slide_collision(i)
		if absf(hit.get_normal().y)<.65 and _travel.dot(hit.get_normal()) < -1.8:
			var severity := -_travel.dot(hit.get_normal())
			if severity>8 and _impact_clock<=0:
				health -= clampf((severity-7)*1.1,1,26)
				_impact_clock = .75
				_latch.play()
			_travel = _travel.slide(hit.get_normal())
			_drive_speed = _travel.dot(forward)*.65
			break
	global_position = car.global_position
	speed_kmh = absf(_drive_speed)*3.6
	fuel = maxf(0,fuel-dt*(.001+absf(throttle)*.017+speed_kmh*.00012))
	stamina = minf(100,stamina+8*dt)
	var brake_lamp: Material = _auto.lens_bright if handbrake or throttle*_drive_speed < -.2 else _auto.lens_dim
	for lens in _auto.brakes:
		if lens.material_override != brake_lamp:
			lens.material_override = brake_lamp
	_auto.body.rotation.z = lerpf(_auto.body.rotation.z,-turn*minf(.063,absf(_drive_speed)*.005),dt*8)
	_auto.body.rotation.x = lerpf(_auto.body.rotation.x,clampf((_drive_speed-prev)*.15,-.04,.04),dt*6)
	for i in 4:
		var wheel: Node3D = _auto.wheels[i]
		wheel.rotation.x -= _drive_speed*dt/.35
		if i<2:
			wheel.rotation.y = _steer*.36
	var engine_load := absf(throttle) if not handbrake else 0.0
	_engine.pitch_scale = lerpf(_engine.pitch_scale,.83+speed_kmh*.009+engine_load*.23,minf(dt*5,1))
	_engine.volume_db = lerpf(_engine.volume_db,-16+engine_load*8,minf(dt*4,1))
	if Input.is_action_just_pressed("horn"):
		_horn.play()
	if absf(_drive_speed)>2 and _camera_idle>1.25 and not first_person:
		_yaw = lerp_angle(_yaw,car.rotation.y,1-exp(-dt*2.2))
	if first_person and _camera_idle>1.25:
		_yaw = lerp_angle(_yaw,car.rotation.y,1-exp(-dt*2.6))

func _update_camera(dt: float) -> void:
	var focus := global_position + Vector3.UP*(1.51 if not in_car else 1.35)
	var backwards := Vector3(0,sin(_pitch),cos(_pitch)).rotated(Vector3.UP,_yaw)
	var desired: Vector3
	var target: Vector3
	view_emitter.visible = active and first_person and not in_car and not sparring and not indoors
	view_emitter.rotation.x = -.8 if _reload > 0 else maxf(0,_cooldown-.12)*.75
	var aiming := active and not in_car and Input.is_action_pressed("aim")
	if first_person:
		desired = focus
		if in_car:
			# Cowl view clears opaque coachwork while retaining the hood.
			desired = car.to_global(Vector3(-.31,1.41,-.91))
		target = desired-backwards*20
	else:
		var arm := 7.6 if in_car else (2.05 if aiming else 4.65)
		var shift := Vector3.RIGHT.rotated(Vector3.UP,_yaw) * (.52 if not in_car else 0.0)
		desired = focus+backwards*arm+shift
		var query := PhysicsRayQueryParameters3D.create(focus,desired,15,[get_rid(),car.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			desired = hit.position+(focus-hit.position).normalized()*.16
		target = focus+shift-backwards*(10 if aiming else .18)
	camera.global_position = desired if not _camera_initialized or first_person else camera.global_position.lerp(desired,1-exp(-dt*(16 if in_car else 22)))
	_camera_initialized = true
	if camera.global_position.distance_squared_to(target)>.001:
		camera.look_at(target,Vector3.UP)
	camera.fov = lerpf(camera.fov,49.0 if aiming else (66.0+minf(speed_kmh*.06,7) if in_car else 64.0),clampf(dt*8,0,1))

func _fire_pulse() -> void:
	ammo -= 1
	_cooldown = .30
	_pulse.play()
	var origin := camera.global_position
	var end := origin-camera.global_basis.z*41
	var ray := PhysicsRayQueryParameters3D.create(origin,end,15,[get_rid()])
	ray.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		end = hit.position
		var target: Object = hit.collider
		if target is Area3D: target = target.get_parent()
		pulse_hit.emit(target)
		if target.has_method("receive_pulse"):
			target.call("receive_pulse")
	if hit.is_empty() or not hit.collider.is_in_group("radio_target"): fired.emit()
	var start := global_position+Vector3.UP*1.22-_figure.global_basis.z*.37+_figure.global_basis.x*.22
	if start.distance_squared_to(end)<.01:
		return
	var flash := _models.rod(get_parent(),start,end,.013,_models.mat("72ffdd",.1,.26,2.8))
	var tween := flash.create_tween()
	tween.tween_interval(.075)
	tween.tween_callback(flash.queue_free)

func _xyz(value: Vector3) -> Array:
	return [value.x,value.y,value.z]

func _vec(value: Variant, fallback: Vector3) -> Vector3:
	if value is Array and value.size()==3:
		return Vector3(float(value[0]),float(value[1]),float(value[2]))
	return fallback

func get_snapshot() -> Dictionary:
	return {"position":_xyz(global_position),"car":_xyz(car.global_position),"angle":_figure.rotation.y,
		"car_angle":car.rotation.y,"yaw":_yaw,"pitch":_pitch,"in_car":in_car,"health":health,
		"stamina":stamina,"fuel":fuel,"ammo":ammo,"first_person":first_person}

func restore_snapshot(data: Dictionary) -> void:
	_boarding = 0
	_auto.doors[_door_index].rotation.y = 0
	_reload = 0
	_cooldown = 0
	_drive_speed = 0
	speed_kmh = 0
	_travel = Vector3.ZERO
	global_position = _vec(data.get("position"),Vector3(4,1,8))
	car.global_position = _vec(data.get("car"),Vector3(1,1,5))
	velocity = Vector3.ZERO
	car.velocity = Vector3.ZERO
	_figure.position = Vector3.ZERO
	_figure.rotation.y = float(data.get("angle",0))
	car.rotation.y = float(data.get("car_angle",0))
	_yaw = float(data.get("yaw",0))
	_pitch = clampf(float(data.get("pitch",.20)),-.74,1.10)
	in_car = bool(data.get("in_car",false))
	health = clampf(float(data.get("health",100)),1,100)
	stamina = clampf(float(data.get("stamina",100)),0,100)
	fuel = clampf(float(data.get("fuel",85)),0,100)
	ammo = clampi(int(data.get("ammo",CLIP_SIZE)),0,CLIP_SIZE)
	first_person = bool(data.get("first_person",false))
	_shape.disabled = in_car
	_figure.visible = not first_person and not in_car
	if in_car:
		global_position = car.global_position
	if active and in_car:
		_engine.play()
	else:
		_engine.stop()
	_camera_initialized = false
