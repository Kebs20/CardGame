@tool
extends MeshInstance3D

# 2.5D Tiny Swords battlefield presentation.
# The tavern/opponent are flat pixel-art sprites, while the physical table is
# real 3D geometry. This node renders the selected Tiny Swords battlefield as
# a raised diorama inside that table.
const BOARD_COLUMNS := 15
const BOARD_ROWS := 13
const TILE_SIZE := 0.5
const BOARD_WIDTH := BOARD_COLUMNS * TILE_SIZE
const BOARD_DEPTH := BOARD_ROWS * TILE_SIZE
const BOARD_MOAT_WIDTH := 8.02
const BOARD_MOAT_DEPTH := 7.02
const ATLAS_SIZE := Vector2(576.0, 384.0)
const SOURCE_TILE_SIZE := 64.0
const GRASS_TILES := [Vector2(64.0, 64.0), Vector2(384.0, 64.0)]
const TERRAIN_TEXTURE: Texture2D = preload("res://Game/Terrain/Tilemap_color1.png")
const WATER_TEXTURE: Texture2D = preload("res://Game/Terrain/Water Background color.png")
const WATER_PLATFORM_HEIGHT := 0.0
const WATER_FRONT_STONE_Z := 1.25
const WATER_BACK_STONE_Z := 2.25

var terrain_art: Texture2D = TERRAIN_TEXTURE
var autumn: bool = false
var water_lane_index: int = -1
var moat_surface: MeshInstance3D = null


func get_platform_height() -> float:
	return WATER_PLATFORM_HEIGHT

func surface_y(world_point: Vector3) -> float:
	var p:=to_local(world_point)
	return global_position.y+_ground_height(Vector2(p.x,p.z))


func get_front_stone_z(side: int) -> float:
	return WATER_FRONT_STONE_Z if side == 0 else -WATER_FRONT_STONE_Z


func get_back_stone_z(side: int) -> float:
	return WATER_BACK_STONE_Z if side == 0 else -WATER_BACK_STONE_Z


func _process(delta: float) -> void:
	_update_contacts()



func _ready() -> void:
	_cleanup_generated_parts()
	_build_tiles()
	_build_cliffs()
	_build_moat()
	_build_decorations()
	if not Engine.is_editor_hint():
		var atmosphere := preload("res://Game/Expansion/field_atmosphere.gd").new()
		atmosphere.name = "FieldAtmosphere"
		add_child(atmosphere)

	if not Engine.is_editor_hint():
		visible = false


func reveal_map(selected_water_lane: int) -> void:
	water_lane_index = (0 if selected_water_lane<2 else 3) if selected_water_lane>=0 else -1
	if water_lane_index >= 0:
		_build_water_lane(water_lane_index)

	visible = true
	scale = Vector3(0.965, 1.0, 0.965)


	var geometry: Array[GeometryInstance3D] = [self]
	_collect_geometry_recursive(self, geometry)

	var tween := create_tween().set_parallel(true)
	for part in geometry:
		part.transparency = 1.0
		tween.tween_property(part, "transparency", 0.0, 0.55)
	tween.tween_property(self, "scale", Vector3.ONE, 0.55)
	await tween.finished


func _collect_geometry_recursive(node: Node, output: Array[GeometryInstance3D]) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			output.append(child)
		_collect_geometry_recursive(child, output)


func _cleanup_generated_parts() -> void:
	for child_name in [
		"RockCliffs", "BoardMoat", "Decorations", "LaneAccents",
		"WaterSurface", "StoneFoam", "StoneSides", "WaterPlatforms", "WaterRocks"
	]:
		var child := get_node_or_null(child_name)
		if child != null:
			child.queue_free()



