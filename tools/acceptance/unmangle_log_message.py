# Finds which source message a cp950-mangled verify log line came from.
# usage (from the repo root): python tools/acceptance/unmangle_log_message.py CODE <stderr.log or combined.log> [dir ...]
# The verify logs pass UTF-8 through a cp950 console: the Chinese text is lost, but the Han characters that survive
# are a subsequence of the deterministic cp950 reading of the UTF-8 bytes. Candidates are ranked by that.
import sys, io, re, glob, os
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
code = sys.argv[1]
log = open(sys.argv[2], 'rb').read().decode('utf-8', 'replace')
dirs = sys.argv[3:] or ['scripts']
pat = re.compile(r'"%s",\s*"([^"]*)"' % re.escape(code))


def han(text):
    return ''.join(c for c in text if '一' <= c <= '鿿')


def mangle(text):
    return han(text.encode('utf-8').decode('cp950', 'replace'))


def subsequence(small, big):
    it = iter(big)
    return all(c in it for c in small)


targets = set()
for m in re.finditer(re.escape(code) + r'[^"\\]{1,80}', log):
    t = han(m.group(0))
    if t:
        targets.add(t)
print('targets:', sorted(targets)[:8])
print('self-check:', mangle('NO_DEPARTURE：隊伍尚不能出發'))
seen = set()
found = []
for d in dirs:
    for f in glob.glob(os.path.join(d, '**', '*.gd'), recursive=True):
        if f in seen:
            continue
        seen.add(f)
        try:
            text = open(f, encoding='utf-8').read()
        except Exception:
            continue
        for n, line in enumerate(text.splitlines(), 1):
            for m in pat.finditer(line):
                msg = m.group(1)
                g = mangle('%s：%s' % (code, msg))
                for t in targets:
                    if subsequence(t, g) and len(g) <= len(t) * 6 + 4:
                        found.append((len(g) - len(t), f, n, msg))
if not found:
    # The message is not written next to its code: try every string literal that holds Han text.
    literal = re.compile(r'"([^"]*[一-鿿][^"]*)"')
    for f in sorted(seen):
        try:
            text = open(f, encoding='utf-8').read()
        except Exception:
            continue
        for n, line in enumerate(text.splitlines(), 1):
            for m in literal.finditer(line):
                g = mangle('：' + m.group(1)) # the separator's last byte pairs with the message's first
                for t in targets:
                    if subsequence(t, g) and len(g) <= len(t) * 6 + 4:
                        found.append((len(g) - len(t), f, n, m.group(1)))
found.sort()
for extra, f, n, msg in found[:30]:
    print('%d %s:%d %s' % (extra, f, n, msg))
print('matches', len(found))
