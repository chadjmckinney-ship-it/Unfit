extends "res://art/transit_disk.gd"
# The Transit Hub: the disk's bigger sister, 1.67 m across and 1.9 m over the clamps,
# with three crystal cells round it and the front left open.
# Run:  godot --headless --path . -s art/transit_hub.gd

func make():
 clamps=[0.,8/3.,16/3.]
 cells=[4.,4/3.,20/3.]
 grow=.235
 eye=.07
 super()

func title(): return "transit_hub"
