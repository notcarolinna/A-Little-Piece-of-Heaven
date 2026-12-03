extends StaticBody2D

func _ready() -> void:
	for child in get_children():
		var obstacle := child as CollisionPolygon2D
		if obstacle == null or obstacle.polygon.size() < 3:
			continue
		if obstacle.has_node("LightOccluder"):
			continue

		var polygon := OccluderPolygon2D.new()
		polygon.polygon = obstacle.polygon
		polygon.closed = true

		var occluder := LightOccluder2D.new()
		occluder.name = "LightOccluder"
		occluder.occluder = polygon
		occluder.occluder_light_mask = 1
		obstacle.add_child(occluder)
