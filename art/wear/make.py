"""Everything he can wear, from the concept sheets to models/wear_<id>.res.

    python art/wear/make.py                 all of it, about six minutes
    python art/wear/make.py dune hide       these sets only
    python art/wear/make.py dune:dune_hood  this piece only

Sets: basic scout amber dune tile hide shields. Settings, all optional:
    GODOT      the Godot program (looked for beside the game's folder)
    WEAR_ART   the folder of concept sheets (../Armor concepts 2026-12-29/Frontier beside the game's folder)
    WEAR_WORK  where everything in between is kept (ufh_wear in the temporary folder)
Icons afterwards: godot -s art/view_wear.gd -- --icons <id>...
"""
import glob,os,pickle,subprocess,sys
HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.dirname(os.path.dirname(HERE))
SETS='basic scout amber dune tile hide shields'.split()
TITLES=['Basic clothes','Scout','Amberguard','Dunewalker','Tileguard','Hide Vest','Hide Cloak','Expedition Pack','Hushcap Pack']
sys.path.insert(0,HERE)
from fit_paths import W
OUT=W+'out/'; ENV=dict(os.environ,WEAR_WORK=W,OMP_NUM_THREADS='3',OPENBLAS_NUM_THREADS='3',PYTHONDONTWRITEBYTECODE='1')
def godot():
    found=os.environ.get('GODOT') or next(iter(sorted(glob.glob(os.path.join(GAME,'../Godot/Godot_v4*_win64.exe')),reverse=True)),None)
    if not found: sys.exit('Set GODOT to the Godot program')
    return found
def engine(script,*args): return subprocess.Popen([godot(),'--headless','--path',GAME,'-s','art/'+script,'--',*args],env=ENV,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
def python(name,*args): return subprocess.Popen([sys.executable,os.path.join(HERE,name+'.py'),*args],cwd=HERE,env=ENV)
def wait(jobs,what):
    if any([j.wait() for j in jobs]): sys.exit(what+' failed')
def main():
    asked=[a.split(':') for a in sys.argv[1:]] or [[s] for s in SETS]
    for a in asked:
        if a[0] not in SETS: sys.exit('No such set: '+a[0])
    # The figure he is on the pack screen, and the sheets warped onto it
    if not os.path.exists(W+'titan.raw'): wait([engine('bake_figure.gd',W.rstrip('/'))],'The figure')
    if not os.path.exists(W+'A.npy'): wait([python('canon',TITLES[0])],'The first sheet')
    left=[t for t in TITLES if not os.path.exists(W+'c_%s_2.png'%t.replace(' ','_').lower())]
    wait([python('canon',t) for t in left],'A sheet')
    # The basic clothes are cut first: everything else is laid over them
    wait([python('basic','cut')],'Cutting')
    jobs=[python(a[0],*a[1:]) for a in asked]; wait(jobs,'Painting')
    ids=[]
    for a in asked: ids+=a[1:] or (['amber_shield','canopy_buckler','mirror_shield','shell_guard'] if a[0]=='shields' else list(pickle.load(open(W+a[0]+'.pkl','rb'))[0]))
    for i in range(0,len(ids),8): wait([engine('bake_wear.gd',OUT.rstrip('/'),k) for k in ids[i:i+8]],'Packing')
    print('Made',*ids)
if __name__=='__main__': main()