# Deliberately authored boundary: the playable coordinates remain on y = 0.
# Only the perimeter recedes, with no decorative colliders or occupied slots.
const OUTLINE := [Vector2(-3.5,-3.3), Vector2(-2.8,-3.52), Vector2(-1.7,-3.4),
	Vector2(-0.7,-3.5),Vector2(0.4,-3.34),Vector2(1.5,-3.48),Vector2(2.65,-3.4),
	Vector2(3.45,-3.22),Vector2(3.94,-2.7),Vector2(4.08,-1.8),Vector2(3.88,-0.8),
	Vector2(4.02,0.2),Vector2(3.92,1.2),Vector2(4.08,2.1),Vector2(3.78,2.95),
	Vector2(3.15,3.3),Vector2(2.3,3.37),Vector2(1.4,3.18),Vector2(0.4,3.33),
	Vector2(-0.65,3.2),Vector2(-1.8,3.38),Vector2(-2.85,3.26),Vector2(-3.65,3.06),
	Vector2(-4.02,2.4),Vector2(-3.92,1.5),Vector2(-4.08,0.6),Vector2(-3.92,-0.45),
	Vector2(-4.05,-1.5),Vector2(-3.95,-2.55)]
var _contact_material: StandardMaterial3D
var _actors: Array[Node3D] = []
var _actor_shadows: Array[MeshInstance3D] = []
var _contact_scan := 0

func _build_tiles() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boundary := PackedVector2Array(OUTLINE)
	var pond := _pond_outline() if water_lane_index >= 0 else PackedVector2Array()
	# Clip texture tiles to the actual silhouette, retaining pixel density.
	for row in range(30):
		for col in range(36):
			var o := Vector2(-4.5 + col * .25, -3.75 + row * .25)
			var tile := PackedVector2Array([o, o+Vector2(.25,0),o+Vector2(.25,.25),o+Vector2(0,.25)])
			var pieces: Array[PackedVector2Array] = []
			for clipped in Geometry2D.intersect_polygons(tile,boundary):
				if pond.is_empty():
					pieces.append(clipped)
				else:
					pieces.append_array(Geometry2D.clip_polygons(clipped,pond))
			for polygon in pieces:
				var triangles := Geometry2D.triangulate_polygon(polygon)
				for i in triangles:
					var point: Vector2 = polygon[i]
					surface.set_normal(Vector3.UP)
					surface.set_uv((Vector2(64.5,64.5)+(point-o+Vector2(col%4,row%4)*.25)*63.0)/ATLAS_SIZE)
					surface.set_color(Color.WHITE.lerp(Color(.73,.84,.77),_edge_weight(point)*.65))
					surface.add_vertex(Vector3(point.x,_ground_height(point),point.y))
	mesh = surface.commit()
	material_override = _make_material(terrain_art, false)
	material_override.vertex_color_use_as_albedo = true

func _build_cliffs() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(OUTLINE.size()):
		var a: Vector2 = OUTLINE[i]
		var b: Vector2 = OUTLINE[(i+1)%OUTLINE.size()]
		# The wet perimeter is water all the way down, without grassy cliff caps.
		var sections := ceili(a.distance_to(b)/0.48)*4
		for j in range(sections):
			var p: Vector2 = a.lerp(b,float(j)/sections)
			var q: Vector2 = a.lerp(b,float(j+1)/sections)
			var u0 := 384.5+float(j%4)*63.0/4.0
			var u1 := u0+63.0/4.0
			var wet := water_lane_index>=0 and Geometry2D.is_point_in_polygon((p+q)*.5*.998,_pond_outline())
			var pa := p.normalized()
			var qa := q.normalized()
			var bend_p := 0.065+0.025*sin(p.x*5.0+p.y*2.0)
			var bend_q := 0.065+0.025*sin(q.x*5.0+q.y*2.0)
			var pm := p+pa*bend_p
			var qm := q+qa*bend_q
			var pb := p-pa*(0.07+0.045*sin(p.x*4.0+p.y*3.0))
			var qb := q-qa*(0.07+0.045*sin(q.x*4.0+q.y*3.0))
			if wet:
				# Recessed rock beneath the water closes the solid diorama at the shore junction.
				_append_quad(surface,Vector3(p.x,-.045,p.y),Vector3(pb.x,-.69,pb.y),
					Vector3(qb.x,-.69,qb.y),Vector3(q.x,-.045,q.y),Vector2(u0,261.5)/ATLAS_SIZE,Vector2(u1,315.5)/ATLAS_SIZE)
				continue
			_append_quad(surface,Vector3(p.x,_ground_height(p)+.002,p.y),Vector3(pm.x,_ground_height(p)-.13,pm.y),
				Vector3(qm.x,_ground_height(q)-.13,qm.y),Vector3(q.x,_ground_height(q)+.002,q.y),Vector2(u0,233.5)/ATLAS_SIZE,Vector2(u1,260.5)/ATLAS_SIZE)
			_append_quad(surface,Vector3(pm.x,_ground_height(p)-.13,pm.y),Vector3(pb.x,-.69,pb.y),
				Vector3(qb.x,-.69,qb.y),Vector3(qm.x,_ground_height(q)-.13,qm.y),Vector2(u0,261.5)/ATLAS_SIZE,Vector2(u1,315.5)/ATLAS_SIZE)
	var cliffs := MeshInstance3D.new()
	cliffs.name = "RockCliffs"
	cliffs.mesh = surface.commit()
	cliffs.material_override = _make_material(terrain_art,true)
	add_child(cliffs)

