extends RefCounted
const Layout=preload("res://world_layout.gd")
const Inventory=preload("res://inventory.gd")
const Clock=preload("res://planet_clock.gd")

# Display names never become file paths. The original save stays in its own slot.
const LEGACY="user://landing_01.json"
const DIRECTORY="user://landings"
const DIFFICULTIES=["Easy","Normal","Hard","Hardcore"]
const CONFIG="user://interface.cfg"

func is_number(v):
 return (v is float or v is int) and is_finite(v)

func numbers(a):
 return a is Array and a.all(is_number)

func readable(d):
 if not d is Dictionary or not d.has_all(["pos","bag","elapsed","taken","pieces","yaw","pitch","warmth","heard","recoveries"]): return false
 if not d.get("difficulty","Normal") in DIFFICULTIES: return false
 if d.has("fallen") and (d.get("difficulty")!="Hardcore" or d.fallen not in ["Exposure","Combat"]): return false
 var version=d.get("version",2)
 if not is_number(version) or version!=floor(version) or version<2 or version>6: return false
 if version==6:
  var revision=d.get("generator")
  if not is_number(revision) or revision!=floor(revision) or revision<1 or revision>Layout.VERSION: return false
  if not Layout.valid(d.get("world_seed")): return false
 elif d.has("world_seed") or d.has("generator"): return false
 if d.has("world_km") and d.world_km!=30: return false
 if not numbers(d.pos) or not d.pos.size() in [2,3]: return false
 if not numbers(d.bag) or not d.bag.size() in [3,5,6]: return false
 if not numbers(d.taken) or not numbers(d.get("harvested",[])): return false
 var wood=d.get("woodcutting",{})
 if not wood is Dictionary or not numbers(wood.get("cleared",[])): return false
 var cuts={}
 if not wood.get("cinder",[]) is Array: return false
 for row in wood.get("cinder",[]):
  if not row is Array or row.size() not in [5,10] or not row[0] is String or not numbers(row.slice(1)): return false
  var mask=cuts.get(row[0],0)
  if row.size()==5:
   if mask or Vector2(row[1],row[2]).length_squared()<.01 or row[3]<0. or row[3]>1.: return false
   cuts[row[0]]=15
  else:
   if row[1]<0 or row[1]>3 or row[1]!=floor(row[1]) or Quaternion(row[5],row[6],row[7],row[8]).length_squared()<.01: return false
   var bit=1<<int(row[1])
   if mask&bit: return false
   cuts[row[0]]=mask|bit
 for key in ["logs","falls"]:
  if not wood.get(key,[]) is Array: return false
  for row in wood.get(key,[]):
   if not numbers(row) or row.size() not in ([9,10] if key=="logs" else [4,5]): return false
   if key=="logs" and (row[1]<0 or row[1]>2 or row[1]!=floor(row[1]) or Quaternion(row[5],row[6],row[7],row[8]).length_squared()<.01): return false
   if key=="falls" and (Vector2(row[1],row[2]).length_squared()<.01 or row[3]<0. or row[3]>1.): return false
 if not numbers([d.elapsed,d.yaw,d.pitch,d.warmth,d.recoveries,d.get("played",0),d.get("saved_at",0)]): return false
 if not d.pieces is Array or not d.get("slot_name","") is String: return false
 for piece in d.pieces:
  if not piece is Dictionary or not piece.get("id") is String or not is_number(piece.get("r")): return false
  if not numbers(piece.get("p")) or piece.p.size()!=3: return false
  if not piece.get("title","") is String: return false
  if piece.id in Inventory.STORAGE:
   if not piece.get("title","") is String or not Inventory.valid_slots(piece.get("stock"),Inventory.STORAGE[piece.id],piece.id): return false
  if preload("res://field_forge.gd").WORKS.has(piece.id):
   if not numbers([piece.get("queued"),piece.get("ready"),piece.get("due")]): return false
   if piece.queued<0 or piece.queued!=floor(piece.queued) or piece.ready<0 or piece.ready!=floor(piece.ready): return false
   if piece.queued+piece.ready>preload("res://field_forge.gd").LIMIT or piece.due<0: return false
  if piece.id=="kiln":
   var Kiln=preload("res://kiln.gd")
   if not is_number(piece.get("due")) or piece.due<0 or not piece.get("queue") is Array or not piece.get("ready") is Dictionary: return false
   var loads=piece.queue.size()
   for id in piece.queue:
    if not id is String or not Kiln.ITEMS.has(id): return false
   for id in piece.ready:
    if not Kiln.ITEMS.has(id) or not is_number(piece.ready[id]) or piece.ready[id]<=0 or fmod(piece.ready[id],Kiln.ITEMS[id].make)!=0.: return false
    loads+=int(piece.ready[id])/Kiln.ITEMS[id].make
   if loads>Kiln.LIMIT: return false
  if piece.id=="core":
   var tier=piece.get("tier",0)
   if not is_number(tier) or tier!=floor(tier) or tier<0 or tier>3: return false
   if not piece.get("title","") is String: return false
 for key in ["gear","combat","creatures","strider","mother","stormback"]:
  if not d.get(key,{}) is Dictionary: return false
 if not Inventory.valid_save(d): return false
 var f=d.get("food",{})
 if not f is Dictionary or not f.get("active",[]) is Array or not is_number(f.get("coffee_left",0)): return false
 if not f.get("drinks",{}) is Dictionary or not numbers(f.get("drinks",{}).values()): return false
 for key in ["pantry","picked","seen"]:
  if not f.get(key,{}) is Dictionary: return false
 for key in ["pantry","picked"]:
  if not numbers(f.get(key,{}).values()): return false
 for item in f.get("active",[]):
  if not item is Dictionary or not item.get("id") is String or not is_number(item.get("left")): return false
 return true

