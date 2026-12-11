from pathlib import Path
import struct, zipfile, xml.etree.ElementTree as ET
root=Path(__file__).resolve().parents[1]
desc=ET.parse(root/'modDesc.xml').getroot()
assert desc.findtext('version')=='0.1.0.0'
paths=[e.attrib['filename'] for e in desc.findall('./extraSourceFiles/sourceFile')]
assert len(paths)==len(set(paths))
# Original simple 256px BGRA DDS icon, generated at build (no vendor assets).
n=256
header=struct.pack('<31I',124,0x100F,n,n,n*4,0,0,*([0]*11),32,0x41,0,32,0xff0000,0xff00,0xff,0xff000000,0x1000,0,0,0,0)
pixels=bytearray()
for y in range(n):
    for x in range(n):
        # angular white wrench-like diagonal mark on dark teal
        shaft=abs(x+y-254)<15 and 55<x<205 and 55<y<205
        head=(x-186)**2+(y-68)**2<37**2 and not (x>186 and y<68)
        handle=(x-68)**2+(y-186)**2<21**2
        color=(233,239,235,255) if shaft or head or handle else (78,92,28,255)
        pixels.extend(color)
out=root/'dist';out.mkdir(exist_ok=True)
target=out/'FS25_ModFixes.zip'
with zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED) as z:
    def put(name,data):
        i=zipfile.ZipInfo(name,date_time=(2026,12,11,0,0,0));i.compress_type=zipfile.ZIP_DEFLATED;z.writestr(i,data)
    for name in ['modDesc.xml',*paths]:put(name,(root/name).read_bytes())
    put('icon.dds',b'DDS '+header+pixels)
with zipfile.ZipFile(target) as z:
    assert z.testzip() is None and set(z.namelist())==set(['modDesc.xml','icon.dds',*paths])
print(target)
