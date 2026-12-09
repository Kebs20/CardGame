extends Node3D

const ENAMEL = preload("res://Game/Dice/enamel.gdshader")
const CONTACT = preload("res://Game/Dice/contact.gdshader")
const READOUT = preload("res://Game/Dice/dice_readout.gd")
const NUMERAL_FONT = preload("res://Game/Dice/Fonts/DungeonFont.ttf")
const COLORS := [Color("bd493b"),Color("267d9a")]
const MOTION=preload("res://Game/Dice/dice_motion.gd")
const HELD_SPIN_LIMIT := 38.0
const HELD_SPIN_DRAG := 1.05
var face_data:Dictionary={}
var scenes:Dictionary={}
var dice:Array[Dictionary]=[]
var active:=false
var landed:=false
var started:int=0
var duration:=1.12
var result:Dictionary={}
var camera:Camera3D
var readout:Control
var terrain:Node3D
var last_bounce:=-1
var warm_view:SubViewport
var awaiting_throw:=false
var holding:=false
var manual_side:=-1
var held_die:Dictionary={}
var pointer_velocity:=Vector2.ZERO
var last_pointer:=Vector2.ZERO
var release_point:=Vector3.ZERO
var release_basis:=Basis.IDENTITY
var launched_by_player:=false
var spin_charge:=0.0
var throw_power:=0.0
var grab_target:=Vector3.ZERO
var launch_light:OmniLight3D
var launch_ring:MeshInstance3D
var orbit=preload("res://Game/Dice/orbit_gesture.gd").new()
var cast_effects:Node3D
var held_spin := 0.0
var held_tumble := Vector3.ZERO
var gesture_time := 0.0
var shake_timer := 0.0
var roll_elapsed := 0.0
var rest_time := 0.0
var launch_random := RandomNumberGenerator.new()
var last_hold_tick := 0

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	launch_random.randomize()
	NUMERAL_FONT.set("antialiasing",TextServer.FONT_ANTIALIASING_NONE)
	NUMERAL_FONT.set("subpixel_positioning",TextServer.SUBPIXEL_POSITIONING_DISABLED)
	face_data=JSON.parse_string(FileAccess.get_file_as_string("res://Game/Dice/Models/faces.json"))
	for sides in [1,2,4,6,8,10]:scenes[sides]=load("res://Game/Dice/Models/d%d.glb"%sides)
	readout=READOUT.new()
	var ui=get_parent().get_node_or_null("UI/ScreenUI")
	if ui==null:ui=get_parent()
	ui.add_child(readout);readout.z_index=120;readout.hide()
	# Compile materials and glyphs in a tiny offscreen world during map selection.
	# This keeps the first actual roll from losing its motion to shader compilation.
	warm_view=SubViewport.new();warm_view.size=Vector2i(64,64)
	warm_view.own_world_3d=true;warm_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(warm_view)
	var lens:=Camera3D.new();warm_view.add_child(lens);lens.position=Vector3(0,1.6,2.6)
	lens.look_at(Vector3.ZERO)
	for sides in [1,2,4,6,8,10]:
		var warm:=make_die(sides,0,1)
		warm.body.reparent(warm_view,false)
		warm.shadow.queue_free();warm.ripple.queue_free()
	_release_warm_view.call_deferred()

func _release_warm_view() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(warm_view):warm_view.queue_free()

func _exit_tree() -> void:
	if is_instance_valid(readout):readout.queue_free()

func clear() -> void:
	awaiting_throw=false;holding=false;manual_side=-1;held_die={};launched_by_player=false
	spin_charge=0.;throw_power=0.;launch_light=null;launch_ring=null;cast_effects=null
	held_spin=0.;held_tumble=Vector3.ZERO;gesture_time=0.;shake_timer=0.;roll_elapsed=0.;rest_time=0.
	active=false;landed=false
	for child in get_children():remove_child(child);child.queue_free()
	dice.clear()
	if is_instance_valid(readout):readout.hide()

