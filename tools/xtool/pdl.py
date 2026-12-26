#!/usr/bin/env python3
import sys, os, subprocess, concurrent.futures, urllib.request
url, out = sys.argv[1], sys.argv[2]
n = int(sys.argv[3]) if len(sys.argv) > 3 else 16
import re
hdr = subprocess.check_output(['curl','-sL','-r','0-0','-D','-','-o','/dev/null',url], text=True)
m = re.search(r'content-range:\s*bytes\s+0-0/(\d+)', hdr)
size = int(m.group(1))
print('size', size, flush=True)
chunk = (size + n - 1) // n
tmpdir = out + '.parts'
os.makedirs(tmpdir, exist_ok=True)
def get(i):
    a = i * chunk; b = min(size - 1, a + chunk - 1)
    if a > b: return None
    p = os.path.join(tmpdir, f'{i:04d}')
    for attempt in range(5):
        rc = subprocess.run(['curl','-sL','--retry','3','--max-time','1800','-r',f'{a}-{b}','-o',p,url]).returncode
        if rc == 0 and os.path.getsize(p) == b-a+1:
            return p
    raise RuntimeError(f'chunk {i} failed')
with concurrent.futures.ThreadPoolExecutor(max_workers=n) as ex:
    parts = list(ex.map(get, range(n)))
with open(out, 'wb') as w:
    for p in parts:
        if p:
            with open(p, 'rb') as f: 
                while True:
                    d = f.read(1<<20)
                    if not d: break
                    w.write(d)
print('done', os.path.getsize(out), flush=True)
