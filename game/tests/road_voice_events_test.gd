extends SceneTree
## Focused encounter checks. Manual sweep fixtures explicitly emit the existing
## measured-travel signal; the final cases use the car's real physics/input.
const ROAD_PROFILE: Script = preload('res://world/road/road_profile.gd')
var checks:int=0
var failures:int=0
var world:Node3D
var car:CharacterBody3D
var events:Node3D
var heard:Array[Dictionary]=[]
func _initialize()->void:
	call_deferred('_run')
func check(ok:bool,message:String)->void:
	checks+=1
	if not ok: failures+=1
	print(('PASS: ' if ok else 'FAIL: ')+message)
func heard_event(kind:StringName,actor_id:String)->void:
	heard.append({'kind':kind,'id':actor_id})
func step(before:Vector3,after:Vector3,physical:bool=true,speed:float=22.0,enabled:bool=true)->void:
	# Sweep fixture coordinates are relative to the road, including its descent.
	before.y+=ROAD_PROFILE.height_at(before.z)
	after.y+=ROAD_PROFILE.height_at(after.z)
	events.set('_last_car_position',before)
	events.set('_travel_since_check',0.0)
	car.global_position=after
	car.set('control_enabled',enabled)
	car.set('speed',speed)
	if physical: car.emit_signal('distance_advanced',Vector2(after.x-before.x,after.z-before.z).length())
	events.call('_physics_process',1.0/60.0)
func reset_passes()->void:
	heard.clear()
	events.set('exam_passes',0)
	for obstacle:StaticBody3D in events.get('obstacles'):
		obstacle.set_meta('passed',false)
		obstacle.set_meta('pass_armed',false)
		obstacle.set_meta('bypass_clear',false)
