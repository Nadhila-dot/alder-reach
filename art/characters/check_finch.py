"""Reject changes to approved face data, skin binds, head hierarchy or groom."""
import sys,struct,json
from pathlib import Path

def outfit(doc, data):
    """The tie is a disconnected island at the start of the outfit vertex buffer."""
    node=next(n for n in doc['nodes'] if n['name']=='Outfit')
    primitive,=doc['meshes'][node['mesh']]['primitives']
    attrs=primitive['attributes']
    idx=primitive['indices']
    assert doc['accessors'][idx]['componentType']==5123
    points=list(struct.iter_unpack('<fff',data(attrs['POSITION'])))
    tie=[i for i,p in enumerate(points) if p[1]>1.54]
    count=len(tie)
    assert count and tie==list(range(count))
    island,body={},{}
    for k,i in attrs.items():
        a=doc['accessors'][i]
        v=doc['bufferViews'][a['bufferView']]
        assert 'byteStride' not in v and not a.get('byteOffset') and a['count']==len(points)
        stride,rem=divmod(v['byteLength'],len(points))
        assert not rem
        buf=data(i)
        island[k],body[k]=buf[:stride*count],buf[stride*count:]
    faces=list(struct.iter_unpack('<HHH',data(idx)))
    assert all(max(t)<count or min(t)>=count for t in faces)
    island['indices']=b''.join(struct.pack('<HHH',*t) for t in faces if max(t)<count)
    body['indices']=[t for t in faces if min(t)>=count]
    return island,body,attrs|{'indices':idx},count


def restore_tie(approved, candidate):
    """Undo global decimation's effect on the clasp, preserving the body triangles."""
    def read(path):
        raw=Path(path).read_bytes()
        size=struct.unpack_from('<I',raw,12)[0]
        doc=json.loads(raw[20:20+size])
        def view(v):
            start=size+28+v.get('byteOffset',0)
            return raw[start:start+v['byteLength']]
        buffers=[view(v) for v in doc['bufferViews']]
        return doc,buffers,outfit(doc,lambda i:buffers[doc['accessors'][i]['bufferView']])
    ref,_,(tie,_,layout,n)=read(approved)
    doc,buffers,(_,body,attrs,old)=read(candidate)
    assert attrs.keys()==layout.keys()
    assert doc['skins'][0]['joints']==ref['skins'][0]['joints']
    delta=n-old
    body['indices']=b''.join(struct.pack('<HHH',a+delta,b+delta,c+delta) for a,b,c in body['indices'])
    for k,i in attrs.items():
        a=doc['accessors'][i]
        base=ref['accessors'][layout[k]]
        assert (a['type'],a['componentType'])==(base['type'],base['componentType'])
        buf=tie[k]+body[k]
        buffers[a['bufferView']]=buf
        if k=='indices':
            a['count']=len(buf)//2
        else:
            a['count']+=delta
        if k=='POSITION':
            xyz=list(zip(*struct.iter_unpack('<fff',buf)))
            a['min']=list(map(min,xyz))
            a['max']=list(map(max,xyz))
    binary=bytearray()
    for v,buf in zip(doc['bufferViews'],buffers):
        v['byteOffset']=len(binary)
        v['byteLength']=len(buf)
        binary.extend(buf)
        binary.extend(bytes(-len(binary)%4))
    doc['buffers'][0]['byteLength']=len(binary)
    meta=json.dumps(doc,separators=(',',':')).encode()
    meta+=b' '*(-len(meta)%4)
    header=struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(binary),len(meta),b'JSON')
    Path(candidate).write_bytes(header+meta+struct.pack('<I4s',len(binary),b'BIN\x00')+binary)
    if locked(approved)!=locked(candidate):raise ValueError('Portrait lock failed')


def locked(path):
    raw=Path(path).read_bytes()
    size=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+size])
    def data(i):
        a=doc['accessors'][i]
        v=doc['bufferViews'][a['bufferView']]
        start=size+28+v.get('byteOffset',0)
        return raw[start:start+v['byteLength']]
    result={'PonytailTie':outfit(doc,data)[0]}
    nodes=doc['nodes']
    skin=doc['skins'][0]
    matrix=data(skin['inverseBindMatrices'])
    for index,num in enumerate(skin['joints']):
        node=nodes[num]
        if node['name'].startswith(('Arm','Elbow','Hand','Index','Mid','Thumb','Pinky','Ring')):continue
        result[node['name']]=(node,matrix[64*index:64*(index+1)])
    for n in nodes:
        key=n['name']
        if key in ['Eyes','Features','FinchDetail','GroomBase','GroomBody','GroomWisp']:
            result[key]=[(p.get('material'),{k:data(a) for k,a in (p['attributes']|{'indices':p['indices']}).items()}) for p in doc['meshes'][n['mesh']]['primitives']]
    assert 'Features' in result and 'GroomWisp' in result
    return result

if __name__=='__main__':
    a,b=map(locked,sys.argv[1:3])
    diff=[k for k in a.keys()|b.keys() if a.get(k)!=b.get(k)]
    if diff:raise SystemExit('Locked parts changed: '+', '.join(diff))
    print('Locked meshes, joints and inverse bind matrices match',len(a))
