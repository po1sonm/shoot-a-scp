"""Update only client cinematic code on the reviewed main. Preserve unknown binary data."""
import argparse, uuid, sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'cinema/EventHorizon'))
from package import read_chunks, name, u, strings, refs, encode, unpack_columns, columns, normal, word, string
import subprocess
BASE='f5ed2f618ba91fa7a891bf6fd47621d0ab45f633'
CHANGED={'CaptureTiming','CaptureAudio','CaptureStages','CaptureAnomaly','CaptureRig','CaptureUI','Develop','CaptureDice'}
EXTRA=['EventHorizon','NegativesA','NegativesB','PrintPhotos']
PLACE='SCPPhoto_Cinematic.rbxl'

def git(path):
    return subprocess.check_output(['git','show',BASE+':'+path],cwd=ROOT)

def append(blob,NEW,index):
    changes=CHANGED if index==0 else set()
    chunks = list(read_chunks(blob))
    instance, = [b for typ,b,_ in chunks if typ==b'INST' and name(b)=='ModuleScript']
    module = u(instance)
    offset = 9+u(instance,4)
    count = u(instance,offset)
    ids = refs(instance[offset+4:],count)
    assert count==53+index and instance[offset+4:]==encode(ids)
    props = {name(b):b for typ,b,_ in chunks if typ==b'PROP' and u(b)==module}
    names = [k.decode() for k in strings(props['Name'][9+len('Name'):],count)]
    assert NEW not in names and CHANGED.issubset(names)
    prnt, = [b for t,b,_ in chunks if t==b'PRNT']
    n = u(prnt,1)
    assert n==u(blob,20) and not prnt[0]
    children = refs(prnt[5:5+4*n],n)
    parents = refs(prnt[5+4*n:],n)
    assert prnt[5:]==encode(children)+encode(parents) and len(set(children))==n
    new_id = max(children)+1
    at = children.index(ids[names.index('MetallicFrame')])
    parent = parents[at]
    assert all(parents[children.index(ids[names.index(k)])]==parent for k in CHANGED)
    children.insert(at+1,new_id)
    parents.insert(at+1,parent)
    key = uuid.uuid5(uuid.NAMESPACE_URL,'scp-photo/continuity/'+NEW)
    unique = key.bytes
    for typ, data, _ in chunks:
        if typ == b'PROP' and name(data)=='UniqueId':
            raw = data[9+u(data,4):]
            assert unique not in unpack_columns(raw,len(raw)//16)
    labels = {'Name':NEW.encode(), 'Source':(ROOT/'src'/(NEW+'.luau')).read_bytes(),
              'ScriptGuid':('{'+str(key).upper()+'}').encode()}
    def add_property(data):
        prop = name(data)
        start = 9+u(data,4)
        buf = data[start:]
        if data[start-1] in (1,28):
            values = strings(buf,count)
            if prop=='Source':
                for script in changes:
                    path = 'src/'+script+'.luau'
                    slot = names.index(script)
                    assert normal(values[slot]) == normal(git(path)), script
                    values[slot] = (ROOT/path).read_bytes()
            return data[:start]+b''.join(map(string,values+[labels.get(prop,b'')]))
        fields = unpack_columns(buf,count)
        value = {'Capabilities':bytes(8),'DefinesCapabilities':bytes(1),
                 'HistoryId':bytes(16),'UniqueId':unique,'SourceAssetId':bytes(7)+b'\1'}[prop]
        assert len(value)==len(fields[0]) and columns(fields)==buf
        return data[:start]+columns(fields+[value])
    parts = [blob[:20]+word(n+1)+blob[24:32]]
    for typ,b,raw in chunks:
        if typ==b'INST' and u(b)==module:
            changed=instance[:offset]+word(count+1)+encode(ids+[new_id])
        elif typ==b'PROP' and u(b)==module:
            changed=add_property(b)
        elif typ==b'PRNT':
            changed=b'\0'+word(n+1)+encode(children)+encode(parents)
        else:
            parts.append(raw)
            continue
        # A zero compressed length denotes a verbatim Roblox binary chunk.
        parts.append(typ+word(0)+word(len(changed))+word(0)+changed)
    out=b''.join(parts)
    final=list(read_chunks(out))
    assert len(chunks)==len(final)
    assert all(a[0]==b[0] for a,b in zip(chunks,final))
    keep=sum(a[2]==b[2] for a,b in zip(chunks,final))
    assert len(chunks)-keep==len(props)+2
    print('Verbatim chunks', keep, '/',len(chunks), 'Added module',new_id,'parent',parent)
    return out

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    target=parser.parse_args().output
    if not __debug__ or target.exists() or target.resolve()==(ROOT/PLACE).resolve():
        raise SystemExit('Run with assertions and an unused output path')
    result=git(PLACE)
    for index,module in enumerate(EXTRA):
        result=append(result,module,index)
    with target.open('xb') as f:
        f.write(result)
