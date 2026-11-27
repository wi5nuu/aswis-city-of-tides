extends Node3D

const Contracts = preload("res://Contracts.gd")
const Save = preload("res://Save.gd")
var story = Contracts.new()
var saves = Save.new()
var world
var player
var ui
var patrol
var radio = preload("res://RadioJob.gd").new()
var speaker := ""
var plane := preload("res://Plane.gd").new()
var home := preload("res://Apartment.gd").new()
var ring := preload("res://Sparring.gd").new()
var marker := Node3D.new()
var mode := "menu"
var money := 75
var items := 1
var wanted := 0
var suspicion := 0.0
var custody := 0.0
var last_seen := Vector3.ZERO
var notice := ""
var notice_time := 0.0
var autosave := 0.0
var hud_timer := 0.0
var new_player := {}
var quality := 2
var soundscape
var test_mode := false
var elapsed := 0.0
var marker_label := Label3D.new()

func _ready() -> void:
	test_mode = "--qa" in OS.get_cmdline_user_args()
	if test_mode:
		get_tree().auto_accept_quit = false
		saves.folder = "user://qa/"
		DirAccess.make_dir_recursive_absolute(saves.folder)
	_install_actions()
	world = load("res://World.gd").new()
	add_child(world)
	player = load("res://Player.gd").new()
	player.position = Vector3(4,1,8)
	add_child(player)
	new_player = player.get_snapshot().duplicate(true)
	add_child(radio)
	add_child(plane)
	add_child(home)
	add_child(ring)
	player.melee.connect(_punch)
	player.pulse_hit.connect(_impact)
	player.fired.connect(_crime)
	_build_marker()
	patrol = load("res://Patrol.gd").new()
	add_child(patrol)
	soundscape = preload("res://Soundscape.gd").new()
	add_child(soundscape)
	ui = load("res://Interface.gd").new()
	ui.command.connect(_command)
	add_child(ui)
	_front()
	if test_mode:
		var qa = load("res://ReleaseCheck.gd").new()
		add_child(qa)
		qa.call_deferred("run",self)

