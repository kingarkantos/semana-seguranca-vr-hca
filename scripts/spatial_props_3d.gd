class_name SpatialProps3D
extends Node3D


static func make_unshaded(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


static func make_lit(col: Color, rough: float = 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


static func build_base_platform() -> Node3D:
	var root := Node3D.new()

	# Plataforma circular 3D sob os pes do jogador (estereoscopia 3D real sem tampar nada)
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.85
	cyl.bottom_radius = 0.92
	cyl.height = 0.04
	cyl.radial_segments = 48
	base.mesh = cyl
	base.position = Vector3(0, 0.02, 0)
	base.material_override = make_lit(Color("#064E1E"), 0.5)
	root.add_child(base)

	var inner := MeshInstance3D.new()
	var cyl_in := CylinderMesh.new()
	cyl_in.top_radius = 0.76
	cyl_in.bottom_radius = 0.76
	cyl_in.height = 0.044
	cyl_in.radial_segments = 48
	inner.mesh = cyl_in
	inner.position = Vector3(0, 0.022, 0)
	inner.material_override = make_lit(Color("#F4FBF6"), 0.4)
	root.add_child(inner)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 0.86
	torus.rings = 48
	torus.ring_segments = 12
	ring.mesh = torus
	ring.position = Vector3(0, 0.042, 0)
	ring.material_override = make_unshaded(Color("#22C55E"))
	root.add_child(ring)

	var txt := Label3D.new()
	txt.text = "SEMANA DA SEGURANÇA · GRUPO SOLDA & RODA HCA"
	txt.font_size = 28
	txt.pixel_size = 0.0012
	txt.modulate = Color("#064E1E")
	txt.rotation_degrees.x = -90.0
	txt.position = Vector3(0, 0.046, -0.45)
	root.add_child(txt)

	return root


static func build_home_props() -> Node3D:
	var root := Node3D.new()

	# Pedestal 3D de Seguranca Domestica com Kit de Primeiros Socorros e Extintor (em angulo neutro -135 deg, piso baixo!)
	var stand := Node3D.new()
	stand.position = Vector3(-1.55, 0.0, 1.55)
	stand.rotation.y = atan2(-stand.position.x, -stand.position.z) + PI
	root.add_child(stand)

	var table_top := MeshInstance3D.new()
	var top_box := BoxMesh.new()
	top_box.size = Vector3(0.58, 0.04, 0.38)
	table_top.mesh = top_box
	table_top.position = Vector3(0, 0.62, 0)
	table_top.material_override = make_lit(Color("#FFFFFF"), 0.4)
	stand.add_child(table_top)

	var leg := MeshInstance3D.new()
	var leg_cyl := CylinderMesh.new()
	leg_cyl.top_radius = 0.04
	leg_cyl.bottom_radius = 0.16
	leg_cyl.height = 0.62
	leg.mesh = leg_cyl
	leg.position = Vector3(0, 0.31, 0)
	leg.material_override = make_lit(Color("#064E1E"), 0.5)
	stand.add_child(leg)

	# Maleta 3D de Primeiros Socorros Verde e Branca HCA
	var kit := MeshInstance3D.new()
	var kit_box := BoxMesh.new()
	kit_box.size = Vector3(0.24, 0.16, 0.10)
	kit.mesh = kit_box
	kit.position = Vector3(-0.12, 0.72, 0)
	kit.material_override = make_lit(Color.WHITE, 0.3)
	stand.add_child(kit)

	var cross_lbl := Label3D.new()
	cross_lbl.text = "✚"
	cross_lbl.font_size = 56
	cross_lbl.pixel_size = 0.0015
	cross_lbl.modulate = Color("#14833B")
	cross_lbl.position = Vector3(-0.12, 0.72, 0.052)
	stand.add_child(cross_lbl)

	# Extintor 3D residencial ao lado na mesinha
	var ext := MeshInstance3D.new()
	var ext_cyl := CylinderMesh.new()
	ext_cyl.top_radius = 0.055
	ext_cyl.bottom_radius = 0.055
	ext_cyl.height = 0.28
	ext.mesh = ext_cyl
	ext.position = Vector3(0.14, 0.78, 0)
	ext.material_override = make_lit(Color("#DC2626"), 0.35)
	stand.add_child(ext)

	# Totem informativo baixo do outro lado (+135 deg)
	var totem := _make_hca_totem("ATENÇÃO AOS DETALHES\nPrevenção começa em casa!")
	totem.position = Vector3(1.65, 0.0, 1.65)
	totem.rotation.y = atan2(-totem.position.x, -totem.position.z) + PI
	root.add_child(totem)

	return root


static func build_traffic_props() -> Node3D:
	var root := Node3D.new()

	# Cones de sinalizacao 3D laranjas e brancos nas quinas da ilha de pedestres (estereoscopia 3D real!)
	var cone_positions := [
		Vector3(-1.35, 0.0, -1.45),
		Vector3(1.35, 0.0, -1.45),
		Vector3(-1.35, 0.0, 1.45),
		Vector3(1.35, 0.0, 1.45)
	]
	for cp in cone_positions:
		var cone := _make_traffic_cone()
		cone.position = cp
		root.add_child(cone)

	# Totem baixo de educacao no transito HCA
	var totem := _make_hca_totem("RESPEITE A VIDA\nSegurança no trânsito sempre!")
	totem.position = Vector3(-1.75, 0.0, 1.55)
	totem.rotation.y = atan2(-totem.position.x, -totem.position.z) + PI
	root.add_child(totem)

	return root


static func _make_traffic_cone() -> Node3D:
	var n := Node3D.new()
	var base := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.28, 0.03, 0.28)
	base.mesh = bx
	base.position = Vector3(0, 0.015, 0)
	base.material_override = make_lit(Color("#1F2937"), 0.8)
	n.add_child(base)

	var body := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.025
	cy.bottom_radius = 0.10
	cy.height = 0.48
	body.mesh = cy
	body.position = Vector3(0, 0.255, 0)
	body.material_override = make_lit(Color("#F97316"), 0.45)
	n.add_child(body)

	for stripe_y in [0.22, 0.34]:
		var st := MeshInstance3D.new()
		var scy := CylinderMesh.new()
		var r := lerpf(0.10, 0.025, (stripe_y - 0.015) / 0.48) + 0.003
		scy.top_radius = r - 0.008
		scy.bottom_radius = r
		scy.height = 0.055
		st.mesh = scy
		st.position = Vector3(0, stripe_y, 0)
		st.material_override = make_unshaded(Color.WHITE)
		n.add_child(st)

	return n


static func _make_hca_totem(msg: String) -> Node3D:
	var n := Node3D.new()
	var post := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.03
	cy.bottom_radius = 0.14
	cy.height = 0.82
	post.mesh = cy
	post.position = Vector3(0, 0.41, 0)
	post.material_override = make_lit(Color("#064E1E"), 0.5)
	n.add_child(post)

	var sign_card := VRButton3D.create_card_panel(Vector2(0.56, 0.24), Color.WHITE, Color("#14833B"), 0.025, 0.008, 1)
	sign_card.position = Vector3(0, 0.86, 0)
	n.add_child(sign_card)

	var lbl := Label3D.new()
	lbl.text = msg
	lbl.font_size = 26
	lbl.pixel_size = 0.0011
	lbl.modulate = Color("#064E1E")
	lbl.position = Vector3(0, 0.86, 0.006)
	n.add_child(lbl)
	return n
