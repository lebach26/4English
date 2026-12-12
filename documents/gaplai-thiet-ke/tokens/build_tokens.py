"""Nguồn token duy nhất của Gaplai (quyết định #76).
Chạy: python3 build_tokens.py  → sinh tokens.json, app_tokens.dart, tokens_hifi.css, tokens_proto.css
Mọi trang HTML và mã Flutter lấy giá trị từ đây; không sửa tay ở nơi khác."""
import json, os
HERE=os.path.dirname(os.path.abspath(__file__))
VERSION="0.2"
# ---------------- màu: (light, dark, sepia, vai trò) ----------------
C={
 "bg":        ("#FFFFFF","#1C1C1E","#F6EEDC","Nền màn hình"),
 "surface":   ("#F7F6F3","#2A2A2C","#EDE2C9","Khối, thẻ, tấm trượt, ô nhập, nút trung tính"),
 "raised":    ("#FFFFFF","#343436","#F6EEDC","Lớp nổi trên surface: nghĩa đang chọn, khung bản dịch"),
 "code":      ("#F1EFEA","#242426","#EDE2C9","Nền khối mã trong bài"),
 "ink":       ("#222222","#E8E6E3","#3B2F25","Chữ chính"),
 "ink2":      ("#6B6B6B","#A3A19D","#6E5D4B","Chữ phụ, IPA, nguồn bài, nhãn thanh dưới chưa chọn"),
 "inkFaint":  ("#9A9893","#7C7A76","#8C7B66","CHỈ trang trí đi kèm chữ (mũi tên hàng cài đặt). Không dùng cho chữ, không mang nghĩa riêng"),
 "rule":      ("#ECE9E3","#38383B","#DCCFB2","Đường kẻ, viền khối, tay nắm (trang trí)"),
 "accent":    ("#BD4235","#F08A7E","#AD3B2F","Hành động chính, liên kết hệ thống, tiến độ, lựa chọn"),
 "onAccent":  ("#FFFFFF","#1C1C1E","#FFFFFF","Chữ trên nền accent"),
 "accentSoft":("#FCECE9","#3D2522","#F5DCD2","Nền nhạt: câu đang tra, lựa chọn, viền tập trung nhẹ"),
 "hl":        ("#FFF1C2","#4A3A12","#F7D98C","Nền dấu tô (từ đã lưu)"),
 "hlPressed": ("#FFE08A","#6B5419","#F0C65A","Dấu tô khi đang chạm hoặc đang mở bảng tra"),
 "hlLine":    ("#B7791F","#E0A93B","#9A6414","Gạch chân liền của dấu tô"),
 "ok":        ("#2E7D4F","#5DBB7E","#2E7D4F","Nhớ, thành công (biểu tượng, vạch)"),
 "onOk":      ("#FFFFFF","#1C1C1E","#FFFFFF","Chữ trên nền ok"),
 "okSoft":    ("#E6F2EA","#1E3326","#E3EAD6","Nền nhạt cho trạng thái thành công, nút Nhớ"),
 "danger":    ("#8E2A1F","#FFB4AB","#8E2A1F","Chỉ cho xóa và lỗi; luôn kèm chữ"),
 "onDanger":  ("#FFFFFF","#1C1C1E","#FFFFFF","Chữ trên nền danger"),
 "snack":     ("#2B2B2D","#E8E6E3","#3B2F25","Nền thanh thông báo (tương phản ngược)"),
 "onSnack":   ("#F2F1EE","#1C1C1E","#F6EEDC","Chữ trên thanh thông báo"),
 "infoHl":    ("#E3EEFF","#1E3357","#E3EEFF","Bản 1 (F20), khai báo sẵn, chưa dùng"),
 "infoLine":  ("#2F6BD9","#6EA8FF","#2F6BD9","Bản 1 (F20), khai báo sẵn, chưa dùng"),
}
SCRIM={"scrim":("rgba(20,15,10,.10)","rgba(0,0,0,.30)","rgba(40,25,10,.10)"),
       "scrimStrong":("rgba(20,15,10,.32)","rgba(0,0,0,.55)","rgba(40,25,10,.32)")}
