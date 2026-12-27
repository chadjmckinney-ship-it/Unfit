"""Read the supplied Meshy GLB and convert Mixamo clips into rest-relative rotations.
Game coordinates are metres, Y up, +Z forward. Preserve the original textures and
vertex weights on the costume. Replace the welded hands and static head at seams.
"""
from pathlib import Path
import struct
from io import BytesIO
from PIL import Image
import json
import numpy as np

SOURCE = Path(__file__).parent/'characters/issa/issa_mixamo_base.glb'


def mul(a, b):
    # Quaternion product in glTF xyzw order, vectorized over frames.
    v, w = a[..., :3], a[..., 3:]
    u, t = b[..., :3], b[..., 3:]
    return np.concatenate((w*u + t*v + np.cross(v, u), w*t - (v*u).sum(-1, keepdims=True)), -1)


def unit(d):
    return d / np.linalg.norm(d)


def load(bone):
    raw = SOURCE.read_bytes()
    size = struct.unpack_from('<I', raw, 12)[0]
    doc = json.loads(raw[20:20+size])
    data = memoryview(raw)[28+size:]

    def view(i):
        v = doc['bufferViews'][i]
        start = v.get('byteOffset', 0)
        assert 'byteStride' not in v
        return data[start:start+v['byteLength']]

    def read(i):
        a = doc['accessors'][i]
        dtype = {5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
        n = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        return np.frombuffer(view(a['bufferView']),dtype, a['count']*n, a.get('byteOffset',0)).reshape(-1,n)

    nodes = doc['nodes']
    skin = doc['skins'][0]
    joints = skin['joints']
    parent = {c:i for i,j in enumerate(joints) for c in nodes[j].get('children',[])}
    rest = np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    xyz = rest[:,:3,3].astype(float)
    bind = []
    names = []
    for i,j in enumerate(joints):
        part = nodes[j]
        name = part['name'].removeprefix('mixamorig:')
        names.append(name)
        k = parent.get(j,-1)
        bone(name,k,xyz[i].tolist())
        q = np.array(part['rotation'])
        bind.append(mul(bind[k],q) if k >= 0 else q)
    assert names[:6] == ['Hips','Spine','Spine1','Spine2','Neck','Head']
    bind = np.array(bind)
    before = np.array([bind[parent[j]] if j in parent else [0,0,0,1] for j in joints])
    reverse = bind * [-1,-1,-1,1]
    clips = {}
    for anim in doc['animations']:
        tracks = {}
        for ch in anim['channels']:
            target = ch['target']
            samp = anim['samplers'][ch['sampler']]
            times = read(samp['input'])[:,0]
            assert np.allclose(times,np.arange(len(times))/30,atol=1e-6)
            key = target['node'],target['path']
            tracks[key] = read(samp['output'])
            if key[1] == 'translation' and key[0] != joints[0]:
                assert np.allclose(tracks[key],nodes[key[0]]['translation'],atol=1e-5)
        motion = np.stack([tracks[j,'rotation'] for j in joints],1)
        rotations = mul(mul(before,motion),reverse)
        rotations /= np.linalg.norm(rotations,axis=-1,keepdims=True)
        root = tracks[joints[0],'translation'].astype(float)
        # Boot soles in the source clips are offset from the ground plane.
        root[:,1] += {'Idle_3':.024, 'Talk_with_Left_Hand_on_Hip':.030,
                      'Running':-.012,'Walking':-.018,'Walking_Woman':-.019}[anim['name']]
        clips[anim['name']] = dict(root=root.round(6).tolist(),rot=rotations.round(7).tolist())

    pr = doc['meshes'][0]['primitives'][0]
    attrs = pr['attributes']
    p, n, uv, tan, ids, weights = (read(attrs[k]).copy() for k in
        ['POSITION','NORMAL','TEXCOORD_0','TANGENT','JOINTS_0','WEIGHTS_0'])
    tri = read(pr['indices']).reshape(-1,3)
    # Keep the back of the rolled hood, remove the portrait above the neckline.
    x,y,z = p.T
    mat = doc['materials'][pr['material']]
    mr = mat['pbrMetallicRoughness']
    base = doc['images'][doc['textures'][mr['baseColorTexture']['index']]['source']]
    atlas = np.asarray(Image.open(BytesIO(view(base['bufferView']))).convert('RGB'))
    coord = np.int32(uv[:,::-1]*(np.array(atlas.shape[:2])-1))
    rgb = atlas[tuple(coord.T)].astype(float)
    hood = (y>1.54) & (y<1.698) & (rgb[:,0]>rgb[:,2]*1.08) & (z<.08)
    cut = (y>1.564) & ~hood
    # The hood rises behind her neck. A head-weighted hood swivels with her gaze.
    ids[hood] = names.index('Spine2')
    weights[hood] = [1,0,0,0]
    for side in ('Left','Right'):
        hand = names.index(side+'Hand')
        arm = names.index(side+'ForeArm')
        d = unit(xyz[hand]-xyz[arm])
        offset = p-xyz[hand]
        length = offset@d
        radius = np.linalg.norm(offset-length[:,None]*d,axis=1)
        wrist = (radius<.115) & (length>-.055)
        cut |= wrist & (length>.024) & ((rgb[:,2]>rgb[:,0]) | (length>.046))
        # Leather cuffs belong to the sleeve. Never pull them along with a digit.
        ids[wrist] = arm
        weights[wrist] = [1,0,0,0]
    tri = tri[~cut[tri].any(1)]
    used, remap = np.unique(tri.ravel(),return_inverse=True)
    for key,entry in [('color',mr['baseColorTexture']),('normal',mat['normalTexture']),
                      ('rough',mr['metallicRoughnessTexture'])]:
        image = doc['images'][doc['textures'][entry['index']]['source']]
        assert image['mimeType']=='image/png'
        SOURCE.parents[2].joinpath('issa_'+key+'.tmp').write_bytes(view(image['bufferView']))
    costume = dict(p=p[used].tolist(),n=n[used].tolist(),uv=uv[used].tolist(),
                   tan=tan[used].ravel().tolist(),b=ids[used].ravel().tolist(),
                   w=weights[used].ravel().tolist(),i=remap.reshape(-1,3)[:,::-1].ravel().tolist())
    return names,xyz,clips,costume
