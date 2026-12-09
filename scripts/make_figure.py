#!/usr/bin/env python3
"""Summary figure from the results tables of the Clean sources (no SEQC2 data, no distribution plots).

Reads docs/results-{hg008,trio,trio-cn,aviti}.md and writes docs/figure-summary.svg: recall and precision of
Mutect2 and Strelka2 against tumour read depth (depth x purity, log scale), SNVs and indels, one column per source.
Standard library only. Usage: python3 -I scripts/make_figure.py
"""
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = [
    ('GIAB HG008', 'results-hg008.md'),
    ('Ashkenazi trio, Illumina', 'results-trio.md'),
    ('Chinese trio, Illumina', 'results-trio-cn.md'),
    ('Ashkenazi trio, AVITI', 'results-aviti.md'),
]
ROWS = [('SNV', 'recall', 2), ('SNV', 'precision', 4), ('Indel', 'recall', 2), ('Indel', 'precision', 4)]
BLUE, ORANGE = '#257de0', '#f47230'            # categorical slots 1 and 2 (validated)
INK, INK2, GRID, SURFACE = '#191919', '#666666', '#e4e4e4', '#ffffff'


def parse(path):
    """-> {'SNVs': [(effective_depth, [mut_recall, str_recall, mut_prec, str_prec])], 'Indels': [...]}"""
    out, cur = {}, None
    for line in path.read_text().splitlines():
        if line.startswith('## '):
            cur = line[3:].strip()
            out[cur] = []
        elif cur and line.startswith('|') and re.match(r'\|\s*[\d.]+x', line):
            c = [x.strip() for x in line.strip('|').split('|')]
            depth, purity = float(c[0].rstrip('x')), float(c[1].rstrip('%')) / 100
            out[cur].append((depth * purity, [float(re.findall(r'[\d.]+', v)[0]) for v in c[2:6]]))
    return out


def main():
    data = [(name, parse(ROOT / 'docs' / f)) for name, f in SOURCES]
    pw, ph, ml, mt, gx, gy = 196, 118, 64, 74, 22, 34
    W = ml + len(data) * (pw + gx) + 6
    H = mt + len(ROWS) * (ph + gy) + 34
    xmin, xmax = math.log(1.2), math.log(80)
    X = lambda v, i: ml + i * (pw + gx) + (math.log(v) - xmin) / (xmax - xmin) * pw
    Y = lambda v, r: mt + r * (ph + gy) + ph - v * ph
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" '
         f'font-family="system-ui, sans-serif" font-size="10" role="img" aria-label="Recall and precision of Mutect2 and '
         f'Strelka2 against tumour read depth on four GIAB data sources">',
         f'<title>Somatic caller recall and precision against tumour read depth (depth x purity), Clean sources</title>',
         f'<rect width="{W}" height="{H}" fill="{SURFACE}"/>',
         f'<text x="{ml}" y="20" font-size="13" font-weight="600" fill="{INK}">Recall and precision fall with tumour read depth '
         f'(depth × purity), for both callers</text>',
         f'<text x="{ml}" y="35" fill="{INK2}">Each point is one depth and purity mixture; chr20; HG008 is the mean of three seeds, '
         f'the others one seed. Higher is better.</text>']
    # legend
    lx = ml
    s.append(f'<circle cx="{lx+5}" cy="50" r="4" fill="{BLUE}" stroke="{SURFACE}" stroke-width="1.5"/>'
             f'<text x="{lx+14}" y="53.5" fill="{INK}">Mutect2</text>'
             f'<path d="M{lx+80} 45.5 l4.5 4.5 l-4.5 4.5 l-4.5 -4.5z" fill="{ORANGE}" stroke="{SURFACE}" stroke-width="1.5"/>'
             f'<text x="{lx+90}" y="53.5" fill="{INK}">Strelka2</text>')
    for i, (name, _) in enumerate(data):
        s.append(f'<text x="{ml + i*(pw+gx) + pw/2}" y="{mt-8}" text-anchor="middle" font-weight="600" fill="{INK}">{name}</text>')
    for r, (vt, meas, off) in enumerate(ROWS):
        y0 = mt + r * (ph + gy)
        s.append(f'<text x="12" y="{y0 + ph/2}" transform="rotate(-90 12 {y0 + ph/2})" text-anchor="middle" fill="{INK}">'
                 f'{vt} {meas}</text>')
        for i, (name, d) in enumerate(data):
            key = 'SNVs' if vt == 'SNV' else 'Indels'
            x0 = ml + i * (pw + gx)
            for t in (0, 0.25, 0.5, 0.75, 1):
                y = Y(t, r)
                s.append(f'<line x1="{x0}" x2="{x0+pw}" y1="{y}" y2="{y}" stroke="{GRID}" stroke-width="1"/>')
                if i == 0:
                    s.append(f'<text x="{x0-6}" y="{y+3.5}" text-anchor="end" fill="{INK2}">{t:g}</text>')
            for tick in (2, 5, 10, 20, 50):
                s.append(f'<line x1="{X(tick,i)}" x2="{X(tick,i)}" y1="{y0+ph}" y2="{y0+ph+3}" stroke="{INK2}"/>')
                if r == len(ROWS) - 1:
                    s.append(f'<text x="{X(tick,i)}" y="{y0+ph+14}" text-anchor="middle" fill="{INK2}">{tick}x</text>')
            for eff, v in sorted(d[key]):
                m, st = v[off - 2], v[off - 1]
                s.append(f'<circle cx="{X(eff,i):.1f}" cy="{Y(m,r):.1f}" r="3.5" fill="{BLUE}" stroke="{SURFACE}" stroke-width="1.5"/>')
                cx, cy = X(eff, i), Y(st, r)
                s.append(f'<path d="M{cx:.1f} {cy-4.6:.1f} l4.6 4.6 l-4.6 4.6 l-4.6 -4.6z" fill="{ORANGE}" stroke="{SURFACE}" stroke-width="1.5"/>')
    s.append(f'<text x="{ml + len(data)*(pw+gx)/2 - gx/2}" y="{H-6}" text-anchor="middle" fill="{INK}">'
             f'Tumour read depth = depth × purity (log scale)</text>')
    s.append('</svg>')
    out = ROOT / 'docs' / 'figure-summary.svg'
    out.write_text('\n'.join(s) + '\n')
    print('wrote', out, f'{out.stat().st_size} bytes')


main()