FAV=["#3D6B8F","#5B6B3D","#7A4E8C","#8C6A3D","#2F7A69","#5A5A8C","#8C4A5E","#7A5A2E"]
# ---------------- chữ ----------------
UI="Be Vietnam Pro"; RD="Literata"; IPA="Noto Sans"; MONO="JetBrains Mono"
T={ # tên: (họ, cỡ, dòng, đậm, giãn em, dùng cho)
 "display":  (UI,30,36,700,-0.02,"Tiêu đề màn (Hôm nay, Sổ từ, Lịch sử, Cài đặt…), tiêu đề màn giới thiệu"),
 "wordL":    (UI,28,34,700,-0.015,"Từ ở mặt sau thẻ Gặp lại, đầu Chi tiết mục từ"),
 "headline": (UI,24,30,700,-0.01,"Tiêu đề kết thúc lượt, Xong bài"),
 "word":     (UI,24,30,600,-0.01,"Từ trong bảng tra"),
 "title":    (UI,20,26,600,0,"Tiêu đề tấm trượt, hộp thoại; nghĩa ở mặt sau thẻ"),
 "titleS":   (UI,17,24,600,0,"Tiêu đề khối (Đọc tiếp, Gặp lại), tiêu đề bài trong thẻ"),
 "body":     (UI,16,24,400,0,"Nghĩa tiếng Việt, nội dung chung"),
 "bodyStrong":(UI,16,22,600,0,"Tiêu đề hàng danh sách (bài, từ)"),
 "bodyS":    (UI,15,22,400,0,"Chữ mặc định trong khối, mô tả"),
 "label":    (UI,15,20,600,0,"Chữ trên nút"),
 "callout":  (UI,14,20,400,0,"Chữ phụ, gợi ý, viên chữ"),
 "caption":  (UI,13,18,400,0,"Nguồn bài, thời gian, siêu dữ liệu"),
 "overline": (UI,12,16,600,0.06,"Nhãn nhóm viết hoa (ĐỌC TIẾP, HÔM NAY, ĐỘNG TỪ)"),
 "tab":      (UI,12,16,500,0,"Nhãn thanh dưới"),
 "readTitle":(RD,26,34,600,-0.005,"Tiêu đề bài trong màn đọc"),
 "readBody": (RD,18,29,400,0,"Bài đọc (người dùng chỉnh 16–24; dòng 1,62)"),
 "readCard": (RD,22,33,400,0,"Câu gốc trên thẻ Gặp lại"),
 "readQuote":(RD,17,26,400,0,"Câu trích trong thẻ Đọc tiếp, câu gốc ở Chi tiết mục từ"),
 "readSmall":(RD,16,25,400,0,"Câu gốc thu nhỏ ở mặt sau thẻ"),
 "readExample":(RD,14,20,400,0,"Ví dụ trong bảng tra (nghiêng)"),
 "ipa":      (IPA,14,20,400,0,"Phiên âm IPA"),
 "code":     (MONO,13,20,400,0,"Khối mã trong bài"),
}
TYPE_SIZES=sorted({v[1] for v in T.values()}|{11,16,17,18,19,20,21,22,23,24})  # cỡ hợp lệ trong mockup (cỡ đọc chỉnh được)
# ---------------- khoảng, bo, viền, độ nổi, kích thước ----------------
SPACE={"s0":2,"s1":4,"s2":8,"s3":12,"s4":16,"s5":20,"s6":24,"s7":32,"s8":40,"s9":48,"s10":56}
RADIUS={"mark":3,"sm":10,"control":12,"inner":16,"card":20,"large":24,"pill":999}
BORDER={"hairline":1,"control":1.5,"mark":2,"focus":2}
ELEV={ # light, dark
 "e0":("none","none","Mọi khối trong trang: không bóng; tách nền bằng surface"),
 "e1":("0 -1px 0 var(--a-rule), 0 -8px 24px rgba(20,15,10,.06)","0 -1px 0 var(--a-rule)","Tấm trượt (đổ lên trên)"),
 "e2":("0 6px 20px rgba(20,15,10,.14), 0 1px 3px rgba(20,15,10,.08)","0 6px 20px rgba(0,0,0,.45)","Thứ nổi trên nội dung: nút nổi, hộp thoại, hộp tra nổi (LK-02), gợi ý tại chỗ"),
}
SIZE={"touchMin":48,"button":50,"buttonSm":40,"field":52,"topbar":48,"nav":58,"fab":58,"icon":24,"iconS":18,"iconXs":15,"play":40,"gutter":20,"readerMax":680}
# ---------------- chuyển động ----------------
EASE={"standard":[0.2,0,0,1],"decelerate":[0.05,0.7,0.1,1],"accelerate":[0.3,0,0.8,0.15],"linear":[0,0,1,1]}
MOTION={ # ms, easing
 "press":(100,"standard"),"fast":(150,"standard"),"base":(200,"standard"),
 "sheetIn":(260,"decelerate"),"sheetOut":(200,"accelerate"),
 "pushIn":(280,"decelerate"),"pushOut":(220,"accelerate"),"tab":(150,"standard"),
 "flipHalf":(120,"standard"),"cardAdvance":(200,"decelerate"),
 "snackIn":(180,"decelerate"),"snackOut":(120,"accelerate"),"saveMark":(220,"decelerate"),
 "progress":(120,"linear"),"reduced":(120,"linear"),
}
HOLD={"snack":5000,"snackScreenReader":8000,"toast":2400,"enterSlowNotice":8000,"skeletonLoop":1600}