func begin(roll:Dictionary,source_name:String,target_name:String,seconds:float,player_die_side:int=-1) -> void:
	clear();result=roll;duration=maxf(.01,seconds)
	active=true;landed=false;last_bounce=-1
	camera=get_viewport().get_camera_3d();terrain=get_parent().get("table_map")
	position=Vector3(0,terrain.global_position.y+.012 if terrain!=null else .303,2.10)
	readout.begin(roll,source_name,target_name)
	for side in range(2):
		var profile:Dictionary=roll.attack if side==0 else roll.defense
		var faces:Array=roll.attack_faces if side==0 else roll.defense_faces
		if faces.is_empty():readout.settle_side(side);continue
		var die:Dictionary=make_die(profile.sides,side,int(faces[0]))
		die.spot=Vector3(-1.05 if side==0 else 1.05,0.,0.)
		dice.append(die)
	_build_collision_table()
	started=Time.get_ticks_msec()
	manual_side=player_die_side
	for die in dice:
		if die.side==manual_side:held_die=die
	awaiting_throw=not held_die.is_empty()
	if awaiting_throw:
		for die in dice:
			var neutral:Dictionary=die.duplicate();neutral.value=int(die.faces[0].value)
			die.body.basis=Basis(Vector3.UP,.25)*settled_basis(neutral)
			die.body.position=die.spot+Vector3(0,support_height(die,die.body.basis)+.01,0)
		_waiting_readout()
		launch_ring=contact_plane(Color("f6d67e"),1.85)
		var halo:=ShaderMaterial.new();halo.shader=preload("res://Game/Dice/launch_ring.gdshader")
		launch_ring.material_override=halo
		launch_light=OmniLight3D.new();launch_light.light_color=Color("ffe4a1");launch_light.light_energy=1.1
		launch_light.omni_range=2.1;launch_light.shadow_enabled=false;add_child(launch_light)
		cast_effects=preload("res://Game/Dice/cast_effects.gd").new();add_child(cast_effects)
	else:
		_prepare_motion(.35)
		update_motion(0.)
		BoardAudio.play(&"dice_grab",-3.);BoardAudio.play(&"dice_roll",-2.)

func _waiting_readout():
	readout.modulate.a=1.;readout.status.text="IL TUO DADO"
	readout.equation.text="PRENDI E TRASCINA";readout.equation.add_theme_font_size_override("font_size",22)
	readout.verdict.text="RILASCIA PER LANCIARE";readout.verdict.add_theme_font_size_override("font_size",20)
	for side in range(2):
		if not (result.attack_faces if side==0 else result.defense_faces).is_empty():readout.values[side].text="TU" if side==manual_side else "AVVERSARIO"
	readout.progress=0.

func pointer_to_table(point:Vector2) -> Vector3:
	var origin:=camera.project_ray_origin(point);var direction:=camera.project_ray_normal(point)
	var hit:Vector3=origin+direction*((global_position.y+1.15-origin.y)/minf(-.01,direction.y))
	var local:=to_local(hit)
	return Vector3(clampf(local.x,-2.35,2.35),1.15,clampf(local.z,-1.5,.35))

func grab_at(point:Vector2) -> bool:
	if not awaiting_throw or holding:return false
	var center:=camera.unproject_position(held_die.body.global_position)
	if center.distance_to(point)>85.:return false
	holding=true;last_pointer=point;pointer_velocity=Vector2.ZERO
	spin_charge=0.;held_spin=0.;held_tumble=Vector3.ZERO;gesture_time=0.;shake_timer=0.
	last_hold_tick=Time.get_ticks_usec()
	orbit.reset(point,maxf(.65,get_viewport().get_visible_rect().size.y/720.))
	grab_target=pointer_to_table(point)
	BoardAudio.play(&"dice_grab",-2.)
	readout.equation.text="GIRA PER CARICARE"
	return true

