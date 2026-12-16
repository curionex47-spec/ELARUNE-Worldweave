"""CHAR-001 Wayfarer master builder — original procedural model.
Detailed layered parts, PBR materials, skeleton + skin weights, idle/walk.
Master script preserved; runtime GLB exported separately."""
import numpy as np, trimesh, math, json, hashlib, pathlib
from pygltflib import *

OUT = pathlib.Path.home()/"workspace/elarune/rebuild/game/assets/characters/wayfarer/wayfarer.glb"
# bones: name, parent, translation
BONES=[("hips",-1,(0,0.98,0)),("spine",0,(0,0.18,0)),("chest",1,(0,0.22,0)),
("neck",2,(0,0.24,0)),("head",3,(0,0.12,0)),
("shoulder_l",2,(0.24,0.16,0)),("elbow_l",5,(0.3,-0.05,0)),("wrist_l",6,(0.26,-0.03,0)),
("shoulder_r",2,(-0.24,0.16,0)),("elbow_r",8,(-0.3,-0.05,0)),("wrist_r",9,(-0.26,-0.03,0)),
("hip_l",0,(0.13,-0.05,0)),("knee_l",11,(0,-0.42,0)),("ankle_l",12,(0,-0.42,0)),
("hip_r",0,(-0.13,-0.05,0)),("knee_r",14,(0,-0.42,0)),("ankle_r",15,(0,-0.42,0))]
B={n:i for i,(n,_,_) in enumerate(BONES)}
# world bone positions
def bone_world():
    pos=[]
    for n,p,t in BONES:
        pos.append(np.array(t)+(pos[p] if p>=0 else 0))
    return pos
BW=bone_world()
MATS={ # name: (basecolor rgba, roughness, metallic)
 "skin":((0.87,0.63,0.48,1),0.62,0),"hair":((0.08,0.06,0.09,1),0.72,0),
 "coat":((0.1,0.32,0.45,1),0.85,0),"tunic":((0.92,0.87,0.76,1),0.9,0),
 "leather":((0.4,0.25,0.14,1),0.68,0),"dark_leather":((0.24,0.15,0.09,1),0.72,0),
 "scarf":((0.08,0.38,0.66,1),0.88,0),"trousers":((0.32,0.26,0.3,1),0.9,0),
 "brass":((0.78,0.58,0.24,1),0.35,0.9),"eye":((0.05,0.04,0.05,1),0.25,0),
 "gem":((0.2,0.75,0.9,1),0.15,0.1)}
parts=[] # (mesh, material, bone)
def add(mesh, mat, bone): parts.append((mesh,mat,B[bone]))
def ell(c,r,mat,bone,sub=3):
    m=trimesh.creation.icosphere(subdivisions=sub,radius=1.0)
    m.apply_scale(r); m.apply_translation(c); add(m,mat,bone)
def cyl(c,r1,r2,h,mat,bone,rot=(0,0,0),seg=20):
    m=trimesh.creation.cylinder(radius=1.0,height=h,sections=seg)
    m.apply_transform(trimesh.transformations.euler_matrix(math.pi/2,0,0))  # Z-axis -> Y-axis
    v=m.vertices.copy(); t=(v[:,1]+h/2)/h
    s=r2+(r1-r2)*t; v[:,0]*=s; v[:,2]*=s; m.vertices=v
    m.apply_transform(trimesh.transformations.euler_matrix(*rot))
    m.apply_translation(c); add(m,mat,bone)
def box(c,size,mat,bone,rot=(0,0,0)):
    m=trimesh.creation.box(extents=size)
    m.apply_transform(trimesh.transformations.euler_matrix(*rot))
    m.apply_translation(c); add(m,mat,bone)
def torus(c,R,r,mat,bone,rot=(math.pi/2,0,0)):
    m=trimesh.creation.torus(major_radius=R,minor_radius=r,major_sections=28,minor_sections=12)
    m.apply_transform(trimesh.transformations.euler_matrix(*rot))
    m.apply_translation(c); add(m,mat,bone)
# --- legs / boots
for s,side in [(1,'l'),(-1,'r')]:
    x=0.13*s
    cyl((x,0.72,0),0.105,0.085,0.46,"trousers",f"hip_{side}")       # thigh
    cyl((x,0.32,0),0.082,0.062,0.4,"trousers",f"knee_{side}")        # shin
    cyl((x,0.17,0),0.075,0.068,0.24,"dark_leather",f"ankle_{side}")  # boot shaft
    box((x,0.045,0.07),(0.13,0.09,0.3),"dark_leather",f"ankle_{side}")# boot foot
    box((x,0.1,0.19),(0.135,0.05,0.06),"leather",f"ankle_{side}")     # toe cap
    torus((x,0.27,0),0.078,0.018,"leather",f"ankle_{side}")           # boot strap