def as_json():
    return {"version":VERSION,"source":"tokens/build_tokens.py",
     "color":{k:{"light":v[0],"dark":v[1],"sepia":v[2],"role":v[3]} for k,v in C.items()},
     "scrim":{k:{"light":v[0],"dark":v[1],"sepia":v[2]} for k,v in SCRIM.items()},
     "faviconPalette":FAV,
     "type":{k:{"family":v[0],"size":v[1],"line":v[2],"weight":v[3],"tracking":v[4],"use":v[5]} for k,v in T.items()},
     "space":SPACE,"radius":RADIUS,"border":BORDER,
     "elevation":{k:{"light":v[0],"dark":v[1],"use":v[2]} for k,v in ELEV.items()},
     "size":SIZE,"easing":EASE,
     "motion":{k:{"ms":v[0],"easing":v[1]} for k,v in MOTION.items()},"hold":HOLD}

def kebab(k):
    out=""
    for ch in k:
        out+=("-"+ch.lower()) if ch.isupper() else ch
    return out.replace("ink2","ink-2")
VARNAME={"inkFaint":"ink-3","hlPressed":"hl-press"}  # tên CSS cũ được giữ để không vỡ mockup
def cvar(k): return "--a-"+VARNAME.get(k,kebab(k))
def block(sel,idx,extra=""):
    lines=[f"  {cvar(k)}:{v[idx]};" for k,v in C.items()]
    lines+=[f"  --a-{kebab(k).replace('scrim-strong','scrim2')}:{v[idx]};" for k,v in SCRIM.items()]
    if idx<2: lines+=[f"  --a-e1:{ELEV['e1'][idx]};",f"  --a-e2:{ELEV['e2'][idx]};"]
    return sel+"{\n"+"\n".join(lines)+extra+"\n}"
def common_vars():
    r=[f"  --r-{k}:{v}px;" for k,v in RADIUS.items()]
    m=[f"  --m-{kebab(k)}:{v[0]}ms;" for k,v in MOTION.items()]
    e=[f"  --ease-{k}:cubic-bezier({','.join(str(x) for x in v)});" for k,v in EASE.items()]
    return "\n"+"\n".join(r+m+e)
def css(target):
    head=f"/* === TOKENS {VERSION} — sinh tự động từ tokens/build_tokens.py, không sửa tay === */\n"
    if target=="hifi":
        return head+block(".app",0,common_vars())+"\n"+block(".dark .app",1)+"\n"+block(".app.kem,.dark .app.kem",2)+"\n/* === HẾT TOKENS === */"
    elif target=="ds":
        dark=block(":root:not([data-theme=\"light\"]) .tk",1)
        return head+block(".tk",0,common_vars())+"\n@media (prefers-color-scheme: dark){\n"+dark+"\n}\n"+block(":root[data-theme=\"dark\"] .tk",1)+"\n"+block(".tk.kem,:root .tk.kem",2)+"\n/* === HẾT TOKENS === */"
    else:
        return head+block(".app",0,common_vars())+"\n"+block(".app[data-mode=\"dark\"],.rdark",1)+"\n"+block(".rlight",0)+"\n"+block(".sepia",2)+"\n/* === HẾT TOKENS === */"

