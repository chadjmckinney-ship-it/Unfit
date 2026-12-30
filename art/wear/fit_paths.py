# Where everything in between is kept, and where the concept sheets are
import os,tempfile
W=os.environ.get('WEAR_WORK',os.path.join(tempfile.gettempdir(),'ufh_wear')).replace('\\','/').rstrip('/')+'/'
SHEETS_IN=os.environ.get('WEAR_ART',os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../Armor concepts 2026-12-29/Frontier')).replace('\\','/').rstrip('/')+'/'
os.makedirs(W+'out',exist_ok=True)