# --- torso: tunic, coat skirt, chest, belt, straps
cyl((0,1.08,0),0.23,0.27,0.3,"coat","hips")          # coat skirt flare
cyl((0,1.24,0),0.205,0.235,0.34,"tunic","spine")     # waist tunic
ell((0,1.44,0),(0.26,0.24,0.19),"coat","chest")      # chest coat
ell((0,1.42,0.1),(0.17,0.2,0.12),"tunic","chest")    # tunic front
torus((0,1.13,0),0.235,0.035,"leather","hips")       # belt
box((0,1.13,0.24),(0.11,0.09,0.03),"brass","hips")   # buckle
box((0.05,1.38,0.19),(0.07,0.52,0.03),"leather","chest",rot=(0,0,0.6))   # diagonal strap
box((-0.05,1.38,0.19),(0.07,0.52,0.03),"leather","chest",rot=(0,0,-0.6))
ell((0,1.34,0.23),(0.045,0.06,0.03),"gem","chest")   # resonance gem pendant
box((0.3,1.02,-0.05),(0.2,0.26,0.12),"leather","hips",rot=(0,0.2,0.08))  # satchel
box((0.3,1.16,-0.05),(0.21,0.07,0.13),"dark_leather","hips",rot=(0,0.2,0.08))
# --- scarf
torus((0,1.6,0),0.15,0.055,"scarf","neck")
box((0.1,1.42,0.16),(0.13,0.34,0.04),"scarf","chest",rot=(0.15,0,0.12))  # scarf tail
# --- arms: shoulder pads, sleeves, bracers, hands
for s,side in [(1,'l'),(-1,'r')]:
    ell((0.26*s,1.57,0),(0.115,0.07,0.115),"leather",f"shoulder_{side}")       # fitted guard
    torus((0.26*s,1.52,0),0.1,0.016,"dark_leather",f"shoulder_{side}")
    cyl((0.4*s,1.47,0),0.085,0.07,0.34,"coat",f"shoulder_{side}",rot=(0,0,s*1.25))
    cyl((0.62*s,1.36,0),0.068,0.055,0.3,"coat",f"elbow_{side}",rot=(0,0,s*1.35))
    cyl((0.72*s,1.3,0),0.062,0.055,0.16,"leather",f"wrist_{side}",rot=(0,0,s*1.35))  # bracer
    ell((0.84*s,1.26,0),(0.045,0.07,0.035),"skin",f"wrist_{side}")           # palm
    for fi in range(4):
        cyl((0.9*s,1.21-fi*0.005,-0.03+fi*0.02),0.011,0.009,0.09,"skin",f"wrist_{side}",rot=(0,0,s*1.45))
    cyl((0.87*s,1.29,0.045),0.012,0.01,0.07,"skin",f"wrist_{side}",rot=(0.7,0,s*1.1))  # thumb
    ell((0.27*s,1.6,0.1),(0.04,0.04,0.03),"gem",f"shoulder_{side}")          # pauldron gem
# --- neck/head/face/hair
cyl((0,1.64,0),0.06,0.07,0.14,"skin","neck")
ell((0,1.83,0),(0.125,0.155,0.135),"skin","head",sub=4)      # head 7-head proportion
ell((0,1.75,0.06),(0.09,0.085,0.085),"skin","head")              # jaw/cheeks
ell((0,1.7,0.07),(0.035,0.03,0.035),"skin","head")               # chin
ell((0,1.82,0.13),(0.018,0.05,0.03),"skin","head")          # nose bridge
ell((0,1.775,0.145),(0.026,0.02,0.025),"skin","head")        # nose tip
for s in [1,-1]:
    ell((0.048*s,1.86,0.12),(0.024,0.018,0.012),"eye","head")
    ell((0.048*s,1.885,0.115),(0.028,0.012,0.014),"skin","head")  # eyelid       # eyes
    box((0.048*s,1.905,0.125),(0.055,0.011,0.016),"hair","head",rot=(0,0,s*-0.1))  # brows
    ell((0.125*s,1.82,0),(0.022,0.045,0.032),"skin","head")            # ears
