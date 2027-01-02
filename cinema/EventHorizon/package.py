"""Package only Event Horizon into the exact Sector IV save used for this review.

Serializing the entire place introduces unrelated changes. Keep all other
classes, shared strings, scripts and opaque data verbatim. Intentionally refuse
an unknown baseline or an in-place write. Use the normal team build after approval.
"""
import argparse, struct, subprocess, itertools
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE = '39c420c8ad2012b2eb80fe9ad6798ae9c48270a3'
CHANGED = {'CaptureTiming', 'CaptureAudio', 'CaptureStages', 'CaptureAnomaly',
           'CaptureRig', 'CaptureUI', 'Develop'}
NEW = 'EventHorizon'
PLACE = 'SCPPhoto_Cinematic.rbxl'

def git(path):
    return subprocess.check_output(['git', 'show', BASE + ':' + path], cwd=ROOT)

def u(b, at=0):
    return struct.unpack_from('<I', b, at)[0]

def word(n):
    return struct.pack('<I', n)

def string(b):
    return word(len(b)) + b

def strings(data, n):
    values = []
    pos = 0
    for _ in range(n):
        l = u(data, pos)
        values.append(data[pos+4:pos+4+l])
        pos += 4+l
    assert pos == len(data)
    return values

def unpack_columns(b, n):
    assert len(b) % n == 0
    return list(map(bytes, zip(*(b[i:i+n] for i in range(0, len(b), n)))))

def columns(values):
    return b''.join(map(bytes, zip(*values)))

def refs(data, n):
    raw = [int.from_bytes(b, 'big') for b in unpack_columns(data, n)]
    return list(itertools.accumulate((x>>1) ^ -(x&1) for x in raw))

def encode(values):
    deltas = [v-w for v,w in zip(values,[0]+values)]
    return columns([((x<<1) ^ (x>>31)).to_bytes(4, 'big') for x in deltas])

def unpack_block(buf, size):
    # Input is the local Lune-generated place, which uses raw LZ4 blocks.
    pos, out = 0, bytearray()
    def length(n):
        nonlocal pos
        if n == 15:
            while True:
                k = buf[pos]
                pos += 1
                n += k
                if k != 255:
                    break
        return n
    while pos < len(buf):
        token = buf[pos]
        pos += 1
        literals = length(token >> 4)
        out.extend(buf[pos:pos+literals])
        pos += literals
        if pos == len(buf):
            break
        distance = int.from_bytes(buf[pos:pos+2], 'little')
        pos += 2
        assert 0 < distance <= len(out)
        n = length(token & 15) + 4
        run = out[len(out)-distance:len(out)-distance+n]
        out.extend((run * ((n + distance - 1)//distance))[:n])
        assert len(out) <= size
    assert len(out) == size
    return bytes(out)

def read_chunks(blob):
    assert blob[:16] == b'<roblox!\x89\xff\r\n\x1a\n\x00\x00'
    i = 32
    while i < len(blob):
        start = i
        typ, size, unc, reserved = struct.unpack_from('<4sIII', blob, i)
        assert not reserved
        i += 16+(size or unc)
        raw = blob[start:i]
        b = unpack_block(raw[16:],unc) if size else raw[16:]
        assert len(b) == unc
        yield typ, b, raw

def name(b):
    return b[8:8+u(b,4)].decode()

def normal(s):
    return s.decode('utf-8-sig').replace('\r','').rstrip()

def bake(blob):
    chunks = list(read_chunks(blob))
    instance, = [b for typ,b,_ in chunks if typ==b'INST' and name(b)=='ModuleScript']
    module = u(instance)
    offset = 9+u(instance,4)
    count = u(instance,offset)
    ids = refs(instance[offset+4:],count)
    assert count==53 and instance[offset+4:]==encode(ids)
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
    unique = bytes.fromhex('000023a70b49a2d604fdd8a98d2c971a')
    for typ, data, _ in chunks:
        if typ == b'PROP' and name(data)=='UniqueId':
            raw = data[9+u(data,4):]
            assert unique not in unpack_columns(raw,len(raw)//16)
    labels = {'Name':NEW.encode(), 'Source':(ROOT/'src/EventHorizon.luau').read_bytes(),
              'ScriptGuid':b'{FA634A40-C16A-42BB-A43C-CAB94A5C3BCD}'}
    def add_property(data):
        prop = name(data)
        start = 9+u(data,4)
        buf = data[start:]
        if data[start-1] in (1,28):
            values = strings(buf,count)
            if prop=='Source':
                for script in CHANGED:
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
    result=bake(git(PLACE))
    with target.open('xb') as f:
        f.write(result)
