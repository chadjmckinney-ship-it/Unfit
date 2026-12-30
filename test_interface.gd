extends RefCounted

# Exercise every step without loading or writing the player's preferences.
static func verify(g):
 var h=g.hud
 var old=roundi(h.interface_scale*100)
 var area=h.get_viewport_rect().size
 var base=minf(area.x/1280.,area.y/720.)
 var bounds=Rect2(Vector2.ZERO,area)
 var screens=[g.pack,g.provisions,g.catalog,g.workbench,g.forge,g.kiln]
 var panels=[Vector2(1228,684),Vector2(1052,640),Vector2(1156,648),Vector2(1136,648),Vector2(884,532),Vector2(884,532)]
 for pct in range(70,126,5):
  h.set_interface_percent(pct)
  assert(is_equal_approx(h.interface_scale,pct*.01))
  for i in screens.size():
   var screen=screens[i]
   var rect=Rect2((h.DESIGN-panels[i])*.5,panels[i])
   var actual=screen.get_transform()*rect
   assert(bounds.encloses(actual) and actual.get_center().is_equal_approx(area*.5))
   if pct<=100: assert(is_equal_approx(screen.scale.x,base*pct*.01))
  h.map_layout()
  var chart=g.rescue.chart
  var pt=chart.button_rect(2).get_center()
  var cursor=h.offset_hud+pt*h.factor
  assert(bounds.has_point(cursor) and ((cursor-h.offset_hud)/h.factor).is_equal_approx(pt))
 h.set_interface_percent(150)
 assert(is_equal_approx(h.interface_scale,1.25))
 h.set_interface_percent("invalid")
 assert(is_equal_approx(h.interface_scale,1.))
 h.set_interface_percent(old)
 h.map_layout()
 print("PASS interface scale, 12 steps, panel bounds, map coordinates and preference fallback")
