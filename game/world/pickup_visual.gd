extends Node3D

const TIMBER := preload("res://assets/models/plank.glb")
const CARVING := preload("res://assets/models/temple_relief_r02.glb")

func style(kind: String, tint: Color) -> void:
	if kind in ["wood", "supplies"]:
		var bundle := TIMBER.instantiate() as Node3D
		add_child(bundle)
		bundle.scale = Vector3(.36,.83,.42)
		bundle.rotation.z = .11
		return
	if kind == "relic":
		var tablet := CARVING.instantiate() as Node3D
		add_child(tablet)
		tablet.scale = Vector3.ONE*.28
		tablet.position.y = -.30
		tablet.rotation.z = .10
	var bead := SphereMesh.new()
	bead.radius = .106 if kind == "pearl" else .051
	bead.height = bead.radius*2
	bead.radial_segments = 18
	bead.rings = 9
	var shine := StandardMaterial3D.new()
	shine.albedo_color = tint.lightened(.29)
	shine.emission_enabled = true
	shine.emission = tint
	shine.emission_energy_multiplier = .69
	shine.metallic = .28
	shine.roughness = .28
	if kind == "pearl":
		var shell := MeshInstance3D.new()
		shell.mesh = shell_mesh()
		var nacre := StandardMaterial3D.new()
		nacre.albedo_color = Color("#938284")
		nacre.roughness = .52
		nacre.cull_mode = BaseMaterial3D.CULL_DISABLED
		shell.material_override = nacre
		add_child(shell)
	var gem := MeshInstance3D.new()
	gem.mesh = bead
	gem.position = Vector3.UP * (.019 if kind == "pearl" else .22)
	gem.material_override = shine
	add_child(gem)

func shell_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in 10:
		for index in 30:
			var a := shell_point(band*.1,index)
			var b := shell_point((band+1)*.1,index)
			var c := shell_point(band*.1,index+1)
			var d := shell_point((band+1)*.1,index+1)
			for p: Vector3 in [a,b,c,b,d,c]:
				surface.add_vertex(p)
	surface.index()
	surface.generate_normals()
	return surface.commit()

func shell_point(t: float, index: int) -> Vector3:
	var angle := lerpf(-1.34,1.34,float(index)/30)
	var scallop := 1.0 + .093*cos(angle*34.0)
	return Vector3(t*.28*sin(angle)*scallop, -.15+t*t*.13, .14-t*.33*cos(angle)*scallop)
