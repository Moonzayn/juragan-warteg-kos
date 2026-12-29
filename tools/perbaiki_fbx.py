# Membetulkan skala (100x) dan sumbu posisi FBX paket environment.
# Pakai: python3 -I tools/perbaiki_fbx.py FOLDER_KELUARAN fbx/*.fbx
import struct,sys,zlib
def read(d,off,v):
    wide=v>=7500
    fmt='<QQQ' if wide else '<III'; n=struct.calcsize(fmt)
    end,cnt,plen=struct.unpack_from(fmt,d,off); off+=n
    nl=d[off]; off+=1; name=d[off:off+nl].decode('latin1'); off+=nl
    if end==0: return None,off
    props=[]; p=off
    for _ in range(cnt):
        t=chr(d[p]); p+=1
        if t in 'YCIFDL':
            f={'Y':'<h','C':'<?','I':'<i','F':'<f','D':'<d','L':'<q'}[t]; props.append((t,struct.unpack_from(f,d,p)[0],p)); p+=struct.calcsize(f)
        elif t in 'SR':
            l=struct.unpack_from('<I',d,p)[0]; p+=4; props.append((t,d[p:p+l],p)); p+=l
        else:
            al,enc,cl=struct.unpack_from('<III',d,p); p+=12; props.append((t,al,p)); p+=cl
    off+=plen; kids=[]
    while off<end:
        k,off=read(d,off,v)
        if k is None: break
        kids.append(k)
    return (name,props,kids),end
import struct,sys,zlib,math
def nodes(d):
    v=struct.unpack_from('<I',d,23)[0]; off=27
    while off<len(d)-200:
        n,off=read(d,off,v)
        if n is None: break
        yield n
def arr(d,prop):
    _,al,p=prop; enc,cl=struct.unpack_from('<II',d,p-8); raw=d[p:p+cl]
    if enc: raw=zlib.decompress(raw)
    return struct.unpack('<%dd'%al,raw)
def p70(n):
    for k in n[2]:
        if k[0]=='Properties70':
            return {x[1][0][1]:x[1][4:] for x in k[2] if x[0]=='P'}
    return {}
def rot(v,r):
    x,y,z=v
    for i,a in enumerate(r):
        a=math.radians(a); c,s=math.cos(a),math.sin(a)
        if i==0: y,z=c*y-s*z, s*y+c*z
        elif i==1: x,z=c*x+s*z, -s*x+c*z
        else: x,y=c*x-s*y, s*x+c*y
    return x,y,z
keluaran=sys.argv[1]
for path in sys.argv[2:]:
    d=bytearray(open(path,'rb').read())
    top={n[0]:n for n in nodes(bytes(d))}
    objs=top['Objects'][2]
    geo={o[1][0][1]:o for o in objs if o[0]=='Geometry'}
    mod={o[1][0][1]:o for o in objs if o[0]=='Model'}
    link={}; parent={}
    for c in top['Connections'][2]:
        a,b=c[1][1][1],c[1][2][1]
        if a in geo and b in mod: link[b]=a
        if a in mod: parent[a]=b
    lo=[1e9]*3; hi=[-1e9]*3; nested=sum(1 for a,b in parent.items() if b in mod)
    for mid,m in mod.items():
        pr=p70(m)
        g=lambda k,df:[x[1] for x in pr[k]] if k in pr else df
        t=g(b'Lcl Translation',[0,0,0]); s=g(b'Lcl Scaling',[1,1,1]); r=g(b'Lcl Rotation',[0,0,0]); pre=g(b'PreRotation',[0,0,0])
        # Pemandangan disusun (x, tinggi, dalam). Balok 8 titik memakai sumbu itu apa adanya;
        # silinder/bola dibuat tegak sumbu Z, jadi rotasi -90 tetap dipakai.
        nt=[t[0]/100,-t[2]/100,t[1]/100]
        if b'Lcl Translation' in pr:
            for x,val in zip(pr[b'Lcl Translation'],nt): struct.pack_into('<d',d,x[2],val)
        if b'Lcl Scaling' in pr:
            for x in pr[b'Lcl Scaling']: struct.pack_into('<d',d,x[2],x[1]/100)
        if mid in link and b'Lcl Rotation' in pr:
            for k in geo[link[mid]][2]:
                if k[0]=='Vertices' and k[1][0][1]==24:
                    r=[0,0,0]
                    for x in pr[b'Lcl Rotation']: struct.pack_into('<d',d,x[2],0.0)
        if mid in link:
            for k in geo[link[mid]][2]:
                if k[0]=='Vertices':
                    vs=arr(bytes(open(path,'rb').read()),k[1][0])
                    for i in range(0,len(vs),3):
                        p=[vs[i+j]*s[j]/100 for j in range(3)]
                        p=rot(rot(p,r),pre); p=[p[j]+nt[j] for j in range(3)]
                        for j in range(3): lo[j]=min(lo[j],p[j]); hi[j]=max(hi[j],p[j])
    name=path.split('/')[-1]
    open(keluaran+'/'+name,'wb').write(d)
    print(name[:-4],'ukuran',[round(hi[j]-lo[j],2) for j in range(3)],'pusat',[round((hi[j]+lo[j])/2,2) for j in range(3)],'bertingkat',nested)
