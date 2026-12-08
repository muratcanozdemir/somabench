"""Aggregate scores (and strata.tsv if present) into markdown tables.
Usage: python3 -I scripts/aggregate.py [RESULTS_DIR [TITLE]] > docs/results-X.md
Default: results/study, "HG008 chr20"."""
import collections, glob, statistics as st, sys

RES = sys.argv[1] if len(sys.argv) > 1 else 'results/study'
TITLE = sys.argv[2] if len(sys.argv) > 2 else 'HG008 chr20'

d = collections.defaultdict(int)
for f in glob.glob(f'{RES}/scores/*.tsv'):
    for l in open(f).read().split('\n')[1:]:
        if l:
            m, c, t, me, k, n = l.split('\t')
            d[(m, c, t, me, k)] += int(n)
seeds = sorted({int(k[0].rsplit('_s', 1)[1]) for k in d})
mixes = sorted({k[0].rsplit('_s', 1)[0] for k in d},
               key=lambda x: (-float(x.split("_")[0][1:]), -int(x.split('_')[1][1:])))

def vals(m, c, t, measure):
    out = []
    for s in seeds:
        i = f'{m}_s{s}'
        if measure == 'recall':
            tp = sum(d[(i, c, t, f'vaf{b}', 'tp')] for b in range(5))
            fn = sum(d[(i, c, t, f'vaf{b}', 'fn')] for b in range(5))
            out.append(tp / (tp + fn))
        else:
            tp, fp = d[(i, c, t, 'precision', 'tp')], d[(i, c, t, 'precision', 'fp')]
            if tp + fp:
                out.append(tp / (tp + fp))
    return out

def fmt(v):
    return 'n/a' if not v else (f'{st.mean(v):.2f}' if len(v) == 1 else f'{st.mean(v):.2f} ± {st.stdev(v):.2f}')

def label(m):
    dep, pur = m.split('_')
    return f'{dep[1:]}x', f'{pur[1:]}%'

print(f'# {TITLE} results (seeds {", ".join(map(str, seeds))})\n')
print(('One seed.' if len(seeds) == 1 else 'Mean ± standard deviation over seeds.') + ' Seeds share the same BAMs and the same truth variants, so the spread reflects read sampling only, not uncertainty over variants.\n')
for t, name in (('snps', 'SNVs'), ('indels', 'Indels')):
    print(f'## {name}\n')
    print('| Depth | Purity | Mutect2 recall | Strelka2 recall | Mutect2 precision | Strelka2 precision |')
    print('|---|---|---|---|---|---|')
    for m in mixes:
        dep, pur = label(m)
        print(f'| {dep} | {pur} | ' + ' | '.join(fmt(vals(m, c, t, me)) for me in ('recall', 'precision') for c in ('mutect2', 'strelka2')) + ' |')
    print()

try:
    s = collections.defaultdict(int)
    for l in open(f'{RES}/strata.tsv').read().split('\n')[1:]:
        if l:
            m, c, stt, k, n = l.split('\t')
            s[(m, c, stt, k)] = int(n)
    i = f'{mixes[0]}_s{seeds[0]}'
    n_rep = s[(i, 'mutect2', 'repeat', 'tp')] + s[(i, 'mutect2', 'repeat', 'fn')]
    n_oth = s[(i, 'mutect2', 'other', 'tp')] + s[(i, 'mutect2', 'other', 'fn')]
    print('## Indel recall by repeat context\n')
    print(f'Repeat: a homopolymer of 6+ bp, a 2-mer repeated 4+ times, or a 3-mer repeated 3+ times within 25 bp right of the variant. {n_rep} truth indels are in repeats and {n_oth} are not, so the "other" columns rest on {n_oth} variants.\n')
    print('| Depth | Purity | Mutect2 repeat | Mutect2 other | Strelka2 repeat | Strelka2 other |')
    print('|---|---|---|---|---|---|')
    for m in mixes:
        dep, pur = label(m)
        cells = []
        for c in ('mutect2', 'strelka2'):
            for ctx in ('repeat', 'other'):
                v = []
                for sd in seeds:
                    j = f'{m}_s{sd}'
                    tp, fn = s[(j, c, ctx, 'tp')], s[(j, c, ctx, 'fn')]
                    v.append(tp / (tp + fn) if tp + fn else 0)
                cells.append(fmt(v))
        print(f'| {dep} | {pur} | ' + ' | '.join(cells) + ' |')
    print()
except FileNotFoundError:
    pass
