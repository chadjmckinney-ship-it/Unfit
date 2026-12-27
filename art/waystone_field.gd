extends "res://art/waystone.gd"
# The Field Waystone: the same stone as the Base Waystone, with one crystal at the back instead of three.
# Run:  godot --headless --path . -s art/waystone_field.gd

func make():
 pylons=[4]
 straps=[0,2,6]
 super()

func title(): return "waystone_field"
