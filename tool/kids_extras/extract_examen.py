"""Trích NGUYÊN VĂN phụ trương 'BẢN XÉT MÌNH' (GA cấp I bài 31a) và các câu dùng cho tập xưng tội / rước lễ."""
import json, re, sys
src = sys.argv[1]
lines = open(src, encoding='utf-8').read().split('\n')

def norm(s):
    s = re.sub(r'-{3,}\s*lần', '', s)          # bỏ chỗ trống "------ lần" của mẫu in
    s = re.sub(r'\s+lần\s*$', '', s)             # "Con đã bỏ kinh sáng tối lần" (mẫu in thiếu gạch)
    s = re.sub(r'\s+', ' ', s).strip()
    return s

def split_items(body):
    # Các mục bắt đầu bằng "- "
    parts = re.split(r'(?:^|(?<=lần)|(?<=\?)|(?<=\.)|(?<=…))\s*-\s+', body)
    return [norm(p) for p in parts if norm(p)]

def find(prefix):
    for i, l in enumerate(lines):
        if l.strip().startswith(prefix):
            return i
    raise SystemExit('missing ' + prefix)

iA = find('A.XÉT MÌNH THEO 10 ĐIỀU RĂN')
iB = find('B. XÉT MÌNH THEO BỔN PHẬN')
iC = find('C. XÉT MÌNH THEO LUẬT YÊU THƯƠNG')
A, B, C = lines[iA + 1], lines[iB + 1], lines[iC + 1]

def sections(text, header_re):
    out = []
    heads = list(re.finditer(header_re, text))
    for k, m in enumerate(heads):
        end = heads[k + 1].start() if k + 1 < len(heads) else len(text)
        body = text[m.end():end]
        out.append((norm(m.group(0)).rstrip(' :'), body))
    return out

# A — 10 điều răn
closingA = None
secA = []
for title, body in sections(A, r'\d\. Lỗi điều r[^:]+:'):
    m = re.search(r'Xét mình rồi, .*$', body)
    if m:
        closingA = norm(m.group(0))
        body = body[:m.start()]
    items = [norm(x) for x in re.split(r'-\s*', body) if norm(x) and norm(x) != 'lần']
    secA.append({'title': title, 'items': items})

secB = []
for title, body in sections(B, r'\d\. Bổn phận [^:]+:'):
    items = [norm(x) for x in re.split(r'(?<=lần)\s*-\s*|^-\s*', body.strip()) if norm(x)]
    # mục "Con đã bỏ kinh sáng tối lần- Khi đọc kinh" bị dính: tách thêm theo "lần-"
    fixed = []
    for it in items:
        fixed += [norm(p) for p in re.split(r'\s+lần-\s*', it) if norm(p)]
    secB.append({'title': title, 'items': [x.lstrip('- ').strip() for x in fixed]})

# C — luật yêu thương: I. Sống cho Chúa ... II. Sống cho anh chị em ... 3. Tóm lại
mI = re.search(r'I\. Sống cho Chúa\.(.*?)II\. Sống cho anh chị em\.(.*?)3\. Tóm lại,(.*)$', C)
noteI = 'Chúa Giêsu dạy ta cầu nguyện và cảm tạ Chúa Cha.'
bodyI = mI.group(1).replace(noteI, '')
itemsI = [norm(x) for x in re.split(r'\s*\d\.\s+', bodyI) if norm(x)]
noteII = 'Chúa Giêsu dạy ta yêu mến và tôn trọng mọi người.'
bodyII = mI.group(2).replace(noteII, '')
p1 = re.search(r'1\. Yêu mến và tôn trọng mọi người\.(.*?)2\. Yêu mến và tôn trọng bản thân\.(.*)$', bodyII)
itemsII1 = [norm(x) for x in re.split(r'-\s+(?=[A-ZĐÔƠƯÂÊ])', p1.group(1)) if norm(x)]
itemsII2 = [norm(x) for x in re.split(r'-\s+(?=[A-ZĐÔƠƯÂÊ])', p1.group(2)) if norm(x)]
closingC = norm('3. Tóm lại,' + mI.group(3))
secC = [
    {'title': 'I. Sống cho Chúa.', 'note': noteI, 'items': itemsI},
    {'title': 'II. Sống cho anh chị em — 1. Yêu mến và tôn trọng mọi người.', 'note': noteII, 'items': itemsII1},
    {'title': 'II. Sống cho anh chị em — 2. Yêu mến và tôn trọng bản thân.', 'items': itemsII2},
]
out = {'A': secA, 'closingA': closingA, 'B': secB, 'C': secC, 'closingC': closingC}
json.dump(out, open(sys.argv[2], 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for k in ('A', 'B', 'C'):
    for s in out[k]:
        print(k, '|', s['title'], '|', len(s['items']))
        for it in s['items']:
            print('    -', it)
print('closingA:', closingA)
print('closingC:', closingC)
