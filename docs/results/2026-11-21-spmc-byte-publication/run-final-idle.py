"""Run one latency subprocess at a time; each four-policy cell has balanced order."""
import argparse
import hashlib
import itertools
import json
from pathlib import Path
import random
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--binary', type=Path, required=True)
parser.add_argument('--output', type=Path, required=True)
parser.add_argument('--placements', nargs='+', default=['2,4,6,8,10','0,10,12,14,2'])
parser.add_argument('--readers', nargs='+', type=int, default=[1,4])
parser.add_argument('--samples', type=int, default=1024)
parser.add_argument('--warmup', type=int, default=128)
parser.add_argument('--idle-us', type=int, default=50)
parser.add_argument('--seed', type=int, default=20261121)
args = parser.parse_args()
binary = args.binary.resolve(strict=True)
sha = hashlib.sha256(binary.read_bytes()).hexdigest()
rng = random.Random(args.seed)
names = ['record','sealed','folded','inline']
# Rotate a Williams design; each policy occupies each order position once.
orders = [[names[(x+k)%4] for x in [0,1,3,2]] for k in range(4)]
cells = [(tuple(map(int,p.split(',')))[:n+1],sz,b) for p,n,sz,b in itertools.product(args.placements,args.readers,[4,508],[1,16])]
if len(set(cells)) != len(cells):
    parser.error('choose distinct CPU placements and reader counts for each run')
cell_orders = {c:rng.sample(orders,len(orders)) for c in cells}
with args.output.open('x') as out:
    for rep in range(4):
        for cell in rng.sample(cells,len(cells)):
            cpus,sz,b = cell
            for pos,policy in enumerate(cell_orders[cell][rep]):
                cmd = [str(binary),'--policy',policy,'--cpus',','.join(map(str,cpus)),'--bytes',str(sz),'--burst',str(b),'--rounds',str(args.samples),'--warmup',str(args.warmup),'--idle-us',str(args.idle_us)]
                result = subprocess.run(cmd,text=True,capture_output=True,timeout=35)
                if result.returncode:
                    raise RuntimeError((cmd,result.stderr))
                row = json.loads(result.stdout)
                assert row['prefault'] is True
                assert row['bytes']==sz and row['policy']==policy and tuple(row['cpus'])==cpus and row['burst']==b
                assert (row['rounds'],row['warmup'],row['idle_us'],row['readers'])==(args.samples,args.warmup,args.idle_us,len(cpus)-1)
                first,last = row['first_reader_ns'],row['last_reader_ns']
                for name in ('p50','p95','p99','max'):
                    assert 0 <= first[name] <= last[name]
                for bound in (first,last):
                    assert bound['p50'] <= bound['p95'] <= bound['p99'] <= bound['max']
                row.update(binary_sha256=sha,repetition=rep+1,order_position=pos+1,seed=args.seed)
                print(json.dumps(row,separators=(',',':')),file=out,flush=True)
        print(f'round {rep+1}/4',flush=True)