func drag_to(point:Vector2,relative:Vector2):
	if not holding:return
	pointer_velocity=pointer_velocity.lerp(relative,.45);last_pointer=point
	spin_charge=orbit.track(point,relative)
	grab_target=pointer_to_table(point)
	var now := Time.get_ticks_usec()
	var seconds := clampf(float(now-last_hold_tick)/1000000.,1./240.,.1)
	last_hold_tick=now
	# Screen X/Y movement rolls the visible surface towards the cursor.
	# Keep this separate from orbit charge: a straight drag never charges a throw.
	if relative.length()>=2.:
		var tumble:Vector3 = (camera.global_basis.y*relative.x+camera.global_basis.x*relative.y)*(.0055/(seconds*orbit.viewport_scale))
		held_tumble=held_tumble.lerp(tumble.limit_length(12.),.55)
		gesture_time=.08
	if absf(orbit.last_turn)>.002:
		# Circular input drives one coherent local spin, rather than cancelling
		# world X/Y rotations around a full mouse circle.
		var target := clampf(orbit.last_turn/seconds*1.8,-HELD_SPIN_LIMIT,HELD_SPIN_LIMIT)
		held_spin=lerpf(held_spin,target,.55)
		gesture_time=.08
	readout.progress=spin_charge
	readout.verdict.text="CARICA %d%% · RILASCIA"%int(roundf(spin_charge*100.))
	readout.equation.text=("GIRO ORARIO" if held_spin>=0. else "GIRO ANTIORARIO") if absf(held_spin)>1. else "MUOVI PER GIRARE"

func throw_held():
	if not holding:return
	holding=false;awaiting_throw=false;launched_by_player=true
	release_point=held_die.body.position;release_basis=held_die.body.basis
	throw_power=clampf(spin_charge*.82+minf(.18,pointer_velocity.length()/180.),0.,1.)
	_prepare_motion(throw_power)
	if is_instance_valid(launch_ring):launch_ring.hide()
	if is_instance_valid(launch_light):launch_light.light_energy=0.
	for die in dice:die.enamel.set_shader_parameter("player_glow",0.)
	started=Time.get_ticks_msec();readout.status.text="LANCIO DEI DADI";readout.equation.text="ATTACCO - DIFESA";readout.verdict.text=""
	for die in dice:readout.values[die.side].text="IN LANCIO"
	BoardAudio.play(&"dice_roll",-2.)

func random_launch_basis() -> Basis:
	# Uniform SO(3) orientation, independent of the markings / damage.
	var u := launch_random.randf()
	var a := launch_random.randf()*TAU
	var b := launch_random.randf()*TAU
	return Basis(Quaternion(sqrt(1.-u)*sin(a),sqrt(1.-u)*cos(a),sqrt(u)*sin(b),sqrt(u)*cos(b)))

func held_spin_axis() -> Vector3:
	# Positive mouse angles are clockwise (screen Y points down). Camera Z
	# points towards the viewer, so the matching visible rotation uses -Z.
	return -camera.global_basis.z.normalized()

func _prepare_motion(power:float):
	duration=maxf(duration,2.05+power*.85)
	for die in dice:
		var own:bool=launched_by_player and die.side==manual_side
		if not own:
			# Initial orientation is independent of any precomputed face value.
			die.body.basis=random_launch_basis()
			die.body.position=die.spot+Vector3(0,1.05+die.side*.14,0)
		if launched_by_player and not own:die.body.position=die.spot+Vector3(0,1.0,0)
		var direction:=Vector3(pointer_velocity.x,0,pointer_velocity.y) if own else Vector3(.35 if die.side==0 else -.35,0,-1.)
		if direction.length()<4. and own:direction=Vector3(.20,0,-1.)
		direction=direction.normalized()
		var strength:float=power if own else .38
		die.launch_velocity=direction*(1.9+strength*4.2)+Vector3.UP*(.70+strength*2.0 if own else 2.5)
		die.launch_spin=Vector3(-direction.z,.42,direction.x).normalized()*(10.+strength*22.)
		if own:die.launch_spin.y*=orbit.direction
		die.curve=orbit.direction*strength if own else 0.
		die.next_impact=0;die.settled=false;die.last_contact=-1.
		var retained := Vector3.ZERO
		if own:
			retained=(held_spin_axis()*held_spin+held_tumble)*.65
		die.launch_spin=(die.launch_spin+retained).limit_length(36.)
		die.body.launch(die.launch_velocity,die.launch_spin,die.curve)
	roll_elapsed=0.;rest_time=0.
	held_spin=0.;held_tumble=Vector3.ZERO;gesture_time=0.;shake_timer=0.