func _run()->void:
	world=Node3D.new()
	root.add_child(world)
	car=load('res://vehicles/car.tscn').instantiate()
	world.add_child(car)
	car.set_physics_process(false)
	events=load('res://missions/m01/road_events.gd').new()
	world.add_child(events)
	events.set_physics_process(false)
	events.call('configure',car)
	events.connect('encounter_completed',heard_event)
	var obstacles:Array=events.get('obstacles')
	for obstacle:StaticBody3D in obstacles:
		var x:float=3.8 if obstacle.position.x<0 else -3.8
		var z:float=obstacle.position.z
		step(Vector3(x,0.12,z+5),Vector3(x,0.12,z-4))
	check(events.get('exam_passes')==4 and heard.size()==4,'All four forward bypasses emit once')
	check(heard.map(func(e:Dictionary):return e.id)==['exam_01','exam_02','exam_03','exam_04'],'Exam IDs retain manifest names')
	var first_z:float=(obstacles[0] as StaticBody3D).position.z
	step(Vector3(3.8,0.12,first_z+5),Vector3(3.8,0.12,first_z-4))
	check(events.get('exam_passes')==4 and heard.size()==4,'Repeated crossings cannot repeat earned events')
	reset_passes()
	step(Vector3(3.8,0.12,first_z+5),Vector3(3.8,0.12,first_z-4),false)
	check(events.get('exam_passes')==0,'Teleport across an exam cannot earn a pass')
	step(Vector3(3.8,0.12,first_z-4),Vector3(3.8,0.12,first_z-5))
	check(events.get('exam_passes')==0,'Next physics frame after a recovery cannot award a skipped exam')
	reset_passes()
	step(Vector3(3.8,0.12,first_z+3),Vector3(3.8,0.12,first_z+2),false)
	step(Vector3(3.8,0.12,first_z+2),Vector3(3.8,0.12,first_z-3))
	check(events.get('exam_passes')==0,'Short recovery into the obstacle span invalidates its approach')
	reset_passes()
	step(Vector3(3.8,0.12,first_z+5),Vector3(3.8,0.12,first_z-4),true,-22.0)
	check(events.get('exam_passes')==0,'Reversing does not pass an exam')
	reset_passes()
	step(Vector3(3.8,0.12,first_z+5),Vector3(3.8,0.12,first_z-4),true,22.0,false)
	check(events.get('exam_passes')==0,'Disabled car cannot pass an exam')
	reset_passes()
	step(Vector3(3.8,0.12,first_z+8),Vector3(3.8,0.12,first_z-8))
	check(events.get('exam_passes')==1,'Long real swept travel preserves a low-FPS bypass')
	reset_passes()
	step(Vector3(0,0.12,first_z+5),Vector3(0,0.12,first_z-4))
	check(events.get('exam_passes')==0,'Sweeping through the obstacle is not a valid lateral bypass')
	reset_passes()
	obstacles[0].set_meta('hit',true)
	step(Vector3(3.8,0.12,first_z+5),Vector3(3.8,0.12,first_z-4))
	check(events.get('exam_passes')==1,'Earlier collision permits a later genuine bypass')
	reset_passes()
	step(Vector3(3.8,0.12,first_z+4),Vector3(3.8,0.12,first_z+1))
	check(events.get('exam_passes')==0,'Approach alone is not a completed pass')
	step(Vector3(3.8,0.12,first_z+1),Vector3(3.8,0.12,first_z-1))
	check(events.get('exam_passes')==0,'Center crossing waits for the car tail to clear')
	step(Vector3(3.8,0.12,first_z-1),Vector3(3.8,0.12,first_z-3))
	check(events.get('exam_passes')==1,'Complete rear clearance finishes a normal multi-frame bypass')
	reset_passes()
	var person:Node3D=events.get('pedestrians')[0]
	var ped_z:float=person.position.z
	person.position.x=0
	events.get('_pedestrian_data')[0].active=true
	step(Vector3(0,0.12,ped_z+4),Vector3(0,0.12,ped_z-4))
	check(events.get('pedestrian_hits')==1 and heard.size()==1 and heard[0].kind==&'pedestrian_hit' and heard[0].id==str(person.name),'Existing pedestrian hit emits its stable typed event')
	step(Vector3(0,0.12,ped_z+4),Vector3(0,0.12,ped_z-4))
	check(events.get('pedestrian_hits')==1 and heard.size()==1,'Pedestrian impact event remains once-only')
	heard.clear()
	var ball:Node3D=events.get('balls')[0]
	var ball_z:float=ball.position.z
	ball.position.x=0
	events.get('_ball_data')[0].active=true
	step(Vector3(0,0.12,ball_z+4),Vector3(0,0.12,ball_z-4))
	check(events.get('ball_hits')==1 and heard.size()==1 and heard[0].kind==&'ball_hit' and heard[0].id==str(ball.name),'Existing ball launch emits its stable typed event')
	step(Vector3(0,0.12,ball_z+4),Vector3(0,0.12,ball_z-4))
	check(events.get('ball_hits')==1 and heard.size()==1,'Ball impact event remains once-only')
	# Verify the same contract with actual move_and_slide travel, not only sweeps.
	reset_passes()
	# Use the actual graded connector instead of an unrelated flat test floor.
	var floor_world:Node3D=load('res://world/road/road.tscn').instantiate()
	world.add_child(floor_world)
	root.get_node('UI').call('show_hud')
	root.get_node('UI').call('block_gameplay_input',0)
	await process_frame
	car.set_physics_process(true)
	events.set_physics_process(true)
	for obstacle:StaticBody3D in obstacles:
		var x:float=3.8 if obstacle.position.x<0 else -3.8
		var before_count:int=int(events.get('exam_passes'))
		var approach_z:float=obstacle.position.z+15.0
		car.call('reset_to',Vector3(x,ROAD_PROFILE.height_at(approach_z)+0.12,approach_z))
		car.call('set_control_enabled',true)
		Input.action_press('move_forward')
		for frame:int in range(160):
			await physics_frame
		Input.action_release('move_forward')
		car.call('set_control_enabled',false)
		check(events.get('exam_passes')==before_count+1,'Actual vehicle physics passes '+str(obstacle.get_meta('encounter_id')))
	check(events.get('exam_passes')==4,'Actual physics/input earns exactly four exam passes')
	car.set_physics_process(false)
	events.set_physics_process(false)
	world.queue_free()
	await process_frame
	var voice:AudioStreamPlayer=root.get_node('UI').get('_meow') as AudioStreamPlayer
	if voice.has_method('stop_all'):
		voice.call('stop_all')
	else:
		voice.stop()
		voice.stream=null
	OS.delay_msec(75) # Flush the real mixer before the accelerated headless shutdown.
	print('ROAD VOICE EVENTS RESULT: %d checks, %d failures'%[checks,failures])
	root.get_node('SceneRouter').call('quit_game',0 if failures==0 else 1)