ell((0,1.725,0.125),(0.032,0.011,0.014),"dark_leather","head")        # lips
ell((0,1.9,-0.025),(0.135,0.145,0.14),"hair","head",sub=4)            # hair mass
ell((0,1.99,-0.1),(0.065,0.065,0.065),"hair","head")                  # bun
for s in [1,-1]:
    cyl((0.125*s,1.74,-0.01),0.026,0.014,0.3,"hair","head",rot=(0.05,0,s*0.05))  # side locks
    ell((0.16*s,1.56,0.06),(0.025,0.04,0.025),"brass","head")       # hair beads
box((0,1.95,0.08),(0.16,0.04,0.08),"hair","head",rot=(0.5,0,0))        # fringe
# --- assemble buffers per material
blob=bytearray(); views=[]; accessors=[]; meshes=[]
def push(data, target=None):
    off=len(blob); blob.extend(data)
    while len(blob)%4: blob.append(0)
    views.append(BufferView(buffer=0,byteOffset=off,byteLength=len(data),target=target))
    return len(views)-1
def acc(view,ctype,count,typ,mn=None,mx=None):
    a=Accessor(bufferView=view,componentType=ctype,count=count,type=typ,min=mn,max=mx)
    accessors.append(a); return len(accessors)-1
from collections import defaultdict
bymat=defaultdict(list)
for m,mat,bone in parts: bymat[mat].append((m,bone))
total_tris=0
for mat,items in bymat.items():
    pos=[];nor=[];uv=[];joints=[];weights=[];idx=[];base=0
    for m,bone in items:
        v=(np.asarray(m.vertices,dtype=np.float64)-BW[bone]).astype(np.float32)  # bind-relative
        n=np.asarray(m.vertex_normals,dtype=np.float32)
        f=np.asarray(m.faces,dtype=np.uint32)
        pos.append(v);nor.append(n)
        uv.append(np.stack([(v[:,0]+v[:,2])*3.0,v[:,1]*3.0],axis=1).astype(np.float32))
        joints.append(np.tile(np.array([bone,0,0,0],dtype=np.uint16),(len(v),1)))
        weights.append(np.tile(np.array([1,0,0,0],dtype=np.float32),(len(v),1)))
        idx.append(f+base);base+=len(v);total_tris+=len(f)
    P=np.vstack(pos);N=np.vstack(nor);U=np.vstack(uv);J=np.vstack(joints);W=np.vstack(weights);I=np.vstack(idx).ravel()
    prim=Primitive(attributes=Attributes(POSITION=acc(push(P.tobytes(),34962),5126,len(P),"VEC3",P.min(0).tolist(),P.max(0).tolist()),
        NORMAL=acc(push(N.tobytes(),34962),5126,len(N),"VEC3"),
        TEXCOORD_0=acc(push(U.tobytes(),34962),5126,len(U),"VEC2"),
        JOINTS_0=acc(push(J.tobytes(),34962),5123,len(J),"VEC4"),
        WEIGHTS_0=acc(push(W.tobytes(),34962),5126,len(W),"VEC4")),
        indices=acc(push(I.tobytes(),34963),5125,len(I),"SCALAR"),material=list(MATS).index(mat))
    meshes.append(Mesh(name=mat,primitives=[prim]))
# inverse bind matrices (translation only)
ibm=[]
for p in BW:
    m=np.eye(4,dtype=np.float32); ibm.append(m.T.ravel())  # identity: verts bind-relative
ibm=np.array(ibm,dtype=np.float32)
ibm_acc=acc(push(ibm.tobytes()),5126,len(BONES),"MAT4")
# nodes: bones first then mesh nodes
nodes=[]
for i,(n,p,t) in enumerate(BONES):
    children=[j for j,(_,pp,_) in enumerate(BONES) if pp==i]
    nodes.append(Node(name=n,translation=list(t),children=children or None))
mesh_nodes=[]
for i,mat in enumerate(bymat):
    mesh_nodes.append(len(nodes)); nodes.append(Node(name="mesh_"+mat,mesh=i,skin=0))
root=len(nodes); nodes.append(Node(name="Wayfarer",children=[0]+mesh_nodes))
# animations idle/walk: rotate hips/arms/legs
def anim(name,keys):
    samplers=[];channels=[]
    times=np.array([k[0] for k in keys],dtype=np.float32)
    tacc=acc(push(times.tobytes()),5126,len(times),"SCALAR",[float(times.min())],[float(times.max())])
    for bone,rots in keys[0][1].items():
        vals=[]
        for _,pose in keys:
            ax,ang=pose[bone]; s=math.sin(ang/2)
            q=[0,0,0,math.cos(ang/2)]; q["xyz".index(ax)]=s; vals.append(q)
        vacc=acc(push(np.array(vals,dtype=np.float32).tobytes()),5126,len(vals),"VEC4")
        samplers.append(AnimationSampler(input=tacc,output=vacc,interpolation="LINEAR"))
        channels.append(AnimationChannel(sampler=len(samplers)-1,
            target=AnimationChannelTarget(node=B[bone],path="rotation")))
    return Animation(name=name,samplers=samplers,channels=channels)