func cancel_grab():
	holding=false;pointer_velocity=Vector2.ZERO
	spin_charge=0.;held_spin=0.;held_tumble=Vector3.ZERO;gesture_time=0.;shake_timer=0.
	if held_die.is_empty():return
	held_die.body.position=held_die.spot+Vector3(0,ground_height(held_die.spot)+support_height(held_die,held_die.body.basis)+.01,0)
	_waiting_readout()

func _input(event:InputEvent):
	if not active or not awaiting_throw:return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:grab_at(event.position)
		elif holding:throw_held()
	elif event is InputEventMouseMotion and holding:drag_to(event.position,event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			cancel_grab()
		elif event.keycode==KEY_SPACE:
			holding=true;throw_held()

func _notification(what:int):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and awaiting_throw:cancel_grab()

func vector(values:Array) -> Vector3:return Vector3(values[0],values[1],values[2])

func face_basis(normal:Vector3) -> Basis:
	var up:Vector3=Vector3.UP if absf(normal.dot(Vector3.UP))<.95 else Vector3.FORWARD
	var right:Vector3=up.cross(normal).normalized()
	return Basis(right,normal.cross(right).normalized(),normal)

func material(color:Color,is_brass:bool=false) -> ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=ENAMEL
	mat.set_shader_parameter("base_color",color);mat.set_shader_parameter("brass",is_brass)
	return mat

func meshes(node:Node) -> Array[MeshInstance3D]:
	var found:Array[MeshInstance3D]=[]
	if node is MeshInstance3D:found.append(node)
	for child in node.get_children():found.append_array(meshes(child))
	return found

func make_die(sides:int,side:int,value:int) -> Dictionary:
	var visual:Node3D=scenes[sides].instantiate()
	var body := MOTION.new();add_child(body);body.add_child(visual)
	var enamel:=material(COLORS[side]);var brass:=material(Color("d6ae67"),true)
	var vertices:=PackedVector3Array()
	for mesh in meshes(body):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in range(mesh.mesh.get_surface_count()):
			var source:Material=mesh.mesh.surface_get_material(surface)
			mesh.set_surface_override_material(surface,brass if source.resource_name.begins_with("Brass") else enamel)
			for vertex in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:vertices.append(mesh.transform*vertex)
	var faces:Array=face_data[str(sides)]
	var unique:Dictionary={}
	for point in vertices:
		var key:=Vector3i(roundi(point.x*10000.),roundi(point.y*10000.),roundi(point.z*10000.))
		unique[key]=point
	var collision_vertices:=PackedVector3Array()
	for point in unique.values():collision_vertices.append(point)
	var shape := ConvexPolygonShape3D.new();shape.points=collision_vertices;shape.margin=.001
	var collider := CollisionShape3D.new();collider.shape=shape;body.add_child(collider)
	var numbers:Array[Label3D]=[]
	for face in faces:
		var center:Vector3=vector(face.center)
		var normal:Vector3=vector(face.normal)
		var label:=Label3D.new()
		label.text=str(int(face.value));label.font=NUMERAL_FONT
		label.font_size=96
		label.outline_size=2;label.outline_modulate=Color("382b27")
		label.modulate=Color("fff3d3");label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		label.render_priority=1
		body.add_child(label);label.position=center+normal*.004
		var reading_pose:Basis=settled_basis({"faces":faces,"value":int(face.value),"sides":sides})
		label.basis=reading_pose.transposed()*face_basis(reading_pose*normal)
		label.pixel_size=glyph_scale(face,label.basis,label.text)
		if int(face.value) in [6,9]:
			# A small baseline mark distinguishes upside-down sixes and nines.
			var mark:=Label3D.new()
			mark.text="_";mark.font=NUMERAL_FONT;mark.font_size=96
			mark.pixel_size=label.pixel_size*.65
			mark.outline_size=2;mark.outline_modulate=label.outline_modulate
			mark.modulate=Color("dcc494");mark.texture_filter=label.texture_filter
			mark.render_priority=1
			label.add_child(mark);mark.position=Vector3(0,-label.pixel_size*30.,.0005)
		numbers.append(label)
		add_inlay(body,face)
	var shadow:=contact_plane(Color(.045,.07,.075,.32),1.45)
	var ripple:=contact_plane(Color("ddc58b"),1.65)
	ripple.material_override.set_shader_parameter("strength",0.)
	return {"body":body,"vertices":vertices,"collision_vertices":collision_vertices,"faces":faces,"numbers":numbers,"enamel":enamel,"brass":brass,"shadow":shadow,"ripple":ripple,"side":side,"sides":sides,"value":value,"settled":false,"bounce":-1,"last_contact":-1.,"spot":Vector3.ZERO}

func glyph_scale(face:Dictionary,basis:Basis,text:String) -> float:
	var center:=vector(face.center)
	var points:Array[Vector2]=[]
	for corner in face.corners:
		var p:Vector3=basis.transposed()*(vector(corner)-center)*.72
		points.append(Vector2(p.x,p.y))
	var metrics:Vector2=NUMERAL_FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,96)
	var scale_value:=.007
	for i in range(points.size()):
		var a:Vector2=points[i];var b:Vector2=points[(i+1)%points.size()]
		var n:Vector2=Vector2(-(b-a).y,(b-a).x).normalized()
		var distance:float=absf(n.dot(a))
		scale_value=minf(scale_value,2.*distance/(absf(n.x)*metrics.x+absf(n.y)*metrics.y))
	return scale_value

