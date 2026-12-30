class_name RaceDB
extends RefCounted
## Registro de razas. Por la red viaja el id, nunca el Resource.

const RACES: Dictionary[StringName, RaceData] = {
	&"mycelid": preload("res://races/mycelid.tres"),
	&"cinderforged": preload("res://races/cinderforged.tres"),
	&"noctalid": preload("res://races/noctalid.tres"),
	&"galid": preload("res://races/galid.tres"),
}
const DEFAULT: StringName = &"mycelid"


static func get_race(id: StringName) -> RaceData:
	return RACES.get(id, RACES[DEFAULT])