func _install_actions() -> void:
	var keys := {"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"sprint":KEY_SHIFT,"jump":KEY_SPACE,"vehicle":KEY_F,"reload":KEY_R,"horn":KEY_H,"camera":KEY_V,"melee":KEY_Q,"interact":KEY_E,"map":KEY_M,"inventory":KEY_TAB,"pause":KEY_ESCAPE}
	for action in keys:
		if not InputMap.has_action(action): InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = keys[action]
		InputMap.action_add_event(action,ev)
	for action in ["attack","aim"]:
		if not InputMap.has_action(action): InputMap.add_action(action)
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT if action == "attack" else MOUSE_BUTTON_RIGHT
		InputMap.action_add_event(action,ev)

func _build_marker() -> void:
	add_child(marker)
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.42
	mesh.outer_radius = 1.49
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#80ffdb")
	mat.emission_enabled = true
	mat.emission = Color("#30ae8a")
	mesh.material = mat
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	marker.add_child(ring)
	marker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker_label.font_size = 34
	marker_label.pixel_size = 0.009
	marker_label.position.y = 2.8
	marker_label.modulate = Color("#aaffde")
	marker_label.outline_size = 6
	marker.add_child(marker_label)

func _front() -> void:
	mode = "menu"
	plane.set_active(false)
	player.set_active(false)
	world.set_process(true)
	marker.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_menu(not saves.latest().is_empty())

func _resume() -> void:
	mode = "game"
	player.set_active(not plane.occupied)
	plane.set_active(true)
	world.process_mode = Node.PROCESS_MODE_INHERIT
	world.set_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ui.show_game()
	_update_hud()

func _overlay(which: String) -> void:
	mode = which
	plane.set_active(false)
	player.set_active(false)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_hud()
	match mode:
		"pause": ui.show_pause(not saves.latest().is_empty())
		"map": ui.show_map()
		"inventory": ui.show_inventory()

func _command(action: String) -> void:
	if action.begins_with("quality:"):
		quality = clampi(action.get_slice(":",1).to_int(),0,3)
		world.set_quality(quality)
		return
	match action:
		"new":
			money = 75
			items = 1
			_clear_heat()
			story.reset()
			home.restore({})
			ring.reset()
			ring.rewarded = false
			player.indoors = false
			player.sparring = false
			plane.reset()
			player.camera.make_current()
			radio.restore(-1)
			player.restore_snapshot(new_player.duplicate(true))
			world.hour = 16.2
			autosave = 0
			_resume()
			_say("Mara Vale  ·  Harbor dispatch is waiting across the sidewalk.")
			_save()
		"continue","load":
			var data = saves.latest()
			if data.is_empty():
				_say("No readable harbor save was found.")
				return
			plane.reset()
			player.camera.make_current()
			player.restore_snapshot(data.player)
			home.restore(data.get("home",{}))
			player.indoors = home.inside
			ring.reset()
			ring.rewarded = bool(data.get("sparring_rewarded",false))
			player.sparring = false
			story.restore(data)
			radio.restore(data.get("relay_life",-1))
			money = data.money
			items = data.items
			world.hour = data.hour
			_clear_heat()
			wanted = data.get("wanted",0)
			suspicion = data.get("suspicion",0.0)
			last_seen = player.global_position
			_resume()
			_say("Shift restored.")
		"work_tip":
			_resume()
			_say(speaker+"  /  See Inez at Port Radio, south of dispatch. She pays for relay work.")
		"tip":
			_resume()
			_say(speaker+"  /  East Market sells rations on the east avenue. West Service will fill your tank.")
		"job":
			if mode != "talk" or speaker != "Inez": return
			_resume()
			if radio.life == 0:
				money += 120
				radio.restore(-1)
				_say("Inez  /  Signal clear. Your $120 is in.")
			else:
				if radio.life < 0: radio.restore(3)
				_say("Inez  /  Hit the orange drone above the north pier three times.")
			_save()
		"spar_start":
			if mode != "spar_offer": return
			ring.start(player)
			player.sparring = true
			_resume()
			_say("Catch Teo inside the court. Stay within the park.")
		"home_meal":
			if mode!="home_menu" or not home.inside or items<1: return
			items -= 1
			player.health = minf(100, player.health+35)
			player.stamina = 100
			_save()
			_resume()
			_say("Dinner at home  /  health and stamina restored.")
		"family_discuss":
			if mode!="home_menu" or not home.inside or home.family_status!=0: return
			home.family_status=1
			_save()
			ui.home_menu("partner",home.family_status,items,story.timer>0)
		"home_sleep","family_evening":
			if mode!="home_menu" or not home.inside or story.timer>0: return
			if action=="family_evening" and home.family_status!=1: return
			_rest(action=="family_evening")
		"resume": _resume()
		"save":
			var ok := _save()
			_resume()
			_say("Shift saved." if ok else "Save unavailable. Check disk space.")
		"eat":
			if items > 0:
				items -= 1
				player.health = minf(100,player.health + 30)
				_say("Ration consumed  ·  health restored")
				_save()
			else: _say("Pick up rations at East Market.")
			_update_hud()
		"menu":
			_save()
			world.process_mode = Node.PROCESS_MODE_INHERIT
			_front()
		"quit":
			if test_mode: return
			if mode != "menu": _save()
			get_tree().quit()

func _save() -> bool:
	var snapshot: Dictionary = player.get_snapshot()
	if ring.stage != ring.Stage.IDLE:
		snapshot.health = ring.entry_health
		snapshot.stamina = ring.entry_stamina
	return saves.write({"player":snapshot,"home":home.snapshot(),"sparring_rewarded":ring.rewarded,"money":money,"items":items,"hour":world.hour,
		"relay_life":radio.life,"job":story.job,"step":story.step,"timer":story.timer,"wanted":wanted,"suspicion":suspicion})

func _unhandled_input(event: InputEvent) -> void:
	if not ui or mode=="home_rest": return
	if event.is_action_pressed("pause"):
		if ui.consume_overlay_back(): return
		if mode == "game": _overlay("pause")
		elif mode != "menu": _resume()
		return
	for screen in ["map","inventory"]:
		if event.is_action_pressed(screen):
			if mode == screen: _resume()
			elif mode == "game": _overlay(screen)
			return
	if mode != "game": return
	if event.is_action_pressed("vehicle"):
		if plane.occupied:
			if plane.airborne or plane.speed>1:
				_say("Land and stop before leaving the plane.")
			else:
				player.global_position = plane.position + Vector3(-3,-.88,0)
				plane.reset()
				player.camera.make_current()
				player.set_active(true)
			return
		if not player.in_car and _near(plane.position,5):
			if wanted>0:
				_say("Clear the patrol alert before boarding.")
			else:
				player.set_active(false)
				plane.board()
				plane.set_active(true)
			return
	if event.is_action_pressed("interact"):
		if plane.occupied: plane.request_return()
		else: _interact()

func _near(pos: Vector3, radius: float) -> bool:
	var diff: Vector3 = player.global_position - pos
	return Vector2(diff.x,diff.z).length() <= radius

func _interact() -> void:
	if home.inside:
		_home_interact()
	elif not player.in_car and _near(home.ADDRESS,3):
		if wanted>0 or ring.stage!=ring.Stage.IDLE:
			_say("Finish the active chase before going home.")
			return
		_home_travel(true)
	elif not player.in_car and _near(ring.CENTER,3.5) and ring.stage==ring.Stage.IDLE:
		if wanted>0:
			_say("Teo will wait until the patrol leaves.")
			return
		_overlay("spar_offer")
		ui.sparring_offer(ring.rewarded)
	elif _near(radio.CONTACT,4):
		_talk("Inez")
	elif not story.finished() and _near(story.target(),7.5):
		var result: Dictionary = story.advance(player.in_car)
		money += int(result.get("reward",0))
		_say(result.note)
		_save()
	elif _near(Contracts.STORE,6):
		if money < 8: _say("Rations cost $8.")
		else:
			money -= 8
			items += 1
			_say("Market purchase  ·  one ration  ·  −$8")
			_save()
	elif _near(Contracts.FUEL,7):
		if not player.in_car: _say("Bring your coupe to the pump.")
		elif money < 15: _say("A tank refill costs $15.")
		elif player.fuel >= 99.9: _say("Tank is full.")
		else:
			money -= 15
			player.fuel = 100
			_say("Tank refilled  ·  −$15")
			_save()
	elif _near_pedestrian():
		_talk("Harbor local")

func _home_interact() -> void:
	var activity := home.activity(player.global_position)
	if activity=="leave":
		_home_travel(false)
	elif not activity.is_empty():
		_overlay("home_menu")
		ui.home_menu(activity,home.family_status,items,story.timer>0)

func _home_travel(entering: bool) -> void:
	home.inside = entering
	player.indoors = entering
	var destination := home.ENTRY if entering else home.ADDRESS+Vector3(-1.1,.09,0)
	player.relocate(destination,0.0 if entering else PI*.5)
	_save()
	_say("Anchor Lofts  /  Apartment 12B" if entering else "Tideglass Harbor")

func _rest(together: bool) -> void:
	mode = "home_rest"
	ui.nightfall(together)
	await get_tree().create_timer(1.2).timeout
	if together:
		home.family_status=2
		home.mornings=0
	else:
		var joined := home.rest()
		if joined: _say("Welcome home, Lio. The crib is ready beside the bed.")
	world.hour = 7.0
	player.health = 100
	player.stamina = 100
	_save()
	_resume()

func _punch(facing: Vector3) -> void:
	if ring.punch(player,facing) and ring.opponent_health==0:
		_finish_spar("win")

func _finish_spar(outcome: String) -> void:
	ring.finish(player)
	player.sparring = false
	match outcome:
		"win":
			if not ring.rewarded:
				ring.rewarded = true
				money += ring.PRIZE
				_say("Round won  /  Teo awarded $55.")
			else:
				_say("Round won  /  Well sparred.")
		"loss": _say("Teo wins this round. Ask him for a rematch.")
		_: _say("Practice ended. Return to the court to try again.")
	_save()

func _talk(name_text: String) -> void:
	speaker = name_text
	_overlay("talk")
	ui.conversation(speaker,radio.life)

func _impact(target: Object) -> void:
	if target == radio.drone and radio.life > 0:
		radio.restore(radio.life-1)
		_say("Relay offline. Report to Inez." if radio.life==0 else "Direct hit · %d charges left" % radio.life)
		_save()

func _near_pedestrian() -> bool:
	for walker in world.pedestrians:
		if walker.visible and _near(walker.global_position,3.5): return true
	return false

func _crime() -> void:
	if mode != "game": return
	var witnessed := false
	for walker in world.pedestrians:
		if walker.visible and _near(walker.global_position,28):
			witnessed = true
			walker.flee_from(player.global_position)
	if witnessed or _near(patrol.global_position,38):
		wanted = mini(wanted+1,5)
		suspicion = 24 + 4*wanted
		last_seen = player.global_position
		_say("Harbor patrol  /  Pulse discharge reported")

func _clear_heat() -> void:
	wanted = 0
	suspicion = 0
	custody = 0
	if patrol: patrol.reset_patrol()

func _process(delta: float) -> void:
	if mode != "game" or not player: return
	elapsed += delta
	plane.tick(delta)
	radio.tick(delta)
	if ring.stage!=ring.Stage.IDLE:
		var outcome := ring.tick(delta,player)
		match outcome:
			"tag": _say("Caught him. Use a punch or guard against Teo’s counter.")
			"blocked": _say("Guard absorbed most of the hit.")
			"hit": _say("Teo landed a hit.")
			"draw","loss": _finish_spar(outcome)
	notice_time -= delta
	autosave += delta
	if autosave > 35:
		autosave = 0
		_save()
	if story.timer > 0:
		story.timer -= delta
		if story.timer <= 0:
			story.timer = 0
			story.step = -1
			_say("Cold box expired. Dispatch can issue a fresh run.")
	if wanted > 0:
		var seen: bool = patrol.can_see(player.global_position)
		if seen: last_seen = player.global_position
		else: suspicion -= delta
		if suspicion <= 0:
			_clear_heat()
			_say("Dispatch  /  Search called off.")
		if _near(patrol.global_position,7):
			custody += delta
			if custody >= 3.0:
				_clear_heat()
				money = maxi(0,money-25)
				player.restore_snapshot(new_player.duplicate(true))
				_say("Released at dispatch  ·  $25 citation")
		else: custody = maxf(0,custody-delta)
	patrol.tick(delta,wanted,last_seen)
	marker.visible = not home.inside and (ring.stage!=ring.Stage.IDLE or radio.life >= 0 or not story.finished())
	marker.position = _destination() + Vector3.UP*0.24
	marker_label.position.y = 2.65 + sin(elapsed*2)*0.12
	marker_label.text = "◆   TEO" if ring.stage!=ring.Stage.IDLE else "◆   RELAY" if radio.life>0 else "◆   INEZ" if radio.life==0 else "◆   DISPATCH" if story.step < 0 else "◆   OBJECTIVE"
	hud_timer -= delta
	if hud_timer <= 0:
		hud_timer = 0.09
		soundscape.update_mix(player.global_position, patrol.global_position, world.weather_name, wanted)
		_update_hud()

func _destination() -> Vector3:
	if ring.stage!=ring.Stage.IDLE: return ring.target()
	if radio.life > 0: return radio.drone.position
	if radio.life == 0: return radio.CONTACT
	return story.target()

func _say(message: String) -> void:
	notice = message
	notice_time = 5.5

func _key(action: String) -> String:
	var events := InputMap.action_get_events(action)
	return events[0].as_text().replace(" (Physical)","") if not events.is_empty() else "?"

func _update_hud() -> void:
	var hint := ""
	if plane.occupied:
		if plane.returning: hint = "Guided landing in progress"
		elif plane.airborne: hint = "%s / %s climb / descend  ·  %s land" % [_key("jump"),_key("sprint"),_key("interact")]
		else: hint = "%s accelerate  ·  hold %s to take off  ·  %s exit" % [_key("forward"),_key("jump"),_key("vehicle")]
	elif home.inside:
		var activity := home.activity(player.global_position)
		var labels := {"leave":"Go outside","partner":"Talk to Elena","bed":"Rest","dining":"Eat at home","child":"Check on Lio"}
		if labels.has(activity): hint = "%s  ·  %s" % [_key("interact"),labels[activity]]
	elif ring.stage==ring.Stage.CHASE: hint = "Catch Teo  ·  %ds" % ceili(ring.round_time)
	elif ring.stage==ring.Stage.SPAR: hint = "%s punch  ·  %s guard  ·  Teo %d HP" % [_key("melee"),_key("aim"),ring.opponent_health]
	elif not player.in_car and _near(home.ADDRESS,3): hint = "%s  ·  Enter apartment" % _key("interact")
	elif not player.in_car and _near(ring.CENTER,3.5): hint = "%s  ·  Talk to Teo" % _key("interact")
	elif not player.in_car and _near(plane.position,5): hint = "%s  ·  Board aircraft" % _key("vehicle")
	elif _near(radio.CONTACT,4): hint = "%s  ·  Talk to Inez" % _key("interact")
	elif not story.finished() and _near(story.target(),7.5): hint = "%s  ·  %s" % [_key("interact"),"Meet dispatch" if story.step < 0 else "Handle objective"]
	elif _near(Contracts.STORE,6): hint = "%s  ·  Buy ration  $8" % _key("interact")
	elif _near(Contracts.FUEL,7): hint = "%s  ·  Refuel  $15" % _key("interact")
	elif _near_pedestrian(): hint = "%s  ·  Speak" % _key("interact")
	if hint.is_empty() and player.in_car: hint = "%s  ·  Leave coupe" % _key("vehicle")
	elif hint.is_empty() and player.has_method("can_enter_vehicle") and player.can_enter_vehicle(): hint = "%s  ·  Drive coupe" % _key("vehicle")
	if custody > 0: hint = "PATROL  ·  Detaining"
	var cam := get_viewport().get_camera_3d()
	ui.update_hud({"health":player.health,"stamina":player.stamina,"speed":player.speed_kmh,"fuel":player.fuel,"in_car":player.in_car,
		"unarmed":home.inside or player.sparring,"ammo":player.ammo,"money":money,"items":items,"wanted":wanted,"hour":world.hour,"weather":world.weather_name,
		"objective":_objective_text(),"hint":hint,"flight":plane.occupied,"airspeed":plane.speed*3.6,"altitude":maxf(0.0,plane.position.y-plane.PARKING.y),"pos":home.ADDRESS if home.inside else plane.position if plane.occupied else player.global_position,"target":_destination(),"mission":"Anchor Lofts" if home.inside else "Harbor Sparring" if ring.stage!=ring.Stage.IDLE else "Dead Air" if radio.life>=0 else story.title(),
		"notice":notice if notice_time > 0 else "","heading":cam.global_rotation.y if cam else 0.0})

func _objective_text() -> String:
	if home.inside: return "Eat at the table, rest, or spend time with Elena"
	if ring.stage==ring.Stage.CHASE: return "Catch Teo in the park"
	if ring.stage==ring.Stage.SPAR: return "Finish the sparring round"
	return radio.objective() if radio.life>=0 else story.objective()