func add_inlay(body:Node3D,face:Dictionary) -> void:
	var center:=vector(face.center);var normal:=vector(face.normal)
	var points:Array[Vector3]=[]
	for p in face.corners:points.append(center.lerp(vector(p),.77)+normal*.002)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size()):
		var a:Vector3=points[i];var b:Vector3=points[(i+1)%points.size()]
		var width:Vector3=normal.cross((b-a).normalized())*.004
		for v in [a-width,b-width,b+width,a-width,b+width,a+width]:
			st.set_normal(normal);st.add_vertex(v)
	var mesh:=MeshInstance3D.new();mesh.mesh=st.commit()
	# Inlays are tiny double-sided face strips, independent from GLB winding.
	var ink:=StandardMaterial3D.new();ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED;ink.albedo_color=Color("bb914e")
	mesh.material_override=ink;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mesh)

func contact_plane(color:Color,width:float) -> MeshInstance3D:
	var node:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2.ONE*width
	node.mesh=plane;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new();mat.shader=CONTACT;mat.set_shader_parameter("ink",color)
	node.material_override=mat;add_child(node);return node

func settled_basis(die:Dictionary) -> Basis:
	var selected:Dictionary={}
	for face in die.faces:
		if int(face.value)==die.value:selected=face;break
	var normal:Vector3=vector(selected.normal)
	if die.sides==4:
		# A tetrahedron rests on a face, not on its tip. Read the forward face.
		var underside:Dictionary=die.faces[1] if int(die.faces[0].value)==die.value else die.faces[0]
		var basis:=Basis(Quaternion(vector(underside.normal),Vector3.DOWN))
		var forward:Vector3=basis*normal
		return Basis(Vector3.UP,-atan2(forward.x,forward.z))*basis
	# The rolled face is uppermost, with its numeral pointing away from the player.
	return face_basis(Vector3.UP)*face_basis(normal).transposed()

func support_height(die:Dictionary,basis:Basis) -> float:
	var lowest:=0.
	for point in die.vertices:lowest=minf(lowest,(basis*point).y)
	return -lowest

func ground_height(point:Vector3) -> float:
	return terrain._ground_height(Vector2(point.x,point.z+position.z)) if terrain!=null else 0.

