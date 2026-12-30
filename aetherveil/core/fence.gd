class_name Fence
extends RefCounted
## Nadie sale del mapa. Los muros del terreno son líneas sin grosor: si un cuerpo grande te empuja dentro de una, la física
## te saca por el lado que le queda más cerca, que puede ser el de fuera, y luego la misma línea te impide volver.
## Aquí se comprueba, tras cada movimiento, que el centro del cuerpo no haya cruzado ninguna.


## Devuelve true si el cuerpo había cruzado un muro (y ya está de vuelta donde empezó el paso).
static func hold(body: CharacterBody2D, before: Vector2) -> bool:
	if body.global_position.distance_squared_to(before) < 0.01:
		return false
	var ray := PhysicsRayQueryParameters2D.create(before, body.global_position, PhysicsLayers.WORLD, [body.get_rid()])
	if body.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return false
	body.global_position = before
	return true
