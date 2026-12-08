extends SceneTree
## v60 : le décor (arbres, buissons, bancs, lampadaires, plantes) est fusionné en peu de maillages,
## avec les mêmes couleurs (portées par les sommets).

func _init() -> void:
	_run.call_deferred()


func _meshes(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		_meshes(c, out)


func _tri_count(list: Array) -> int:
	var t := 0
	for m in list:
		var mi: MeshInstance3D = m
		for i in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(i) if mi.mesh is ArrayMesh else mi.mesh.get_mesh_arrays()
			var idx = a[Mesh.ARRAY_INDEX]
			t += (idx.size() if idx != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	return t


func _run() -> void:
	var ok := true
	var decor = load("res://scripts/decor.gd")
	var vs = load("res://scripts/visual_style.gd")
	vs.detailed = true
	var cases := {
		"arbre": [decor.tree(3.0, 5), 3],
		"buisson": [decor.bush(0.4), 2],
		"banc": [decor.bench(), 3],
		"plante": [decor.plant(0.9), 3],
		"lampadaire": [decor.lamp(2.4), 5],
	}
	for k in cases:
		var n: Node3D = cases[k][0]
		var list: Array = []
		_meshes(n, list)
		if list.size() > int(cases[k][1]):
			print("ECHEC : ", k, " garde ", list.size(), " maillages (max ", cases[k][1], ")")
			ok = false
		if _tri_count(list) < 20:
			print("ECHEC : ", k, " presque vide")
			ok = false
	# couleurs portées par les sommets : arbre = tronc brun + feuilles vertes
	var tree: Node3D = cases["arbre"][0]
	var list2: Array = []
	_meshes(tree, list2)
	var colored := 0
	var greens := 0
	var browns := 0
	for m in list2:
		var mi: MeshInstance3D = m
		if mi.mesh is ArrayMesh:
			for i in mi.mesh.get_surface_count():
				var a: Array = mi.mesh.surface_get_arrays(i)
				if a[Mesh.ARRAY_COLOR] != null:
					colored += 1
					for c in a[Mesh.ARRAY_COLOR]:
						if c.g > c.r + 0.15:
							greens += 1
						elif c.r > c.g:
							browns += 1
	if colored < 1 or greens < 10 or browns < 10:
		print("ECHEC : couleurs de l'arbre ", colored, " ", greens, " ", browns)
		ok = false
	# le mode léger fonctionne aussi
	vs.detailed = false
	var light: Node3D = decor.lamp(2.4)
	var l2: Array = []
	_meshes(light, l2)
	if l2.size() > 3:
		print("ECHEC : lampadaire léger ", l2.size())
		ok = false
	vs.detailed = true
	if ok:
		print("SELFTEST v60=OK")
	quit()
