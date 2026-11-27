extends Node3D
## Park challenge. Both characters agree to play tag, then spar until a round ends.
const Models = preload("res://pilot/PilotModels.gd")
const CENTER := Vector3(-30,.08,-42)
const CORNERS := [Vector3(-8,0,-5),Vector3(8,0,-5),Vector3(8,0,5),Vector3(-8,0,5)]
const PRIZE := 55
enum Stage { IDLE, CHASE, SPAR }

var stage := Stage.IDLE
var opponent := Node3D.new()
var opponent_health := 100
var rewarded := false
var entry_health := 100.0
var entry_stamina := 100.0
var round_time := 0.0
var telegraph := 0.0
var recovery := 0.0
var waypoint := 0
var pose := 0.0
var rig: Dictionary
var models := Models.new()

func _ready() -> void:
	add_child(opponent)
	rig = models.human(opponent,"345468","915c4c")
	models.box(self,CENTER+Vector3.DOWN*.07,Vector3(22,.10,15),models.mat("355f62"))
	for z in [-7.2,7.2]:
		models.box(self,CENTER+Vector3(0,.003,z),Vector3(21.5,.012,.10),models.mat("e6d2a5"))
	for x in [-10.7,10.7]:
		models.box(self,CENTER+Vector3(x,.003,0),Vector3(.10,.012,14.5),models.mat("e6d2a5"))
	var signboard := Label3D.new()
	signboard.text = "TEO  /  HARBOR SPARRING"
	signboard.font_size = 52
	signboard.outline_size = 9
	signboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	signboard.position.y = 2.5
	opponent.add_child(signboard)
	reset()

func reset() -> void:
	stage = Stage.IDLE
	opponent.position = CENTER
	opponent.rotation.y = PI
	opponent_health = 100
	round_time = 0
	recovery = 0
	telegraph = 0
	_pose(0,0)

func start(player) -> void:
	reset()
	entry_health = player.health
	entry_stamina = player.stamina
	player.stamina = 100
	stage = Stage.CHASE
	round_time = 40
	waypoint = 0

func finish(player) -> void:
	if stage != Stage.IDLE:
		player.health = entry_health
		player.stamina = entry_stamina
	reset()

func tick(dt: float, player) -> String:
	if stage == Stage.IDLE: return ""
	round_time -= dt
	var offset: Vector3 = player.position - CENTER
	if player.in_car or offset.length()>18 or round_time<=0:
		return "draw"
	var to_player: Vector3 = player.position-opponent.position
	to_player.y = 0
	var distance := to_player.length()
	if stage == Stage.CHASE:
		if distance<1.75:
			stage = Stage.SPAR
			round_time = 45
			recovery = 1.15
			return "tag"
		var goal: Vector3 = CENTER+CORNERS[waypoint]
		_walk(goal-opponent.position,4.2,dt)
		if opponent.position.distance_to(goal)<.20:
			waypoint = (waypoint+1)%CORNERS.size()
		return ""
	recovery = maxf(0,recovery-dt)
	if telegraph>0:
		telegraph = maxf(0,telegraph-dt)
		_pose(0,.40-telegraph)
		if telegraph==0:
			recovery = 1.0
			if distance<2.0:
				player.health = maxf(1.0,player.health-(4 if player.is_guarding() else 15))
				player.stamina = maxf(0,player.stamina-9)
				if player.health<=1: return "loss"
				return "blocked" if player.is_guarding() else "hit"
	elif distance>1.5:
		_walk(to_player,3.7,dt)
	else:
		_face(to_player,dt)
		_pose(0,0)
		if recovery==0: telegraph=.40
	return ""

func punch(player, facing: Vector3) -> bool:
	if stage != Stage.SPAR: return false
	var offset: Vector3 = opponent.position-player.position
	if absf(offset.y)>1.2: return false
	offset.y = 0
	if offset.length()>2.25 or offset.normalized().dot(facing)<.32: return false
	opponent_health = maxi(0,opponent_health-25)
	telegraph = 0
	recovery = .82
	return true

func target() -> Vector3:
	return opponent.position

func _walk(direction: Vector3, speed: float, dt: float) -> void:
	opponent.position += direction.limit_length(speed*dt)
	_face(direction,dt)
	pose += dt*speed*3.0
	_pose(sin(pose)*.64,0)

func _face(direction: Vector3, dt: float) -> void:
	if direction.length_squared()>.01:
		opponent.rotation.y = lerp_angle(opponent.rotation.y,atan2(-direction.x,-direction.z),minf(1,dt*16))

func _pose(stride: float, swing: float) -> void:
	rig.legs[0].rotation.x = stride
	rig.legs[1].rotation.x = -stride
	rig.arms[0].rotation.x = -stride if stage != Stage.SPAR else 1.05
	rig.arms[1].rotation.x = stride if stage != Stage.SPAR else 1.05+sin(swing*7.85)*.65
	rig.elbows[0].rotation.x = .62 if stage==Stage.SPAR else 0.0
	rig.elbows[1].rotation.x = .62 if stage==Stage.SPAR else 0.0

