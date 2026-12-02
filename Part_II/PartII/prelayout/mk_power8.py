import random, sys
# average power over 10 clock cycles, same 12 input vectors for every design
# usage: python mk_power8.py base|simd mode period_ns out.spice
d, mode, T, out = sys.argv[1], int(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
simd = d == 'simd'
r = random.Random(7)
vec = [(r.randrange(256), r.randrange(256), r.randrange(2)) for _ in range(12)]
def pwl(f):
    s, prev = 'pwl(0 0', 0
    for k, v in enumerate(vec):
        t = k*T + 0.1*T; val = 1.8*f(v); s += f' {t:.4f}n {prev:.1f} {t+0.02:.4f}n {val:.1f}'; prev = val
    return s + ')'
tag = 'baseline' if not simd else f'simd-mode{mode}'
L = [f'* power: {tag}, T = {T} ns, same 12 vectors for baseline / simd mode0 / simd mode1',
     '* vectors (A, B, C0): ' + ' '.join(f'{a:02X}+{b:02X}+{c}' for a,b,c in vec),
     '.include TSMC_180nm.txt', '.include ' + ('top_cla8.spice' if simd else 'top_cla8_base.spice'), '',
     'vsupply VDD GND 1.8', f'vclock CLK GND pulse(0 1.8 {0.5*T}n 10p 10p {0.5*T-0.01:.4f}n {T}n)']
for i in range(8): L.append(f'va{i} A{i} GND ' + pwl(lambda v, i=i: (v[0] >> i) & 1))
for i in range(8): L.append(f'vb{i} B{i} GND ' + pwl(lambda v, i=i: (v[1] >> i) & 1))
L.append('vc0 C0 GND ' + pwl(lambda v: v[2]))
if simd: L.append(f'vsimd SIMD GND {1.8*mode}')
ports = 'A7 A6 A5 A4 A3 A2 A1 A0 B7 B6 B5 B4 B3 B2 B1 B0 C0' + (' SIMD' if simd else '') + ' CLK Q7 Q6 Q5 Q4 Q3 Q2 Q1 Q0 QCOUT0 QCOUT VDD GND'
L.append(f'x_top {ports} ' + ('TOP_CLA8' if simd else 'TOP_CLA8_BASE'))
L += ['', '.control', 'set hcopypscolor = 1', 'set color0 = white', 'set color1 = black', 'set color2 = blue', 'set color3 = red',
      'set color4 = green', 'set color5 = orange', 'set color6 = purple', 'set color7 = brown', 'set xbrushwidth = 2',
      f'tran 1p {14*T:.3f}n',
      f'set curplottitle= Dhyey-Bhalala-2025102024-P2-outputs-{tag}',
      'plot v(CLK) v(Q0)+2 v(Q3)+4 v(QCOUT0)+6 v(Q4)+8 v(Q7)+10 v(QCOUT)+12',
      '* average power over 10 full clock cycles',
      f'meas tran iavg AVG i(vsupply) from={T}n to={11*T:.3f}n',
      'let pavg = -1.8*iavg', 'print pavg',
      f'set curplottitle= Dhyey-Bhalala-2025102024-P2-power-{tag}',
      "plot -i(vsupply)*1000 ylabel 'supply current (mA)'", '.endc', '.end']
open(out, 'w').write('\n'.join(L) + '\n'); print('wrote', out)