idle=anim("idle",[(0,{"shoulder_l":("z",0.05),"shoulder_r":("z",-0.05),"chest":("x",0.0)}),
 (1.0,{"shoulder_l":("z",0.09),"shoulder_r":("z",-0.09),"chest":("x",0.03)}),
 (2.0,{"shoulder_l":("z",0.05),"shoulder_r":("z",-0.05),"chest":("x",0.0)})])
walk=anim("walk",[(0,{"hip_l":("x",0.55),"hip_r":("x",-0.55),"shoulder_l":("z",0.1),"shoulder_r":("z",-0.1)}),
 (0.4,{"hip_l":("x",-0.55),"hip_r":("x",0.55),"shoulder_l":("z",0.16),"shoulder_r":("z",-0.04)}),
 (0.8,{"hip_l":("x",0.55),"hip_r":("x",-0.55),"shoulder_l":("z",0.1),"shoulder_r":("z",-0.1)})])

# --- procedural PBR textures (original): fabric weave, leather grain, hair strands
from PIL import Image as PILImage
import io
def make_tex(kind, base):
    rng=np.random.default_rng(hash(kind)%9999); n=256
    img=np.zeros((n,n,3),dtype=np.float64)
    yy,xx=np.mgrid[0:n,0:n]
    if kind=="fabric":
        weave=((xx//2+yy//2)%2)*0.08+np.sin(xx*3.14)*0.03
        img[:]=np.array(base)*(0.92+weave[...,None])+rng.normal(0,0.012,(n,n,1))
    elif kind=="leather":
        grain=rng.normal(0,0.05,(n,n)); grain=np.cumsum(grain,0); grain/= (np.abs(grain).max()+1e-9)
        img[:]=np.array(base)*(0.9+grain[...,None]*0.18)
    elif kind=="hair":
        strands=np.sin(xx*1.9+np.sin(yy*0.05)*3)*0.16
        img[:]=np.array(base)*(1.0+strands[...,None])+rng.normal(0,0.01,(n,n,1))
    else:
        img[:]=np.array(base)*(0.97+rng.normal(0,0.015,(n,n,1)))
    buf=io.BytesIO(); PILImage.fromarray((np.clip(img,0,1)*255).astype(np.uint8)).save(buf,"PNG")
    return buf.getvalue()
TEXKIND={"coat":"fabric","tunic":"fabric","scarf":"fabric","trousers":"fabric",
 "leather":"leather","dark_leather":"leather","hair":"hair","skin":"skin"}

images=[];textures=[]
for name,(c,r,mt) in MATS.items():
    if name in TEXKIND:
        data=make_tex(TEXKIND[name],c[:3])
        images.append(Image(mimeType="image/png",bufferView=push(data),name=name+"_base"))
        textures.append(Texture(source=len(images)-1,name=name+"_tex"))
    else:
        textures.append(None)
tex_index={n:i for i,n in enumerate([n for n in MATS if n in TEXKIND])}
def mat_tex(name):
    return TextureInfo(index=tex_index[name]) if name in tex_index else None
g=GLTF2(asset=Asset(version="2.0",generator="ELARUNE CHAR-001 original builder"),
 scene=0,scenes=[Scene(nodes=[root])],nodes=nodes,meshes=meshes,
 materials=[Material(name=n,pbrMetallicRoughness=PbrMetallicRoughness(baseColorTexture=mat_tex(n),baseColorFactor=[1,1,1,1] if n in tex_index else [pow(x,2.2) if i<3 else x for i,x in enumerate(c)],roughnessFactor=r,metallicFactor=mt)) for n,(c,r,mt) in MATS.items()],images=images,textures=[t for t in textures if t],
 skins=[Skin(joints=list(range(len(BONES))),inverseBindMatrices=ibm_acc,skeleton=0)],
 animations=[idle,walk],accessors=accessors,bufferViews=views,
 buffers=[Buffer(byteLength=len(blob))])
OUT.parent.mkdir(parents=True,exist_ok=True)
g.set_binary_blob(bytes(blob)); g.save_binary(str(OUT))
print("wayfarer",OUT.stat().st_size,"bytes tris",total_tris,"materials",len(MATS),
 "sha256",hashlib.sha256(OUT.read_bytes()).hexdigest())
