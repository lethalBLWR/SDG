class_name EnemyWave extends Resource
# One wave of an EnemyRush: which enemies come, and how quickly


#region / export variables
# Add the same scene more than once to get more of that enemy. They come in this order.
# Every scene needs the Enemy script, so Slime2 works, but the old slime doesn't
@export var enemies : Array[PackedScene] = []

# Time between two enemies. Lower = harder
@export_range(0.0, 10.0, 0.1, "suffix:s") var time_between : float = 0.8
#endregion
