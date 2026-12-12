"""So khớp token: mọi trang dùng đúng khối sinh từ build_tokens.py; không còn biến --a-* định nghĩa ở nơi khác."""
import json,re,sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE)
T=json.load(open(os.path.join(HERE,'tokens.json'),encoding='utf-8'))
targets={'hifi.html':'tokens_hifi.css','prototype.html':'tokens_proto.css'}
total_bad=0
for page,blockfile in targets.items():
    s=open(os.path.join(ROOT,page),encoding='utf-8').read()
    blk=open(os.path.join(HERE,blockfile),encoding='utf-8').read()
    ok_block=blk in s
    # biến --a-* định nghĩa ngoài khối sinh tự động
    rest=s.replace(blk,'')
    stray=re.findall(r'(--a-[a-z0-9-]+)\s*:\s*([^;}{]+)[;}]',rest)
    stray=[x for x in stray if not x[1].strip().startswith('var(')]
    # so giá trị màu trong khối với tokens.json
    bad=[]
    sel_mode=[('light',r'^\.app\{'),('dark',r'^(\.dark \.app|\.app\[data-mode="dark"\],\.rdark)\{'),('sepia',r'^(\.app\.kem,\.dark \.app\.kem|\.sepia)\{')]
    for mode,pat in sel_mode:
        m=re.search(pat+r'(.*?)\n\}',blk,re.S|re.M)
        decl=dict(re.findall(r'(--a-[a-z0-9-]+):([^;]+);',m.group(len(m.groups()))))
        for k,v in T['color'].items():
            name={'inkFaint':'ink-3','hlPressed':'hl-press'}.get(k,re.sub(r'([A-Z])',lambda x:'-'+x.group(1).lower(),k).replace('ink2','ink-2'))
            if decl.get('--a-'+name)!=v[mode]: bad.append((mode,k,decl.get('--a-'+name),v[mode]))
    print(f'{page}: khối token khớp tệp sinh = {ok_block}; giá trị lệch = {len(bad)}; biến --a-* định nghĩa ngoài khối = {len(stray)}')
    for x in bad[:5]: print('  lệch',x)
    for x in stray[:8]: print('  ngoài khối',x)
    total_bad+=len(bad)+len(stray)+(0 if ok_block else 1)
print('TỔNG LỆCH', total_bad)
sys.exit(1 if total_bad else 0)
