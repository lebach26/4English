"""Sinh trang Hệ thống thiết kế Gaplai 0.2 từ cùng nguồn token."""
import os,sys,html
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import build_tokens as B
TOK=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'tokens_ds.css'),encoding='utf-8').read()
def lum(h):
    h=h.lstrip('#'); r,g,b=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    f=lambda c: c/12.92 if c<=0.03928 else ((c+0.055)/1.055)**2.4
    return 0.2126*f(r)+0.7152*f(g)+0.0722*f(b)
def cr(a,b):
    la,lb=lum(a),lum(b); return (max(la,lb)+0.05)/(min(la,lb)+0.05)
C=B.C
M=['light','dark','sepia']; MI={'light':0,'dark':1,'sepia':2}
def col(k,m): return C[k][MI[m]]
PAIRS=[("ink","bg","Chữ chính trên nền",4.5),("ink","surface","Chữ chính trên khối",4.5),("ink2","bg","Chữ phụ trên nền",4.5),("ink2","surface","Chữ phụ trên khối",4.5),
 ("ink2","raised","Chữ phụ trên lớp nổi",4.5),("accent","bg","Màu nhấn (chữ) trên nền",4.5),("accent","surface","Màu nhấn trên khối (nút viền trong tấm trượt)",4.5),
 ("accent","accentSoft","Màu nhấn trên nền nhạt",4.5),("onAccent","accent","Chữ trên nút chính",4.5),("danger","bg","Chữ xóa, lỗi trên nền",4.5),("danger","surface","Chữ xóa, lỗi trên khối",4.5),
 ("ink","okSoft","Chữ trên nút Nhớ",4.5),("ok","okSoft","Dấu tích trên nút Nhớ (đồ họa)",3),("ink","hl","Chữ trên dấu tô",4.5),("hlLine","hl","Gạch chân dấu tô (đồ họa)",3),
 ("onSnack","snack","Chữ trên thanh thông báo",4.5),("ink2","okSoft","Chữ phụ trên nền xanh nhạt",4.5),("inkFaint","bg","inkFaint (chỉ trang trí, không áp ngưỡng)",0)]
def ctable():
    rows=[]
    for a,b,lab,th in PAIRS:
        cells=[]
        for m in M:
            v=cr(col(a,m),col(b,m)); ok=(v>=th) if th else None
            cls='' if ok is None else (' class="pass"' if ok else ' class="fail"')
            cells.append(f'<td class="num"{cls}>{v:.2f}</td>')
        rows.append(f'<tr><td>{lab}</td><td><code>{a}</code> / <code>{b}</code></td><td class="num">{"—" if not th else str(th).replace(".",",")+":1"}</td>{"".join(cells)}</tr>')
    return '\n'.join(rows)
def colortable():
    out=[]
    for k,v in C.items():
        sw=''.join(f'<span class="sw" style="background:{v[i]}" title="{v[i]}"></span>' for i in range(3))
        out.append(f'<tr><td><code>{k}</code></td><td>{html.escape(v[3])}</td><td class="num">{sw}</td><td class="num">{v[0]}</td><td class="num">{v[1]}</td><td class="num">{v[2]}</td></tr>')
    return '\n'.join(out)
FAM={B.UI:'var(--font-ui)',B.RD:'var(--font-read)',B.IPA:'var(--font-ipa)',B.MONO:'var(--font-mono)'}
def typetable():
    out=[]
    samples={"display":"Hôm nay","wordL":"negotiate","headline":"Bạn nhớ 4 trên 5 từ","word":"negotiate","title":"Mở bài","titleS":"Gặp lại 5 từ","body":"thương lượng, đàm phán","bodyStrong":"Remote work, five years on","bodyS":"Gặp lại bằng chính câu bạn đã đọc.","label":"Đọc tiếp","callout":"từ 3 bài bạn đã đọc","caption":"worknotes.example · 6 ngày trước","overline":"Đọc tiếp","tab":"Sổ từ","readTitle":"Remote work, five years on","readBody":"Employees now negotiate their working hours.","readCard":"Last spring, the company rolled out a policy.","readQuote":"Managers were reluctant at first.","readSmall":"Most prefer a flexible schedule.","readExample":"negotiate a contract","ipa":"/nɪˈɡoʊʃieɪt/","code":"const res = await fetch(url);"}
    for k,v in B.T.items():
        st=f"font-family:{FAM[v[0]]};font-size:{v[1]}px;line-height:{v[2]}px;font-weight:{v[3]};letter-spacing:{v[4]}em"
        if k=="overline": st+=";text-transform:uppercase"
        if k=="readExample": st+=";font-style:italic"
        out.append(f'<tr><td><code>{k}</code></td><td class="num">{v[1]} / {v[2]} · {v[3]}</td><td>{html.escape(v[0])}</td><td>{html.escape(v[5])}</td><td><div class="tspec" style="{st}">{html.escape(samples[k])}</div></td></tr>')
    return '\n'.join(out)
