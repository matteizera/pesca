extends Node3D


func _ready() -> void:
	# Os GLBs importados mantêm suas texturas e o filtro PSX é aplicado nesta cena.
	var filtered: Dictionary[BaseMaterial3D, BaseMaterial3D] = {}
	for child in find_children("*", "MeshInstance3D", true, false):
		var visual := child as MeshInstance3D
		if visual.mesh == null or visual.material_override != null:
			continue
		for surface in visual.mesh.get_surface_count():
			var original := visual.get_active_material(surface) as BaseMaterial3D
			if original == null or original.albedo_texture == null:
				continue
			if not filtered.has(original):
				var pixelated := original.duplicate() as BaseMaterial3D
				pixelated.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
				filtered[original] = pixelated
			visual.set_surface_override_material(surface, filtered[original])