func read_slot(path):
 if not FileAccess.file_exists(path): return null
 var file=FileAccess.open(path,FileAccess.READ)
 if not file: return null
 var json=JSON.new()
 if json.parse(file.get_as_text())!=OK or not readable(json.data): return null
 Clock.upgrade(json.data)
 return json.data

func info(path):
 var data=read_slot(path)
 var rec={"path":path,"title":"First Landing" if path==LEGACY else path.get_file().get_basename(),"valid":data!=null,"stamp":float(FileAccess.get_modified_time(path))}
 if data!=null:
  rec.difficulty=data.get("difficulty","Normal")
  rec.fallen=data.get("fallen","")
  rec.world_seed=data.get("world_seed","")
  rec.generator=int(data.get("generator",0))
  rec.title=data.get("slot_name",rec.title)
  rec.day=1+int(data.elapsed/Clock.DAY)
  rec.played=data.get("played",data.elapsed)
  rec.estimated=data.get("estimated_playtime",not data.has("played"))
  rec.stamp=data.get("saved_at",rec.stamp)
  rec.count=data.pieces.size()
 return rec

func can_play(rec):
 return rec.valid and rec.fallen==""

func list_slots():
 var slots=[]
 if FileAccess.file_exists(LEGACY): slots.append(info(LEGACY))
 if DirAccess.dir_exists_absolute(DIRECTORY):
  for filename in DirAccess.get_files_at(DIRECTORY):
   if filename.ends_with(".json"): slots.append(info(DIRECTORY.path_join(filename)))
 slots.sort_custom(func(a,b): return a.stamp>b.stamp if a.valid==b.valid else a.valid)
 return slots

func new_path():
 if DirAccess.make_dir_recursive_absolute(DIRECTORY)!=OK: return ""
 var path=""
 while path=="" or FileAccess.file_exists(path):
  path=DIRECTORY.path_join("flight_%d_%08x.json"%[Time.get_unix_time_from_system(),randi()])
 return path

func write_slot(path,data):
 if path=="" or not readable(data): return false
 var temp=path+".tmp"
 var f=FileAccess.open(temp,FileAccess.WRITE)
 if not f: return false
 var payload=JSON.stringify(data)
 var ok=f.store_string(payload)
 f.flush()
 ok=ok and f.get_error()==OK and f.get_position()==payload.to_utf8_buffer().size()
 f.close()
 if not ok: return false
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

func remove_slot(rec):
 if rec.path!=LEGACY and rec.path.get_base_dir()!=DIRECTORY: return false
 if not FileAccess.file_exists(rec.path) or info(rec.path).stamp!=rec.stamp: return false
 return DirAccess.remove_absolute(ProjectSettings.globalize_path(rec.path))==OK

func local_date(stamp):
 var d=Time.get_datetime_dict_from_unix_time(int(stamp)+int(Time.get_time_zone_from_system().bias)*60)
 var hh=(d.hour+11)%12+1
 return "%02d/%02d/%04d   %d:%02d %s"%[d.month,d.day,d.year,hh,d.minute,"AM" if d.hour<12 else "PM"]

func duration(seconds):
 var t=int(seconds)
 if t<60: return "%ds"%t
 if t<3600: return "%dm %02ds"%[t/60,t%60]
 return "%dh %02dm"%[t/3600,t/60%60]
