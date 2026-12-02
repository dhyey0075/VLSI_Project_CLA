import random, sys
# self checking test of the full 8 bit circuit with flops
# usage: python mk_tb8.py design(simd|tg|base) period_ns n_random out.spice
d, T, NR, out = sys.argv[1], float(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
simd = d != 'base'
inc = {'simd': 'top_cla8.spice', 'tg': 'top_cla8_tg.spice', 'base': 'top_cla8_base.spice'}[d]
sub = {'simd': 'TOP_CLA8', 'tg': 'TOP_CLA8_TG', 'base': 'TOP_CLA8_BASE'}[d]
rnd = random.Random(2025)
# corner cases first (long carry chains, mode switches), then random ones
corners = [(0xFF,0x00,1),(0xFF,0x00,0),(0xFF,0x01,0),(0x0F,0x01,0),(0xF0,0x10,0),(0x80,0x80,0),(0xFF,0xFF,1),
           (0x00,0x00,0),(0x7F,0x01,0),(0xFF,0x00,1),(0x0F,0x00,1),(0x00,0x00,1),(0xAA,0x55,1),(0x55,0xAA,0)]
vec = []
for (a,b,c) in corners:
    for m in ([0,1,0] if simd else [0]): vec.append((a,b,c,m))
for _ in range(NR): vec.append((rnd.randrange(256), rnd.randrange(256), rnd.randrange(2), rnd.randrange(2) if simd else 0))
N = len(vec)
def expect(a,b,c,m):
    lo = (a&15)+(b&15)+c
    if m == 0:
        t = a+b+c; return t & 255, (lo>>4)&1, (t>>8)&1
    hi = (a>>4)+(b>>4)
    return (lo&15) | ((hi&15)<<4), (lo>>4)&1, (hi>>4)&1
def pwl(f):
    pts=['0 0']; prev=0
    for k,v in enumerate(vec):
        t=k*T+0.1*T; val=1.8*f(v); pts.append(f'{t:.4f}n {prev:.1f} {t+0.02:.4f}n {val:.1f}'); prev=val
    lines,cur=[],'pwl('
    for p in pts:
        if len(cur)+len(p)>100: lines.append(cur); cur='+ '
        cur+=p+' '
    lines.append(cur.rstrip()+')'); return '\n'.join(lines)
L=[f'* {d} 8 bit adder with flops, {N} vectors at T = {T} ns, checks every output and prints every wrong case',
   '* vector k changes at k*T + 0.1T, is checked at k*T + 2.3T (out of the output flops 1.5 cycles later)',
   '.include TSMC_180nm.txt', f'.include {inc}', '', 'vsupply VDD GND 1.8',
   f'vclock CLK GND pulse(0 1.8 {0.5*T}n 10p 10p {0.5*T-0.01:.4f}n {T}n)']
for i in range(8): L.append(f'va{i} A{i} GND '+pwl(lambda v,i=i:(v[0]>>i)&1))
for i in range(8): L.append(f'vb{i} B{i} GND '+pwl(lambda v,i=i:(v[1]>>i)&1))
L.append('vc0 C0 GND '+pwl(lambda v:v[2]))
if simd: L.append('vsimd SIMD GND '+pwl(lambda v:v[3]))
ports='A7 A6 A5 A4 A3 A2 A1 A0 B7 B6 B5 B4 B3 B2 B1 B0 C0'+(' SIMD' if simd else '')+' CLK Q7 Q6 Q5 Q4 Q3 Q2 Q1 Q0 QCOUT0 QCOUT VDD GND'
L.append(f'x_top {ports} {sub}')
def comp(n,vals): return f'compose {n} values '+' '.join(str(x) for x in vals)
E=[expect(*v) for v in vec]
L+=['','.control', comp('ain',[v[0] for v in vec]), comp('bin',[v[1] for v in vec]), comp('cin',[v[2] for v in vec]),
    comp('min',[v[3] for v in vec]), comp('es',[e[0] for e in E]), comp('ec0',[e[1] for e in E]), comp('ec',[e[2] for e in E]),
    f'tran 10p {(N+2.5)*T:.3f}n',
    'linearize '+' '.join(f'v(q{i})' for i in range(8))+' v(qcout0) v(qcout)',
    'let errs = 0','let weak = 0','let k = 0', f'while k lt {N}', f'  let idx = floor(({2.3*T:.4f} + k*{T}) * 1e-9 / 10e-12 + 0.5)']
for i in range(8): L.append(f'  let x{i} = v(q{i})[idx]')
L+=['  let y0 = v(qcout0)[idx]','  let y1 = v(qcout)[idx]',
    '  let gs = '+' + '.join(f'{1<<i}*(x{i} gt 0.9)' for i in range(8)),
    '  let g0 = y0 gt 0.9','  let g1 = y1 gt 0.9',
    '  let ws = es[k]','  let w0 = ec0[k]','  let w1 = ec[k]',
    '  let a = ain[k]','  let b = bin[k]','  let c = cin[k]','  let m = min[k]',
    '  if (gs ne ws) | (g0 ne w0) | (g1 ne w1)','    let errs = errs + 1',
    '    echo MISMATCH vector $&k : A=$&a B=$&b C0=$&c SIMD=$&m  expected S=$&ws cout0=$&w0 cout=$&w1  got S=$&gs cout0=$&g0 cout=$&g1','  end',
    '  let lo = '+' + '.join(f'(x{i} gt 0.3)*(x{i} lt 1.5)' for i in range(8))+' + (y0 gt 0.3)*(y0 lt 1.5) + (y1 gt 0.3)*(y1 lt 1.5)',
    '  if lo gt 0','    let weak = weak + 1','    echo WEAK LEVEL vector $&k','  end','  let k = k + 1','end',
    'echo','echo ===============================================', f'echo  {d}: checked {N} vectors at T = {T} ns',
    'echo  wrong answers      : $&errs','echo  weak output levels : $&weak','echo ===============================================','.endc','.end']
open(out,'w').write('\n'.join(L)+'\n'); print('wrote',out,N,'vectors')
