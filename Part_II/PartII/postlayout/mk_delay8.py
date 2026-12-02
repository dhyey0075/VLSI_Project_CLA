import sys
# worst case delay of the full registered 8 bit adder (handout 3 and 4a):
# A=0xFF B=0x00, C0 goes 0 -> 1. delay = clock falling edge (start of evaluate) -> sum node at the output flop input
# usage: python mk_delay8.py base|simd mode pre|post out.spice
d, mode, where, out = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]
simd = d == 'simd'
T = 4.0
if where == 'pre':
    s7, s3 = 'x_top.x_hi.s3', 'x_top.x_lo.s3'
else:
    s7, s3 = 'x_top.x_lay.hi/s3/X', 'x_top.x_lay.lo/s3/X'
vec = [(0xFF, 0, 0), (0xFF, 0, 1), (0xFF, 0, 0), (0xFF, 0, 1)]
def pwl(f):
    s, prev = 'pwl(0 0', 0
    for k, v in enumerate(vec):
        t = k*T + 0.1*T; val = 1.8*f(v); s += f' {t:.3f}n {prev:.1f} {t+0.02:.3f}n {val:.1f}'; prev = val
    return s + ')'
tag = 'baseline' if not simd else f'simd-mode{mode}'
L = [f'* {where}layout worst case delay, {tag}: A=0xFF B=0x00, C0 0->1 (vector 1)',
     '* trigger = CLK falling (PHI rises, domino starts evaluating), target = S7 (S3 in mode 1) before the output flop',
     '.include TSMC_180nm.txt', '.include ' + ('top_cla8.spice' if simd else 'top_cla8_base.spice'), '',
     'vsupply VDD GND 1.8', f'vclock CLK GND pulse(0 1.8 {T/2}n 10p 10p {T/2-0.01}n {T}n)']
for i in range(8): L.append(f'va{i} A{i} GND ' + pwl(lambda v, i=i: (v[0] >> i) & 1))
for i in range(8): L.append(f'vb{i} B{i} GND ' + pwl(lambda v, i=i: (v[1] >> i) & 1))
L.append('vc0 C0 GND ' + pwl(lambda v: v[2]))
if simd: L.append(f'vsimd SIMD GND {1.8*mode}')
ports = 'A7 A6 A5 A4 A3 A2 A1 A0 B7 B6 B5 B4 B3 B2 B1 B0 C0' + (' SIMD' if simd else '') + ' CLK Q7 Q6 Q5 Q4 Q3 Q2 Q1 Q0 QCOUT0 QCOUT VDD GND'
L.append(f'x_top {ports} ' + ('TOP_CLA8' if simd else 'TOP_CLA8_BASE'))
tgt = s7 if (mode == 0 or not simd) else s3
L += ['', '.control', 'set hcopypscolor = 1', 'set color0 = white', 'set color1 = black', 'set color2 = blue', 'set color3 = red',
      'set color4 = green', 'set color5 = orange', 'set color6 = purple', 'set color7 = brown', 'set xbrushwidth = 2',
      f'tran 1p {3*T}n',
      f'meas tran tpd TRIG v(CLK) VAL=0.9 FALL=2 TARG v({tgt}) VAL=0.9 FALL=1',
      f'meas tran tp_s3 TRIG v(CLK) VAL=0.9 FALL=2 TARG v({s3}) VAL=0.9 FALL=1',
      f'set curplottitle= Dhyey-Bhalala-2025102024-P2-{where}-delay-{tag}',
      f'plot v(CLK) v(C0)+2 v({s3})+4 v({s7})+6 xlimit {1.9*T}n {2.3*T}n', '.endc', '.end']
open(out, 'w').write('\n'.join(L) + '\n'); print('wrote', out)