def dart():
    def col(h):
        if h.startswith("#"): return "Color(0xFF"+h[1:].upper()+")"
        return "/* "+h+" */ Color(0x00000000)"
    names=list(C.keys())
    o=["// SINH TỰ ĐỘNG từ tokens/build_tokens.py (bản "+VERSION+"). Không sửa tay.","import 'package:flutter/material.dart';","",
       "@immutable","class AppColors extends ThemeExtension<AppColors> {",
       "  const AppColors({"+", ".join("required this."+n for n in names)+", required this.scrim, required this.scrimStrong});"]
    o+=[f"  final Color {n};" for n in names]+["  final Color scrim, scrimStrong;",""]
    for idx,mode in enumerate(["light","dark","sepia"]):
        def rgba(s):
            a=s[s.index("(")+1:s.index(")")].split(","); r,g,b,al=int(a[0]),int(a[1]),int(a[2]),float(a[3])
            return f"Color.fromRGBO({r}, {g}, {b}, {al})"
        args=", ".join(f"{n}: {col(C[n][idx])}" for n in names)
        o.append(f"  static const {mode} = AppColors({args}, scrim: {rgba(SCRIM['scrim'][idx])}, scrimStrong: {rgba(SCRIM['scrimStrong'][idx])});")
    o+=["","  @override","  AppColors copyWith() => this;","  @override",
        "  AppColors lerp(ThemeExtension<AppColors>? other, double t) => t < 0.5 ? this : (other as AppColors);","}",""]
    o.append("const List<Color> kFaviconPalette = ["+", ".join(col(c) for c in FAV)+"];")
    o.append("/// Ô chữ cái của nguồn bài: màu = kFaviconPalette[hash(tên miền gốc) % 8]; chữ trắng, chữ cái đầu tên miền, viết hoa.")
    o+=["","class AppType {","  AppType._();"]
    fam={UI:"BeVietnamPro",RD:"Literata",IPA:"NotoSans",MONO:"JetBrainsMono"}
    for k,v in T.items():
        it=", fontStyle: FontStyle.italic" if k=="readExample" else ""
        o.append(f"  static const {k} = TextStyle(fontFamily: '{fam[v[0]]}', fontSize: {v[1]}, height: {round(v[2]/v[1],4)}, fontWeight: FontWeight.w{v[3]}, letterSpacing: {round(v[4]*v[1],3)}{it});")
    o+=["}","","class AppSpace {","  AppSpace._();"]+[f"  static const double {k} = {v};" for k,v in SPACE.items()]+["}",""]
    o+=["class AppRadius {","  AppRadius._();"]+[f"  static const double {k} = {v};" for k,v in RADIUS.items()]+["}",""]
    o+=["class AppSize {","  AppSize._();"]+[f"  static const double {k} = {v};" for k,v in SIZE.items()]+["}",""]
    o+=["class AppMotion {","  AppMotion._();"]
    for k,v in EASE.items(): o.append(f"  static const Curve {k} = Cubic({v[0]}, {v[1]}, {v[2]}, {v[3]});")
    for k,v in MOTION.items(): o.append(f"  static const Duration {k} = Duration(milliseconds: {v[0]}); // {v[1]}")
    for k,v in HOLD.items(): o.append(f"  static const Duration hold{k[0].upper()+k[1:]} = Duration(milliseconds: {v});")
    o+=["  /// Khi MediaQuery.disableAnimations: mọi chuyển động dùng reduced (120 ms, chỉ đổi độ mờ).","}",""]
    o+=["class AppElevation {","  AppElevation._();",
        "  static const e1Light = [BoxShadow(color: Color.fromRGBO(20, 15, 10, .06), offset: Offset(0, -8), blurRadius: 24)];",
        "  static const e2Light = [BoxShadow(color: Color.fromRGBO(20, 15, 10, .14), offset: Offset(0, 6), blurRadius: 20), BoxShadow(color: Color.fromRGBO(20, 15, 10, .08), offset: Offset(0, 1), blurRadius: 3)];",
        "  static const e2Dark = [BoxShadow(color: Color.fromRGBO(0, 0, 0, .45), offset: Offset(0, 6), blurRadius: 20)];","}"]
    return "\n".join(o)+"\n"

if __name__=="__main__":
    json.dump(as_json(),open(os.path.join(HERE,"tokens.json"),"w",encoding="utf-8"),ensure_ascii=False,indent=1)
    open(os.path.join(HERE,"app_tokens.dart"),"w",encoding="utf-8").write(dart())
    open(os.path.join(HERE,"tokens_hifi.css"),"w",encoding="utf-8").write(css("hifi"))
    open(os.path.join(HERE,"tokens_proto.css"),"w",encoding="utf-8").write(css("proto"))
    open(os.path.join(HERE,"tokens_ds.css"),"w",encoding="utf-8").write(css("ds"))
    print("ok", len(C),"màu",len(T),"kiểu chữ",len(MOTION),"chuyển động")