func _build_moat() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(OUTLINE.size()):
		var a: Vector2 = OUTLINE[i] * 1.038
		var b: Vector2 = OUTLINE[(i+1)%OUTLINE.size()] * 1.038
		for point in [Vector2.ZERO,a,b]:
			surface.set_uv(point*.6)
			surface.add_vertex(Vector3(point.x,-.65,point.y))
	moat_surface = MeshInstance3D.new()
	moat_surface.name = "BoardMoat"
	moat_surface.mesh = surface.commit()
	moat_surface.material_override = _water_material()
	add_child(moat_surface)
	moat_surface.hide()

func _build_decorations() -> void:
	var holder := Node3D.new()
	holder.name = "Decorations"
	add_child(holder)
	# Taller masses behind the board, low foreground groups clear of the hand.
	_add_prop(holder,"Tree1",Vector3(-3.28,0,-2.83),1.34,192,256)
	_add_prop(holder,"Tree2",Vector3(-2.75,0,-3.06),1.24,192,256)
	_add_prop(holder,"Tree3",Vector3(3.24,0,-2.84),1.24,192,256)
	_add_prop(holder,"Tree1",Vector3(3.66,0,-1.55),1.2,192,256)
	_add_prop(holder,"Bushe1",Vector3(-3.58,0,-1.88),.43,128,128)
	_add_prop(holder,"Bushe2",Vector3(3.55,0,-.48),.40,128,128)
	_add_prop(holder,"Bushe1",Vector3(-3.6,0,.7),.37,128,128)
	_add_prop(holder,"Bushe2",Vector3(-3.37,0,2.62),.46,128,128)
	_add_prop(holder,"Bushe1",Vector3(3.44,0,2.55),.40,128,128)
	_add_prop(holder,"Bushe2",Vector3(3.75,0,1.92),.32,128,128)
	_add_prop(holder,"Tree2",Vector3(-3.62,0,-.1),.90,192,256)
	_add_prop(holder,"Tree3",Vector3(3.55,0,1.58),.74,192,256)
	_add_prop(holder,"Tree3",Vector3(-2.10,0,-3.23),.96,192,256)
	_add_prop(holder,"Bushe2",Vector3(2.16,0,-3.18),.44,128,128)
	_add_prop(holder,"Bushe1",Vector3(-1.4,0,-3.13),.32,128,128)
	_add_prop(holder,"Bushe1",Vector3(-3.32,0,2.84),.29,128,128)
	_add_prop(holder,"Bushe2",Vector3(3.12,0,2.94),.30,128,128)
	for data in [[Vector3(-3.6,0,2.25),.43,0],[Vector3(-3.65,0,1.8),.17,1],
		[Vector3(3.58,0,.62),.38,2],[Vector3(3.7,0,1.05),.15,3],
		[Vector3(-3.6,0,-.65),.36,2],[Vector3(2.85,0,-3.03),.22,1],
		[Vector3(-2.84,0,3.05),.17,3]]:
		_add_prop(holder,"Rock%d" % (int(data[2])+1),data[0],float(data[1]),64,64)

