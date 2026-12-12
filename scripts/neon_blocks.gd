extends RefCounted
## Batched, vertex-coloured city scenery. One surface for the whole static model,
## with independent meshes only for moving vehicles and the marquee lettering.

const NIGHT := Color("171335")
const ROAD := Color("202041")
const PINK := Color("ff3c93")
const CYAN := Color("55f8fa")
const GOLD := Color("ffcb68")
const LILAC := Color("bd90ff")
const LIME := Color("54efb6")
const ICE := Color("fffad0")
const SLATE := Color("38305c")
const GLASS := Color("242953")
const PLUM := Color("743677")
const STONE := Color("584779")
const TEAL := Color("26617e")
var _points := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var _root: Node3D
var _lettering := FontVariation.new()

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var offset := _points.size()
	for v in [a, b, c, d]:
		_points.append(v)
		_colors.append(tint)
	for i in [0, 1, 2, 2, 3, 0]: _indices.append(offset + i)

func _block(p: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	var lit := tint.v > 0.87
	for side in 3:
		var a: Vector3 = basis[side] * size[side] * 0.5
		var u: Vector3 = basis[(side + 1) % 3] * size[(side + 1) % 3] * 0.5
		var v: Vector3 = basis[(side + 2) % 3] * size[(side + 2) % 3] * 0.5
		for signum in [-1, 1]:
			var origin := p + a * float(signum)
			var light: float = [0.56, 1.16, 0.88][side] if signum == 1 else [0.74, 0.40, 0.62][side]
			if lit: light = lerpf(1.0, light, 0.24)
			_quad(origin-u-v, origin+u-v, origin+u+v, origin-u+v, Color(tint.r*light, tint.g*light, tint.b*light))

func _bar(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var axis := a.direction_to(b)
	var cross := axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	_block((a+b)*0.5, Vector3(width, width, a.distance_to(b) + width * 0.45), tint, Basis(cross, axis.cross(cross), axis))

func _drum(p: Vector3, r: float, h: float, tint: Color, sides := 20) -> void:
	var top := Vector3.UP*h*0.5
	for i in sides:
		var a := p + Vector3.RIGHT.rotated(Vector3.UP, TAU*i/sides)*r
		var b := p + Vector3.RIGHT.rotated(Vector3.UP, TAU*(i+1)/sides)*r
		var factor := 0.72 + 0.2*sin(TAU*i/sides) if tint.v < 0.88 else 1.0
		_quad(a-top, a+top, b+top, b-top, Color(tint.r*factor, tint.g*factor, tint.b*factor))
		_quad(a+top, b+top, p+top, p+top, tint)

func _mesh() -> MeshInstance3D:
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = _points
	surface[Mesh.ARRAY_COLOR] = _colors
	surface[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	_root.add_child(node)
	_points = PackedVector3Array()
	_colors = PackedColorArray()
	_indices = PackedInt32Array()
	return node

func _sign(p: Vector3, title: String, tint: Color, span: float, height: float) -> void:
	_block(p, Vector3(span, height, 0.14), NIGHT)
	for k in [-1, 1]:
		_block(p + Vector3(0, k*height*0.5, 0.09), Vector3(span+0.04,0.052,0.045), tint)
		_block(p + Vector3(k*span*0.5,0,0.09), Vector3(0.047,height,0.045), tint)
	var sign_label := Label3D.new()
	sign_label.font = _lettering
	sign_label.text = title
	sign_label.font_size = 72
	sign_label.outline_size = 0
	sign_label.pixel_size = minf((span-0.3) / sign_label.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,72).x, height/90.0)
	sign_label.modulate = tint
	sign_label.position = p + Vector3(0,0,0.12)
	_root.add_child(sign_label)

func _palm(p: Vector3, h: float) -> void:
	var crown := p + Vector3(0.18,h,0.01)
	_bar(p, crown, 0.12, Color("a4565d"))
	for i in 8:
		var direction := Vector3.RIGHT.rotated(Vector3.UP, i*PI/4.0)
		var tangent := direction.cross(Vector3.UP)
		var joint := crown + direction*0.48 + Vector3.UP * (0.24 if i%2 else 0.12)
		var tip := joint + direction*0.52 - Vector3.UP * (0.38 if i%2 else 0.58)
		_quad(crown, joint + tangent*0.2, tip, joint, Color("14ac94"))
		_quad(crown, joint - tangent*0.2, tip, joint, Color("48e9ab") if i%3 else Color("1799b5"))

func _roadbed() -> void:
	_block(Vector3(0,-0.62,0),Vector3(24,0.91,16), Color("3e3271"))
	_block(Vector3(0,-0.25,0),Vector3(24.04,0.08,16.04), PINK)
	_block(Vector3(0,-0.085,0),Vector3(24,0.17,16), ROAD)
	for z in [-4.65,4.65]:
		for x in [-8,0,8]:
			_block(Vector3(x,0.05,z),Vector3(6.38,0.15,5.75), STONE)
			_block(Vector3(x,0.135,z),Vector3(6.16,0.025,5.53), SLATE)
		for x in [-4,4]:
			for i in 6:
				_block(Vector3(x,0.008,z-2.5+i),Vector3(0.048,0.008,0.55), GOLD)
			for i in 5:
				_block(Vector3(x-0.58+i*0.29,0.01,signf(z)*1.6),Vector3(0.15,0.018,0.55), Color("ac9ab4"))
	for i in 24:
		_block(Vector3(-11.5+i,0.01,0),Vector3(0.52,0.015,0.065),GOLD)
	for x in [-10.6,-5.4,-2.65,2.65,5.4,10.6]:
		_palm(Vector3(x,0.15,-2.14),_rng.randf_range(1.2,2.8))
		_palm(Vector3(x,0.15,6.95),_rng.randf_range(1.2,2.4))
		for z in [-1.78,1.78]:
			var light := Vector3(x+0.28,1.25,z)
			_bar(light,light-Vector3.UP*1.18,0.048,STONE)
			_block(light,Vector3(0.16,0.22,0.16),ICE)

func _tower(p: Vector3, width: float, depth: float, floors: int, tint: Color) -> void:
	var h := floors*0.56
	_block(p + Vector3.UP*h*0.5,Vector3(width,h,depth),GLASS)
	for level in floors:
		var pos := p + Vector3.UP * (level*0.56+0.28)
		for side in [-1.0,1.0]:
			for axis in 2:
				var along := Vector3.RIGHT if axis == 0 else Vector3.BACK
				var normal := Vector3.BACK if axis == 0 else Vector3.RIGHT
				var span := width if axis == 0 else depth
				var dist := (depth if axis == 0 else width)*0.5+0.012
				var count := floori(span / 0.46)
				for i in count:
					var color := tint if _rng.randf() > 0.76 else Color("403a77")
					if _rng.randf() > 0.92: color = ICE
					var middle: Vector3 = pos+normal*side*dist + along*(float(i)-float(count-1)*0.5)*0.46
					var u := along*0.145
					var v := Vector3.UP*0.15
					_quad(middle-u-v,middle+u-v,middle+u+v,middle-u+v,color)
	_block(p+Vector3.UP*h,Vector3(width+0.12,0.09,depth+0.12),tint)
	_block(p+Vector3.UP*(h+0.08),Vector3(width-0.1,0.08,depth-0.1),SLATE)

func _bar_and_martini() -> void:
	var pos := Vector3(-8,0.15,-4.65)
	_tower(pos,4.7,3.75,4,PINK)
	_sign(pos+Vector3(0,2.1,2.01),"LEFTY'S",PINK,4.25,1.03)
	for i in 13:
		_block(pos+Vector3(-2.16+i*0.36,1.35,2.12),Vector3(0.35,0.2,0.59),PINK if i%2 else ICE)
	var base := pos+Vector3(0,2.46,0)
	_bar(base-Vector3.RIGHT*0.56,base+Vector3.RIGHT*0.56,0.10, CYAN)
	var joint := base+Vector3.UP*1.02
	var left := joint+Vector3(-1.36,1.5,0)
	var right := joint+Vector3(1.36,1.5,0)
	_bar(base,joint,0.1,CYAN)
	_bar(joint,left,0.1,CYAN)
	_bar(joint,right,0.1,CYAN)
	_bar(left,right,0.1,CYAN)
	_quad(joint, joint+Vector3(-0.98,1.12,0),joint+Vector3(0.98,1.12,0),joint,PINK)
	_bar(joint+Vector3(0.18,0.86,0.08),joint+Vector3(1.48,2.12,0.08),0.08,GOLD)
	_drum(joint+Vector3(0.47,1.2,0.12),0.23,0.36,LIME,8)

func _casino() -> void:
	_tower(Vector3(0,0.15,-5.4),4.2,3.45,8,GOLD)
	for step in 3:
		_block(Vector3(0,4.79+step*0.39,-5.4),Vector3(3.66-step,0.28,3.08-step*0.88),PLUM)
		_block(Vector3(0,4.92+step*0.39,-5.4),Vector3(3.71-step,0.07,3.11-step*0.88),GOLD)
	for x in [-1.86,1.86]:
		_block(Vector3(x,2.45,-3.62),Vector3(0.088,4.64,0.15),PINK)
	for i in 4:
		_drum(Vector3(0,1.4-i*0.18,-3.48),1.65,0.175,GOLD if i%2 else PLUM)
	_sign(Vector3(0,2.3,-3.1),"CASINO",GOLD,4.76,1.13)
	var die := Vector3(0,6.58,-5.4)
	var turn := Basis(Vector3.BACK,0.34)
	_block(die,Vector3.ONE*1.57,PINK,turn)
	for i in [-0.44,0.44]:
		for j in [-0.44,0.44]:
			_block(die+turn*Vector3(i,j,0.8),Vector3(0.25,0.25,0.055),ICE,turn)
		_block(die+turn*Vector3(0.8,i,i),Vector3(0.055,0.25,0.25),ICE,turn)
	_block(die+turn*Vector3(0,0.8,0),Vector3(0.32,0.055,0.32),ICE,turn)

func _hotel() -> void:
	_tower(Vector3(7.9,0.15,-4.73),4.54,3.8,13,CYAN)
	for i in [1.0,4.0,6.8]:
		_block(Vector3(7.9,i,-4.73),Vector3(4.71,0.08,3.94),LILAC)
	_tower(Vector3(7.0,7.56,-5.53),2.52,1.67,2,PINK)
	_block(Vector3(8.8,7.58,-4),Vector3(1.98,0.12,1.41),CYAN)
	_sign(Vector3(7.9,5.81,-2.71),"HOTEL",PINK,4.26,1.19)
	for i in [-1,1]:
		_block(Vector3(7.9+i*2.24,3.86,-2.8),Vector3(0.11,7.42,0.14),CYAN)
	_block(Vector3(7.9,1.16,-2.4),Vector3(2.76,0.19,1.06),GOLD)

func _south_side() -> void:
	_tower(Vector3(-8,0.15,4.31),4.88,3.28,3,LIME)
	_sign(Vector3(-8,1.77,6.08),"QUIK-E-MART",LIME,5.43,0.90)
	for i in 3:
		_block(Vector3(-8,1.69-i*0.13,4.31),Vector3(4.98,0.084,3.4),GOLD if i==1 else PINK)
	for i in 12:
		_drum(Vector3(0,0.29+i*0.24,4.45),2.36-i*0.034,0.24,PLUM if i%3 else LILAC)
	_sign(Vector3(0,1.79,6.71),"STUDIO 69",PINK,4.55,1.05)
	for ring in 8:
		var phi := (float(ring)+0.5)*PI/8
		_drum(Vector3(0,4.04+cos(phi),4.45),sin(phi),sin(phi)*0.4,CYAN if ring%2 else LILAC,12)
	_drum(Vector3(8,0.23,4.63),2.12,0.3,TEAL)
	_drum(Vector3(8,0.42,4.63),1.79,0.16,CYAN)
	_drum(Vector3(8,0.58,4.63),0.68,0.3,LILAC)
	for i in 9:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9.0)
		_bar(Vector3(8,0.72,4.63)+offset*0.33,Vector3(8,1.92,4.63)+offset*0.65,0.085,ICE)
	for x in [6,10]:
		_palm(Vector3(x,0.15,2.76),2.77)

func build(parent: Node3D) -> void:
	_root = parent
	_lettering.base_font = preload("res://assets/fonts/SpaceGrotesk.ttf")
	_lettering.variation_opentype = {2003265652: 700.0}
	_rng.seed = 1979
	_roadbed()
	_bar_and_martini()
	_casino()
	_hotel()
	_south_side()
	_mesh()

func car(tint: Color) -> MeshInstance3D:
	_block(Vector3(0,0.18,0),Vector3(1.34,0.24,0.58),tint)
	_block(Vector3(-0.08,0.38,0),Vector3(0.68,0.22,0.5),GLASS)
	_block(Vector3(-0.08,0.52,0),Vector3(0.71,0.07,0.54),tint)
	for s in [-0.2,0.2]:
		_block(Vector3(0.68,0.21,s),Vector3(0.09,0.12,0.15),ICE)
		_block(Vector3(-0.68,0.21,s),Vector3(0.09,0.12,0.15),PINK)
		_quad(Vector3(0.71,0.035,s-0.06),Vector3(1.76,0.035,s-0.18),Vector3(1.76,0.035,s+0.18),Vector3(0.71,0.035,s+0.06),Color("8e6883"))
	return _mesh()