def simple(d,unit='px'):
    return ' '.join(f'<span class="kv"><code>{k}</code> {v}{unit if isinstance(v,(int,float)) else ""}</span>' for k,v in d.items())
def motiontable():
    return '\n'.join(f'<tr><td><code>{k}</code></td><td class="num">{v[0]} ms</td><td><code>{v[1]}</code> ({", ".join(str(x) for x in B.EASE[v[1]])})</td></tr>' for k,v in B.MOTION.items())
ICONS=[("back","chevron-left"),("x","x"),("chev","chevron-right"),("search","search"),("plus","plus"),("check","check"),("aa","a-large-small"),("gear","settings"),("today","calendar-check"),("book","book-open"),("clock","clock"),("share","share"),("link","link"),("clip","clipboard"),("download","download"),("wifi","wifi-off (khi ngoại tuyến)"),("device","smartphone"),("chart","chart-column"),("ban","ban"),("lock","lock"),("info","info"),("alert","triangle-alert"),("trash","trash-2"),("doc","file-text"),("trans","languages"),("refresh","rotate-cw"),("ext","external-link"),("sparkle","sparkles"),("more","ellipsis"),("play","play (tô đặc)"),("pause","pause (tô đặc)")]
def icontable():
    rows=[]
    for i in range(0,len(ICONS),3):
        cells=''.join(f'<td><code>{a}</code></td><td>{b}</td>' for a,b in ICONS[i:i+3])
        cells+='<td></td><td></td>'*(3-len(ICONS[i:i+3]))
        rows.append('<tr>'+cells+'</tr>')
    return '\n'.join(rows)
CHECK='<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12l5 5 9-10"/></svg>'
AGAIN='<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12a9 9 0 11-3-6.7L21 8"/><path d="M21 3v5h-5"/></svg>'
PLUS='<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>'
LINK='<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M10 14a4 4 0 005.7 0l3-3a4 4 0 00-5.7-5.7l-1 1"/><path d="M14 10a4 4 0 00-5.7 0l-3 3a4 4 0 005.7 5.7l1-1"/></svg>'
ALERT='<svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3.5l9 16h-18z"/><path d="M12 10v4M12 17h.01"/></svg>'
CHEV='<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M9 6l6 6-6 6"/></svg>'
GEAR='<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1L7 17M17 7l2.1-2.1"/></svg>'
def fav(l,c,size=34): return f'<span class="fav" style="background:{c};width:{size}px;height:{size}px">{l}</span>'
PAGE=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'ds_template.html'),encoding='utf-8').read()
out=PAGE.replace('{{TOKENS}}',TOK).replace('{{CONTRAST}}',ctable()).replace('{{COLORS}}',colortable()).replace('{{TYPE}}',typetable())
out=out.replace('{{SPACE}}',simple(B.SPACE)).replace('{{RADIUS}}',simple(B.RADIUS)).replace('{{BORDER}}',simple(B.BORDER)).replace('{{SIZE}}',simple(B.SIZE)).replace('{{MOTION}}',motiontable()).replace('{{ICONS}}',icontable())
out=out.replace('{{FAVS}}',''.join(f'<span class="favdemo">{fav(chr(65+i),c,34)}<code>{c}</code></span>' for i,c in enumerate(B.FAV)))
for k,v in {'CHECK':CHECK,'AGAIN':AGAIN,'PLUS':PLUS,'LINK':LINK,'ALERT':ALERT,'CHEV':CHEV,'GEAR':GEAR}.items(): out=out.replace('{{'+k+'}}',v)
out=out.replace('{{FAV_W}}',fav('W','#3D6B8F')).replace('{{FAV_W20}}',fav('W','#3D6B8F',22)).replace('{{FAV_D20}}',fav('D','#5B6B3D',22)).replace('{{FAV_H20}}',fav('H','#2F7A69',22))
assert '{{' not in out, out[out.index('{{'):out.index('{{')+40]
open('/home/claude/he-thong-thiet-ke.html','w',encoding='utf-8').write(out)
print('ok',len(out))
