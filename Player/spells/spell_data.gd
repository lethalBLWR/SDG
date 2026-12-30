class_name SpellData extends Resource
# What one kairomancy spell costs and does. Make a new one by right clicking the
# FileSystem > Create New > Resource > SpellData


#region / export variables
@export var spell_name : String = ""

# The stronger version, cast by holding the button. Empty if it has none
@export var attuned : SpellData

@export_group("Cost")
# The player needs this much to cast it. It's used up little by little during the spell
@export var sand_cost : float = 0.0
@export var ephemera_cost : float = 0.0

@export_group("Effect")
@export_range(0.1, 60.0, 0.1, "suffix:s") var duration : float = 10.0

# Healed over the whole spell, as a part of max hp. 0.05 = 5%
@export_range(0.0, 1.0, 0.005) var heal_percent : float = 0.0

# Added to weapon damage while it's active. 0.5 = 50% more damage
@export_range(0.0, 10.0, 0.05) var extra_damage : float = 0.0
#endregion