# The pivot is measured at the opaque trunk/root, excluding painted shadows.
# Every frame keeps the same source rectangle and pivot: wind cannot move roots.
const PROP_PIVOTS := {"Tree4": Vector2(46,168), "Bushe4": Vector2(37,79), "Tree1": Vector2(51,234), "Tree2": Vector2(5,240),
	"Tree3": Vector2(24,164), "Bushe1": Vector2(33,75), "Bushe2": Vector2(42,72)}
var _animation_cache: Dictionary = {}

func _frames(texture: Texture2D, width: int, fps: float) -> SpriteFrames:
	var key := texture.resource_path + str(fps)
	if _animation_cache.has(key):
		return _animation_cache[key]
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default",fps)
	for i in range(texture.get_width()/width):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i*width,0,width,texture.get_height())
		atlas.filter_clip = true
		frames.add_frame(&"default",atlas)
	_animation_cache[key] = frames
	return frames

func _add_prop(holder: Node3D, asset: String, foot: Vector3, height: float, fw: int, _fh: int) -> void:
	if autumn:
		if asset.begins_with("Tree"):asset="Tree4"
		elif asset.begins_with("Bushe"):asset="Bushe4"
	var texture := load("res://Game/Terrain/Diorama/"+asset+".png") as Texture2D
	var half_width := height*.45
	if PROP_PIVOTS.has(asset):
		var widths := {"Tree4":80.0,"Bushe4":46.0,"Tree1":119.0,"Tree2":106.0,"Tree3":93.0,"Bushe1":67.0,"Bushe2":46.0}
		var pivot: Vector2 = PROP_PIVOTS[asset]
		half_width = height*float(widths[asset])/(pivot.y-pivot.x)*.5
	foot = _safe_foot(foot,half_width+.06)
	foot.y = _ground_height(Vector2(foot.x,foot.z))
	if PROP_PIVOTS.has(asset):
		var pivot: Vector2 = PROP_PIVOTS[asset]
		var prop := AnimatedSprite3D.new()
		prop.name = asset
		prop.sprite_frames = _frames(texture,fw,8.0)
		prop.pixel_size = height/(pivot.y-pivot.x)
		prop.offset = Vector2(0,pivot.y-texture.get_height()*.5)
		prop.position = foot
		prop.set_meta("ground_clearance",half_width+.06)
		prop.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		prop.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		prop.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(prop)
		prop.play()
		prop.frame = holder.get_child_count()%8
		if asset.begins_with("Tree"):
			_tree_shadow(holder,texture,Rect2(0,0,fw,texture.get_height()),foot,height)
	else:
		var prop := Sprite3D.new()
		prop.name = asset
		prop.texture = texture
		prop.pixel_size = height/26.0
		prop.offset.y = 18.0
		prop.position = foot
		prop.set_meta("ground_clearance",half_width+.06)
		prop.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		prop.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		prop.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		holder.add_child(prop)
	_add_contact(holder,foot+Vector3(0,.006,0),Vector2(height*.70,height*.34))

