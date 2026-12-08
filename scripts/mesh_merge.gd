class_name MeshMerge
extends RefCounted
## Fusionne les petits maillages fixes d'un objet en un seul (un par matériau identique).
## Résultat visuellement identique, mais beaucoup moins d'appels de dessin sur Quest.
## Sont laissés tels quels : maillages animés (nœud avec script), transparents, cachés.

static func _mat_key(m: Material) -> String:
	if m is StandardMaterial3D:
		var s := m as StandardMaterial3D
		var tex := 0
		if s.albedo_texture:
			tex = s.albedo_texture.get_instance_id()
		return "%s|%.3f|%.3f|%d|%s|%s|%d|%d|%d|%s" % [s.albedo_color, s.roughness, s.metallic, tex, s.uv1_scale, s.emission if s.emission_enabled else Color(0, 0, 0), s.shading_mode, s.cull_mode, int(s.vertex_color_use_as_albedo), s.emission_enabled]
	if m == null:
		return "none"
	return str(m.get_instance_id())


static func _mergeable(mi: MeshInstance3D) -> bool:
	if not mi.visible or mi.mesh == null or mi.get_script() != null:
		return false
	if mi.mesh is ArrayMesh or mi.mesh is PrimitiveMesh:
		pass
	else:
		return false
	for i in mi.mesh.get_surface_count():
		var m: Material = mi.material_override if mi.material_override != null else mi.get_active_material(i)
		if m == null:
			return false
		if m is StandardMaterial3D:
			var s := m as StandardMaterial3D
			if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or s.albedo_color.a < 0.999:
				return false
		elif not (m is Material):
			return false
		else:
			return false
	return true


static func _relative(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


static func _collect(n: Node, root: Node3D, skip: Node, out: Array) -> void:
	for c in n.get_children():
		if c == skip:
			continue
		if c.get_script() != null:
			continue
		if c is MeshInstance3D and _mergeable(c as MeshInstance3D):
			out.append(c)
		_collect(c, root, skip, out)


## Matériau uni sans texture ni émission : sa couleur peut passer dans les couleurs de sommets.
static func _tintable(m: Material) -> bool:
	if not (m is StandardMaterial3D):
		return false
	var s := m as StandardMaterial3D
	return s.albedo_texture == null and not s.emission_enabled and s.normal_texture == null and not s.vertex_color_use_as_albedo and s.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED


## Pas d'arrondi de la rugosité/métal pour regrouper des matériaux voisins (0 = exact).
static var quant := 0.0


static func _snap(v: float) -> float:
	return v if quant <= 0.0 else snappedf(v, quant)


static func _tint_key(s: StandardMaterial3D, shadow: int) -> String:
	return "tint|%.3f|%.3f|%d|%d" % [_snap(s.roughness), _snap(s.metallic), s.cull_mode, shadow]


## Ajoute à `acc` les sommets de la surface `surf` de `mesh`, transformés par `xf` et colorés en `col`.
static func _append_tinted(acc: Dictionary, mesh: Mesh, surf: int, xf: Transform3D, col: Color) -> bool:
	var a: Array
	if mesh is PrimitiveMesh:
		a = (mesh as PrimitiveMesh).get_mesh_arrays()
	elif mesh is ArrayMesh and mesh.surface_get_primitive_type(surf) == Mesh.PRIMITIVE_TRIANGLES:
		a = mesh.surface_get_arrays(surf)
	else:
		return false
	var verts = a[Mesh.ARRAY_VERTEX]
	var norms = a[Mesh.ARRAY_NORMAL]
	if verts == null or norms == null:
		return false
	var base: int = acc["v"].size()
	var nb := xf.basis.inverse().transposed()
	for v in verts:
		acc["v"].append(xf * v)
		acc["c"].append(col)
	for n in norms:
		acc["n"].append((nb * n).normalized())
	var idx = a[Mesh.ARRAY_INDEX]
	if idx == null:
		for i in verts.size():
			acc["i"].append(base + i)
	else:
		for i in idx:
			acc["i"].append(base + i)
	return true


## Fusionne les maillages fixes sous `root` (sauf le sous-arbre `skip`). Renvoie le nombre de nœuds retirés.
## Avec `tint`, les matériaux unis de même rugosité sont fusionnés aussi (couleurs portées par les sommets).
static func merge_static(root: Node3D, skip: Node = null, node_name: String = "Fusion", tint: bool = false) -> int:
	var list: Array = []
	_collect(root, root, skip, list)
	if list.size() < 2:
		return 0
	var tints := {}
	var groups := {}
	for mi in list:
		var m: MeshInstance3D = mi
		var xf := _relative(m, root)
		for i in m.mesh.get_surface_count():
			var mat: Material = m.material_override if m.material_override != null else m.get_active_material(i)
			if tint and _tintable(mat):
				var sm := mat as StandardMaterial3D
				var tk := _tint_key(sm, m.cast_shadow)
				if not tints.has(tk):
					tints[tk] = {"mat": sm, "shadow": m.cast_shadow, "acc": {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}}
				if _append_tinted(tints[tk]["acc"], m.mesh, i, xf, sm.albedo_color):
					continue
			var key := _mat_key(mat) + "|" + str(m.cast_shadow)
			if not groups.has(key):
				groups[key] = {"mat": mat, "shadow": m.cast_shadow, "parts": []}
			groups[key]["parts"].append([m.mesh, i, xf])
	var am := ArrayMesh.new()
	var shadow_on := false
	for key in groups:
		var g: Dictionary = groups[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in g["parts"]:
			st.append_from(part[0], part[1], part[2])
		st.set_material(g["mat"])
		st.commit(am)
		if g["shadow"] != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow_on = true
	for tk in tints:
		var tg: Dictionary = tints[tk]
		var acc: Dictionary = tg["acc"]
		if (acc["v"] as PackedVector3Array).is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = acc["v"]
		arrays[Mesh.ARRAY_NORMAL] = acc["n"]
		arrays[Mesh.ARRAY_COLOR] = acc["c"]
		arrays[Mesh.ARRAY_INDEX] = acc["i"]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var src := tg["mat"] as StandardMaterial3D
		var nm := StandardMaterial3D.new()
		nm.albedo_color = Color(1, 1, 1)
		nm.vertex_color_use_as_albedo = true
		nm.roughness = src.roughness
		nm.metallic = src.metallic
		nm.cull_mode = src.cull_mode
		am.surface_set_material(am.get_surface_count() - 1, nm)
		if tg["shadow"] != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow_on = true
	var out := MeshInstance3D.new()
	out.name = node_name
	out.mesh = am
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow_on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mi in list:
		var m2: Node = mi
		m2.get_parent().remove_child(m2)
		m2.queue_free()
	root.add_child(out)
	if tint:
		root.move_child(out, 0)
	return list.size()