func _build_collision_table() -> void:
	var table := StaticBody3D.new();table.name="DiceCollisionTable"
	table.collision_layer=MOTION.LAYER;table.collision_mask=MOTION.LAYER
	var mat := PhysicsMaterial.new();mat.friction=.64;mat.bounce=.06;table.physics_material_override=mat
	add_child(table)
	var points := PackedVector3Array()
	# Match the field's curved surface closely even under a fast spinning tip.
	var n := 72
	for x in range(n):
		for z in range(n):
			var a := Vector3(lerpf(-3.68,3.68,float(x)/n),0,-3.18-position.z+6.36*float(z)/n)
			var b := Vector3(lerpf(-3.68,3.68,float(x+1)/n),0,a.z)
			var c := Vector3(a.x,0,-3.18-position.z+6.36*float(z+1)/n)
			var d := Vector3(b.x,0,c.z)
			for p in [a,c,b,b,c,d]:
				p.y=ground_height(p)+.002;points.append(p)
	var ground_shape := ConcavePolygonShape3D.new();ground_shape.set_faces(points);ground_shape.backface_collision=true
	var floor_node := CollisionShape3D.new();floor_node.shape=ground_shape;table.add_child(floor_node)
	for wall in [[Vector3(-3.78,1.6,-position.z),Vector3(.20,3.4,6.76)],[Vector3(3.78,1.6,-position.z),Vector3(.20,3.4,6.76)],[Vector3(0,1.6,-3.28-position.z),Vector3(7.76,3.4,.20)],[Vector3(0,1.6,3.28-position.z),Vector3(7.76,3.4,.20)]]:
		var shape := BoxShape3D.new();shape.size=wall[1]
		var node := CollisionShape3D.new();node.shape=shape;node.position=wall[0];table.add_child(node)

func landed_value(die:Dictionary) -> int:
	var best := -INF
	var value := 0
	var direction := Vector3.UP
	# A tetrahedron has no upper horizontal face: read its camera-facing face.
	if die.sides==4 and is_instance_valid(camera):direction=(camera.global_position-die.body.global_position).normalized()
	for face in die.faces:
		var score:float=(die.body.global_basis*vector(face.normal)).dot(direction)
		if score>best:best=score;value=int(face.value)
	return value

func resting_on_face(die:Dictionary) -> bool:
	var down := 1.0
	for face in die.faces:down=minf(down,(die.body.global_basis*vector(face.normal)).y)
	return down<-.92

func update_motion(t:float) -> void:
	# Compatibility hook for visual inspection. Released transforms belong to
	# Jolt; changing progress or revealing a result never moves a die.
	readout.progress=t
	readout.modulate.a=1.
	for die in dice:
		var point:Vector3=die.body.position
		var ground:float=ground_height(point)
		var height:float=maxf(0.,point.y-ground-support_height(die,die.body.basis))
		die.shadow.position=Vector3(point.x,ground+.003,point.z)
		die.shadow.scale=Vector3.ONE*(.75+height*.32)
		die.shadow.material_override.set_shader_parameter("strength",1./(1.+height*1.8))
		if die.body.impact_energy>0.:
			BoardAudio.play(&"dice_land",lerpf(-9.,0.,die.body.impact_energy))
			die.last_contact=roll_elapsed;die.body.impact_energy=0.
		var pulse:float=clampf((roll_elapsed-float(die.last_contact))/.25,0.,1.) if die.last_contact>=0. else 1.
		die.ripple.position=Vector3(point.x,ground+.004,point.z)
		die.ripple.material_override.set_shader_parameter("ripple",pulse)
		die.ripple.material_override.set_shader_parameter("strength",.30)
		die.enamel.set_shader_parameter("impact",(1.-pulse)*.6)