func _add_contact(holder: Node3D, point: Vector3, size: Vector2) -> MeshInstance3D:
	if _contact_material == null:
		var image := Image.create(32,32,false,Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				var distance := Vector2((x-15.5)/15.5,(y-15.5)/15.5).length()
				var opacity := floorf(clampf((1.0-distance)*3.0,0,1)*3.0)/3.0*.28
				image.set_pixel(x,y,Color(.08,.16,.16,opacity))
		_contact_material = _make_material(ImageTexture.create_from_image(image),false)
		_contact_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	shadow.mesh = plane
	shadow.position = point
	shadow.material_override = _contact_material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(shadow)
	return shadow

func _update_contacts() -> void:
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	# Presentation adapter only: no changes to unit, structure or combat scripts.
	_contact_scan += 1
	if _contact_scan % 15 == 0:
		_scan_contacts(get_parent().get_parent().get_node_or_null("Lanes"))
	for i in range(_actors.size()-1,-1,-1):
		var actor := _actors[i]
		var shadow := _actor_shadows[i]
		if not is_instance_valid(actor):
			shadow.queue_free()
			_actors.remove_at(i)
			_actor_shadows.remove_at(i)
			continue
		shadow.visible = actor.is_visible_in_tree()
		var point := to_local(actor.visual_contact if actor is Unit3D else actor.global_position)
		point.y = .009 + _ground_height(Vector2(point.x,point.z))
		shadow.position = point

func _scan_contacts(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		if child is Unit3D or child is Structure3D:
			if not _actors.has(child):
				_actors.append(child)
				_actor_shadows.append(_add_contact(self,Vector3.ZERO,Vector2(.54,.32)))
		else:
			_scan_contacts(child)

func _build_water_lane(lane_index: int) -> void:
	var lane_x: float = [-2.7, -0.9, 0.9, 2.7][lane_index]
	var water := MeshInstance3D.new()
	water.name = "WaterSurface"
	water_lane_index = lane_index
	var pond := _pond_outline()
	_build_tiles()
	var old_cliffs := get_node_or_null("RockCliffs")
	if old_cliffs != null:old_cliffs.free()
	_build_cliffs()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := Geometry2D.triangulate_polygon(pond)
	for index in triangles:
		var point: Vector2 = pond[index]
		surface.set_uv(Vector2(point.x-lane_x,point.y))
		surface.add_vertex(Vector3(point.x,-.016,point.y))
	water.mesh = surface.commit()
	water.material_override = _water_material()
	add_child(water)

	_build_pond_banks(pond)
	preload("res://Game/Expansion/waterfall.gd").build(self,pond)
	# Decorations stay on dry land, never suspended over the channel.
	var holder := get_node_or_null("Decorations")
	if holder != null:
		for prop in holder.get_children():
			if prop is Node3D:
				var foot: Vector3 = prop.get_meta("decoration_foot",prop.position)
				prop.visible = not (absf(foot.x)>1.9 and signf(foot.x)==(-1.0 if lane_index==0 else 1.0))


func _append_flat_patch(surface: SurfaceTool, center_x: float, center_z: float,
	size: float, height: float, uv0: Vector2, uv1: Vector2) -> void:
	var half := size * 0.5
	_append_quad(surface,
		Vector3(center_x - half, height, center_z - half),
		Vector3(center_x - half, height, center_z + half),
		Vector3(center_x + half, height, center_z + half),
		Vector3(center_x + half, height, center_z - half), uv0, uv1)


func _append_quad(surface: SurfaceTool, top_left: Vector3, bottom_left: Vector3,
	bottom_right: Vector3, top_right: Vector3, uv0: Vector2, uv1: Vector2) -> void:
	var points := [top_left, bottom_left, bottom_right,
		top_left, bottom_right, top_right]
	var uv_points := [Vector2(uv0.x, uv0.y), Vector2(uv0.x, uv1.y),
		Vector2(uv1.x, uv1.y), Vector2(uv0.x, uv0.y),
		Vector2(uv1.x, uv1.y), Vector2(uv1.x, uv0.y)]
	for index in range(6):
		surface.set_uv(uv_points[index])
		surface.add_vertex(points[index])


func _make_material(texture: Texture2D, cutout: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if cutout:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	return material


func _edge_weight(point: Vector2) -> float:
	return maxf(smoothstep(3.28,4.08,absf(point.x)),smoothstep(2.80,3.50,absf(point.y)))

func _ground_height(point: Vector2) -> float:
	return _edge_weight(point) * (.08 + .07 * sin(point.x*2.3+point.y*1.4))

func _tree_shadow(holder: Node3D, texture: Texture2D, region: Rect2, foot: Vector3, height: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := height*region.size.x/region.size.y*.45
	var start := foot+Vector3(0,.004,0)
	var end := start+Vector3(height*.43,0,height*.28)
	var across := Vector3(.54,0,-.84)*width
	var points := [end-across,start-across,start+across,end+across]
	for i in range(4):
		points[i].y = _ground_height(Vector2(points[i].x,points[i].z))+.004
	_append_quad(surface,points[0],points[1],points[2],points[3],region.position/Vector2(texture.get_size()),region.end/Vector2(texture.get_size()))
	var shadow := MeshInstance3D.new()
	shadow.mesh = surface.commit()
	var material := _make_material(texture,false)
	material.albedo_color = Color(.06,.12,.15,.24)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.set_meta("decoration_foot",foot)
	holder.add_child(shadow)

func _water_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://Game/Terrain/Diorama/water.gdshader")
	material.set_shader_parameter("water_texture",WATER_TEXTURE)
	return material


# A closed pond, entirely inside the board, keeping the original ford slots.
func _pond_outline() -> PackedVector2Array:
	var side := -1.0 if water_lane_index==0 else 1.0
	# An entire outer lane reaches the board perimeter: no dry cap or outer bank.
	var raw := PackedVector2Array([Vector2(2.05,-4.2),Vector2(1.99,-2.7),Vector2(2.08,-1.75),
		Vector2(1.96,-.8),Vector2(2.06,.10),Vector2(1.98,1.0),Vector2(2.10,2.15),
		Vector2(1.99,4.2),Vector2(5.0,4.2),Vector2(5.0,-4.2)])
	for i in range(raw.size()):raw[i].x*=side
	var clipped := Geometry2D.intersect_polygons(raw,PackedVector2Array(OUTLINE))
	return clipped[0] if not clipped.is_empty() else raw

func _build_pond_banks(outline: PackedVector2Array) -> void:
	var bank := SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center_x: float = [-2.7,-.9,.9,2.7][water_lane_index]
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		if _edge_clearance((a+b)*.5)<.025:continue
		var inward_a := Vector2(center_x-a.x,-a.y*.1).normalized()
		var inward_b := Vector2(center_x-b.x,-b.y*.1).normalized()
		var ai := a+inward_a*.115
		var bi := b+inward_b*.115
		# Mossy grass edge transitions into the darker rocky submerged margin.
		_append_quad(bank,Vector3(a.x,_ground_height(a)+.002,a.y),Vector3(ai.x,-.023,ai.y),
			Vector3(bi.x,-.023,bi.y),Vector3(b.x,_ground_height(b)+.002,b.y),Vector2(384.5,239.5)/ATLAS_SIZE,Vector2(416.5,266.5)/ATLAS_SIZE)
	var node := MeshInstance3D.new()
	node.name = "PondBanks"
	node.mesh = bank.commit()
	node.material_override = _make_material(terrain_art,true)
	add_child(node)

func _calm_rock_frames(texture: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default",2.5)
	# The quiet initial ripple, gently out and back; no turbulent full splash.
	for index in [0,1,2,3,2,1]:
		var tex := AtlasTexture.new()
		tex.atlas = texture
		tex.region = Rect2(index*64,0,64,64)
		tex.filter_clip = true
		frames.add_frame(&"default",tex)
	return frames

func _safe_foot(foot: Vector3, margin: float) -> Vector3:
	var point := Vector2(foot.x,foot.z)
	for attempt in range(100):
		if _edge_clearance(point) >= margin and Geometry2D.is_point_in_polygon(point,PackedVector2Array(OUTLINE)):
			break
		point = point.move_toward(Vector2.ZERO,.025)
	return Vector3(point.x,foot.y,point.y)

func _edge_clearance(point: Vector2) -> float:
	var distance := INF
	for i in range(OUTLINE.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(point,OUTLINE[i],OUTLINE[(i+1)%OUTLINE.size()])
		distance = minf(distance,point.distance_to(nearest))
	return distance

func set_autumn() -> void:
	autumn=true
	terrain_art=preload("res://Game/Terrain/Autumn.png")
	_build_tiles()
	for label in ["RockCliffs","Decorations"]:
		var old=get_node_or_null(label)
		if old!=null:old.free()
	_build_cliffs()
	_build_decorations()
