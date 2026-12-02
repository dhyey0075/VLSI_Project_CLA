import sys
# usage: mk_tb_adder8.py design(and|tg|base) mode(0|1) out.spice [title_q]
d, mode, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
sub = 'ADDER8_' + d.upper()
simd = '' if d == 'base' else (' SIMD' )
L = [f'* adder8 ({d}) worst case: A=0xFF B=0x00, C0 0->1' + ('' if d=='base' else f', SIMD_MODE={mode}'),
     '* no flops here, same setup as tb_adder4 (C0 through INV -> INV_X4, PHI evaluate from 0.5n)',
     '.include TSMC_180nm.txt', f'.include adder8_{d}.spice', '.include inv_x4.spice', '.include inv.spice', '',
     'vsupply VDD GND 1.8', 'vphi PHI GND pulse(0 1.8 0.5n 10p 10p 2n 4n)']
for i in range(8): L.append(f'va{i} A{i} GND 1.8')
for i in range(8): L.append(f'vb{i} B{i} GND 0')
if d != 'base': L.append(f'vsimd SIMD GND {1.8*mode}')
L += ['vc0 C0in GND pulse(0 1.8 1n 10p 10p 2n 4n)', 'x_d1 C0in C0x VDD GND INV', 'x_d2 C0x C0 VDD GND INV_X4', '']
ports = 'A7 A6 A5 A4 A3 A2 A1 A0 B7 B6 B5 B4 B3 B2 B1 B0 C0' + (' SIMD' if d!='base' else '') + ' PHI S7 S6 S5 S4 S3 S2 S1 S0 COUT0 COUT VDD GND'
L.append(f'x_add {ports} {sub}')
for i in range(8): L.append(f'x_ld{i} S{i} ld{i} VDD GND INV')
q = sys.argv[4] if len(sys.argv) > 4 else 'P2'
tag = 'baseline' if d=='base' else (f'{d}-mode{mode}')
L += ['', '.control', 'set hcopypscolor = 1', '* white page, black text and grid', 'set color0 = white', 'set color1 = black',
      'set color2 = blue', 'set color3 = red', 'set color4 = green', 'set color5 = orange', 'set color6 = purple', 'set color7 = brown',
      'set xbrushwidth = 2', 'tran 1p 4n', f'set curplottitle= Dhyey-Bhalala-2025102024-{q}-worstcase-{tag}',
      'plot v(C0) v(S0)+2 v(S3)+4 v(COUT0)+6 v(S4)+8 v(S7)+10 v(COUT)+12']
outs = range(8) if (mode == 0 or d=='base') else range(4)
for i in outs: L.append(f'meas tran tp_s{i} TRIG v(C0) VAL=0.9 RISE=1 TARG v(S{i}) VAL=0.9 FALL=1')
L.append('meas tran tp_cout0 TRIG v(C0) VAL=0.9 RISE=1 TARG v(COUT0) VAL=0.9 RISE=1')
if mode == 0 or d == 'base':
    L.append('meas tran tp_cout TRIG v(C0) VAL=0.9 RISE=1 TARG v(COUT) VAL=0.9 RISE=1')
    L.append('let tpd_max = max(max(max(tp_s0,tp_s1),max(tp_s2,tp_s3)),max(max(max(tp_s4,tp_s5),max(tp_s6,tp_s7)),tp_cout))')
else:
    L.append('let tpd_max = max(max(max(tp_s0,tp_s1),max(tp_s2,tp_s3)),tp_cout0)')
L += ['print tpd_max', 'meas tran iavg AVG i(vsupply) from=0.5n to=4n', 'let pavg = -1.8*iavg', 'print pavg', '.endc', '.end']
open(out, 'w').write('\n'.join(L) + '\n')
