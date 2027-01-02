class_name RuneData extends Resource
# One rune. Make a new one by right clicking the FileSystem > Create New > Resource > RuneData,
# then add it to All Runes on the PlayerRunes node in player.tscn


#region / export variables
@export var rune_name : String = ""
@export_multiline var description : String = ""

# The picture in the save point's rune menu, and of the pickup in a level
@export var icon : Texture2D
#endregion


# The file's name without .tres, like "rune_1". Saves use this to remember the rune, so
# renaming the file makes old saves forget it
func get_id() -> String:
	return resource_path.get_file().get_basename()