func show_result() -> void:
	if landed or awaiting_throw:return
	for die in dice:
		if not die.body.freeze and not die.body.sleeping:return
		if not resting_on_face(die):return
	var attack_faces:Array=[];var defense_faces:Array=[]
	for die in dice:
		die.value=landed_value(die)
		if die.side==0:attack_faces.append(die.value)
		else:defense_faces.append(die.value)
		# Freeze only after rest, without changing the final orientation.
		die.body.freeze=true;die.settled=true
		for i in range(die.numbers.size()):die.numbers[i].modulate=Color("fff5d4") if int(die.faces[i].value)==die.value else Color("b4a186")
	result.merge(DiceRules.resolve_faces(result.attack,result.defense,attack_faces,defense_faces),true)
	if is_instance_valid(cast_effects):cast_effects.stop()
	landed=true;readout.modulate.a=1.;readout.show_result()
	if result.damage==0:BoardAudio.play(&"block",-7.)

func _physics_process(delta:float) -> void:
	if not active or landed or awaiting_throw:return
	roll_elapsed+=delta
	var still := roll_elapsed>.65
	for die in dice:
		var body:RigidBody3D=die.body
		still=still and body.sleeping
	rest_time=rest_time+delta if still else 0.
	if rest_time>=.12:
		var ambiguous := false
		for die in dice:
			if not resting_on_face(die):
				# A coin on its edge / cocked die gets an actual small rethrow.
				# No face value is consulted to decide the impulse.
				ambiguous=true
				die.body.sleeping=false
				die.body.apply_central_impulse(Vector3(0,.23,0))
				die.body.apply_torque_impulse(Vector3(launch_random.randf_range(-.055,.055),0,.065))
		if ambiguous:
			rest_time=0.;readout.status.text="DADO DI TAGLIO: RILANCIO"
		else:show_result()

func _process(delta:float) -> void:
	if not active or landed:return
	if awaiting_throw:
		if holding:
			spin_charge=maxf(0.,spin_charge-delta*.018)
			gesture_time=maxf(0.,gesture_time-delta)
			# Integrate exponential friction, preserving angular momentum between
			# mouse events and after the cursor stops (independent of frame rate).
			var omega := held_spin_axis()*held_spin+held_tumble
			var integration_time := delta
			if gesture_time<=0.:
				var decay := exp(-delta*HELD_SPIN_DRAG)
				integration_time=(1.-decay)/HELD_SPIN_DRAG
				held_spin*=decay
				held_tumble*=decay
			if omega.length()>.025:
				held_die.body.basis=(Basis(omega.normalized(),omega.length()*integration_time)*held_die.body.basis).orthonormalized()
			shake_timer-=delta
			if absf(held_spin)>3. and gesture_time>0. and shake_timer<=0.:
				BoardAudio.play(&"dice_shake",lerpf(-4.,2.,spin_charge))
				shake_timer=.38
			held_die.body.position=held_die.body.position.lerp(grab_target,1.-exp(-delta*14.))
			readout.verdict.text="CARICA %d%% · RILASCIA"%int(roundf(spin_charge*100.))
		for die in dice:
			var p:Vector3=die.body.position
			die.shadow.position=Vector3(p.x,ground_height(p)+.002,p.z)
			die.shadow.material_override.set_shader_parameter("strength",.6 if holding and die.side==manual_side else 1.)
			die.enamel.set_shader_parameter("player_glow",(.65+.12*sin(Time.get_ticks_msec()*.004)+spin_charge*.22) if die.side==manual_side else 0.)
		if is_instance_valid(launch_ring):
			var p:Vector3=held_die.body.position
			launch_ring.position=Vector3(p.x,ground_height(p)+.016,p.z)
			launch_ring.material_override.set_shader_parameter("charge",spin_charge)
		if is_instance_valid(launch_light):launch_light.position=held_die.body.position+Vector3.UP*.5
		readout.progress=spin_charge
		if is_instance_valid(cast_effects):cast_effects.follow(held_die.body,spin_charge,orbit.direction,false)
		return
	var t:float=minf(.97,roll_elapsed/maxf(1.,duration))
	update_motion(t)
	if is_instance_valid(cast_effects):cast_effects.follow(held_die.body,throw_power,orbit.direction,true)


# Geometry inspection hook used by the presentation tests.
func polyhedron(sides:int,_tint:Color) -> ArrayMesh:
	var node:Node=scenes[sides].instantiate()
	var mesh:ArrayMesh=meshes(node)[0].mesh
	node.free();return mesh

