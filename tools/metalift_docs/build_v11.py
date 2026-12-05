#!/usr/bin/env python3
"""Create Meta Lift V1.1 diagram companions from preserved V1.0 sources."""
from __future__ import annotations
import hashlib, json, re, xml.etree.ElementTree as ET
import argparse, sys
from datetime import date
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
D=ROOT/"docs/diagrams"
V=D/"verification"
TODAY=date.today().isoformat()
S={
 "UC":("ML-UC-01","Use Case Diagram","MetaLift_UseCase_v1.0","MetaLift_UseCase_v1.1"),
 "AC":("ML-AC-01","Activity Diagram","MetaLift_ActivityDiagram_v1.0","MetaLift_ActivityDiagram_v1.1"),
 "Class":("ML-CD-01","Class Diagram","MetaLift_ClassDiagram_v1.0","MetaLift_ClassDiagram_v1.1"),
 "SD":("ML-SD-01","Sequence Diagram","MetaLift_SequenceDiagram_v1.0","MetaLift_SequenceDiagram_v1.1")}

def pg(root,pid):
 return next(p for p in root.findall("diagram") if p.get("id")==pid)
def cm(p):
 return {x.get("id",""):x for x in p.findall("mxGraphModel/root/mxCell")}
def val(c,s): c.set("value",s)
def geom(c,x,y,w,h):
 g=c.find("mxGeometry")
 if g is None:g=ET.SubElement(c,"mxGeometry")
 g.attrib.update({"x":str(x),"y":str(y),"width":str(w),"height":str(h),"as":"geometry"})
def vertex(p,cid,value,style,x,y,w,h):
 if cid in cm(p):raise ValueError("duplicate "+cid)
 c=ET.SubElement(p.find("mxGraphModel/root"),"mxCell",{"id":cid,"value":value,"style":style,"vertex":"1","parent":"1"})
 ET.SubElement(c,"mxGeometry",{"x":str(x),"y":str(y),"width":str(w),"height":str(h),"as":"geometry"})
 return c
def edge(p,cid,source,target,label=""):
 style="edgeStyle=orthogonalEdgeStyle;orthogonalLoop=1;jettySize=auto;html=1;rounded=0;endArrow=block;endFill=1;strokeColor=#475569;strokeWidth=1.5;fontSize=12;fontStyle=1;fontColor=#334155;labelBackgroundColor=#FFFFFF;"
 c=ET.SubElement(p.find("mxGraphModel/root"),"mxCell",{"id":cid,"value":label,"style":style,"edge":"1","parent":"1","source":source,"target":target})
 ET.SubElement(c,"mxGeometry",{"relative":"1","as":"geometry"})
 return c
def setedge(p,cid,source,target,label=""):
 c=cm(p)[cid];c.attrib.update({"source":source,"target":target,"value":label})
 g=c.find("mxGeometry")
 if g is None:ET.SubElement(c,"mxGeometry",{"relative":"1","as":"geometry"})
 else:g.clear();g.attrib.update({"relative":"1","as":"geometry"})
def clear(p):
 r=p.find("mxGraphModel/root")
 for c in list(r.findall("mxCell")):
  if c.get("edge")=="1":r.remove(c)
def dstyle():return "rhombus;html=1;whiteSpace=wrap;fillColor=#FFFFFF;strokeColor=#475569;strokeWidth=1.5;fontColor=#0F172A;fontSize=13;fontStyle=1;"
def fstyle():return "ellipse;fillColor=#FFFFFF;strokeColor=#0F172A;strokeWidth=2;fontSize=25;fontStyle=1;"
def astyle():return "rounded=1;arcSize=18;html=1;whiteSpace=wrap;fillColor=#CCFBF1;strokeColor=#0F766E;strokeWidth=1.4;fontColor=#0F172A;fontSize=13;align=center;verticalAlign=middle;spacing=5;"
def nstyle():return "shape=note;whiteSpace=wrap;html=1;size=15;fillColor=#FEF3C7;strokeColor=#D97706;fontColor=#78350F;fontSize=11;align=left;verticalAlign=middle;spacing=5;"

def ac_updates(root):
 p=pg(root,"ac-02");c=cm(p);clear(p)
 pgmodel=p.find("mxGraphModel");pgmodel.set("pageWidth","1130");pgmodel.set("pageHeight","1620")
 for i,g in {"band":(0,0,1130,12),"title":(40,25,1050,39),"sub":(40,68,1050,35),"lane0":(40,114,350,1360),"lhead0":(40,114,350,42),"lane1":(390,114,700,1360),"lhead1":(390,114,700,42),"s":(204,193,22,22),"a":(99,279,232,70),"m":(201,410,28,28),"b":(99,499,232,70),"save":(624,609,232,70),"q":(115,829,200,86),"pot":(410,829,205,70),"emotion":(640,829,205,70),"score":(870,829,190,70),"send":(624,1049,232,70),"read":(99,1159,232,70),"note":(40,1486,1050,70),"legend":(40,1562,1050,35),"end":(260,959,30,30)}.items():geom(c[i],*g)
 val(c["title"],"META LIFT  /  AC-02  —  TIẾP NHẬN VÀ CHĂM SÓC")
 val(c["sub"],"BD A, B.1–B.4  •  Phân tích sau khi lưu; luồng Sale độc lập")
 val(c["note"],"<b>GHI CHÚ NGHIỆP VỤ</b><br/>Sau khi lưu, đánh giá chăm sóc độc lập với phân tích khách. Tiềm năng và cảm xúc là hai đầu ra CustomerInsight; thông báo dựa trên insight đã ghi. Sale không chờ phân tích.")
 val(c["end"],"×");c["end"].set("style",fstyle());vertex(p,"fork","","rounded=0;fillColor=#0F172A;strokeColor=#0F172A;",100,719,960,8)
 vertex(p,"joinInsight","","rounded=0;fillColor=#0F172A;strokeColor=#0F172A;",415,939,430,8)
 vertex(p,"evalEnd","×",fstyle(),950,959,30,30);vertex(p,"insightEnd","×",fstyle(),200,1289,30,30)
 flows=[("s","a",""),("a","m",""),("m","b",""),("b","save",""),("save","fork",""),("fork","score",""),("score","evalEnd",""),("fork","pot",""),("fork","emotion",""),("pot","joinInsight",""),("emotion","joinInsight",""),("joinInsight","send",""),("send","read",""),("read","insightEnd",""),("fork","q",""),("q","end","[Có → AC-03]"),("q","m","[Chưa: tiếp tục chăm sóc]")]
 for n,(a,b,l) in enumerate(flows,1):edge(p,"edge"+str(n),a,b,l)

 p=pg(root,"ac-03");c=cm(p);val(c["title"],"META LIFT  /  AC-03  —  KÝ HỢP ĐỒNG");val(c["sub"],"BD B.5  •  Ảnh hợp lệ là điều kiện xác nhận")
 for i,g in {"save":(449,939,232,70),"next":(449,1049,232,70),"end":(550.5,1179.5,29,29)}.items():geom(c[i],*g)
 val(c["note"],"<b>GHI CHÚ NGHIỆP VỤ</b><br/>Ảnh thiếu hoặc không hợp lệ không cho phép xác nhận. Xử lý ngoại lệ, hủy/đổi lịch chưa rõ (Q04); không tự thêm retry.")
 setedge(p,"edge7","photo","photoValid");vertex(p,"photoValid","Ảnh khi ký<br/>hợp lệ?",dstyle(),115,711,200,86)
 vertex(p,"photoInvalidNote","Ảnh thiếu/không hợp lệ: không xác nhận; ngoại lệ chưa chốt (Q04).",nstyle(),390,609,320,70)
 vertex(p,"photoInvalidEnd","×",fstyle(),550,719,30,30)
 edge(p,"edge11","photoValid","confirm","[Có]");edge(p,"edge12","photoValid","photoInvalidEnd","[Không · Q04]")

 p=pg(root,"ac-06");c=cm(p);p.find("mxGraphModel").set("pageWidth","1130");p.find("mxGraphModel").set("pageHeight","1630")
 for i in ("lane0","lane1","lane2"):
  g=c[i].find("mxGeometry");geom(c[i],float(g.get("x")),float(g.get("y")),float(g.get("width")),1360)
 for i in ("view","contact","recq","record","merge","q","done","end"):
  g=c[i].find("mxGeometry");geom(c[i],float(g.get("x")),float(g.get("y"))+110,float(g.get("width")),float(g.get("height")))
 geom(c["note"],40,1486,1050,88);geom(c["legend"],40,1579,1050,35)
 val(c["sub"],"BD C.4–C.5  •  Chỉ xem và liên hệ sau khi đã phân công")
 val(c["view"],'<font color="#15803D" style="font-size:11px"><b>AC-06.02 · C07</b></font><br/>Xem thông tin kỹ thuật<br/>sau phân công')
 val(c["note"],"<b>GHI CHÚ NGHIỆP VỤ</b><br/>Sale tiếp tục hỗ trợ khi chưa phân công; khách chưa xem/liên hệ kỹ thuật trên app. Ghi âm chỉ khi gọi qua app và dùng tính năng này. Cách xác nhận liên hệ thành công chưa rõ.")
 setedge(p,"edge3","support","assigned");vertex(p,"assigned","Đã phân công<br/>kỹ thuật?",dstyle(),465,489,200,86)
 edge(p,"edge13","assigned","view","[Có]");edge(p,"edge14","assigned","support","[Chưa: Sale tiếp tục hỗ trợ]")

 p=pg(root,"ac-07");c=cm(p)
 val(c["sub"],"BD D.1–D.4  •  Chu kỳ nhắc, xác minh vị trí, đo đạc và báo cáo OH")
 val(c["note"],"<b>GHI CHÚ NGHIỆP VỤ</b><br/>Buổi được gắn với lịch trước GPS. Chỉ vị trí hợp lệ xác lập buổi hợp lệ; GPS sai/chưa rõ và việc tiếp tục công việc thực tế chưa được mô hình hóa (Q08). Feedback sau đúng buổi, không chặn tiến độ.")
 setedge(p,"edge9","gpsValid","measure","[Có · vị trí hợp lệ]")
 vertex(p,"gpsValid","Vị trí hợp lệ<br/>theo xác minh?",dstyle(),815,939,200,86)
 vertex(p,"gpsExceptionNote","Q08: không công nhận buổi hợp lệ; ngoại lệ và việc tiếp tục công việc thực tế chưa rõ.",nstyle(),740,1090,350,88)
 vertex(p,"gpsNotValidEnd","×",fstyle(),900,1200,30,30)
 edge(p,"edge19","gps","gpsValid");edge(p,"edge20","gpsValid","gpsNotValidEnd","[Không xác minh được · Q08]")

 p=pg(root,"ac-08");c=cm(p)
 val(c["q"],"Checklist đã cấu hình,<br/>đủ và hợp lệ?")
 setedge(p,"edge8","q","cm","[Chưa cấu hình / còn thiếu]");setedge(p,"edge9","q","mark","[Đủ và hợp lệ]")
 val(c["check"],'<font color="#C2410C" style="font-size:11px"><b>AC-08.04 · E03</b></font><br/>Hoàn thành các chỉ mục<br/>đã cấu hình')
 val(c["note"],"<b>GHI CHÚ NGHIỆP VỤ</b><br/>Checklist phải được cấu hình hợp lệ và đủ chỉ mục bắt buộc. Danh mục trống/chưa cấu hình không tính là hoàn thành (Q10).")

 p=pg(root,"ac-10");c=cm(p);p.find("mxGraphModel").set("pageWidth","780");p.find("mxGraphModel").set("pageHeight","1630")
 for i in ("lane0","lane1"):
  g=c[i].find("mxGeometry");geom(c[i],float(g.get("x")),float(g.get("y")),float(g.get("width")),1360)
 geom(c["note"],40,1486,700,88);geom(c["legend"],40,1579,700,35)
 val(c["sub"],"BD G  •  Thông báo độc lập với yêu cầu và chờ chỉ thị")
 c["ask"].set("id","notify");val(c["ask"],'<font color="#0F766E" style="font-size:11px"><b>AC-10.02 · G01</b></font><br/>Thông báo tình hình<br/>cho Admin')
 val(c["q"],"Có tình hình cần<br/>thông báo?")
 val(c["recv"],'<font color="#6D28D9" style="font-size:11px"><b>AC-10.03 · G01</b></font><br/>Admin nhận thông báo<br/>tình hình')
 val(c["record"],'<font color="#0F766E" style="font-size:11px"><b>AC-10.05 · G02</b></font><br/>Nhận chỉ thị; hành động<br/>sau đó chưa rõ')
 val(c["note"],"<b>GHI CHÚ NGHIỆP VỤ</b><br/>Thông báo không đồng nghĩa yêu cầu chỉ thị. Chỉ khi cần mới hỏi và chờ Admin; AI không tự thi hành. Concurrency và scan trong lúc chờ chưa xác định (Q12).")
 clear(p);vertex(p,"needsInstruction","Cần yêu cầu<br/>chỉ thị Admin?",dstyle(),465,821,200,86)
 vertex(p,"requestInstruction",'<font color="#0F766E" style="font-size:11px"><b>AC-10.06 · G01</b></font><br/>Hỏi và chờ chỉ thị<br/>khi cần',astyle(),99,939,232,70)
 flows=[("s","m",""),("m","scan",""),("scan","q",""),("q","m","[Không]"),("q","notify","[Có]"),("notify","recv",""),("recv","needsInstruction",""),("needsInstruction","requestInstruction","[Có]"),("needsInstruction","m","[Không cần chỉ thị]"),("requestInstruction","reply",""),("reply","record",""),("record","m","[Tiếp tục rà soát]")]
 for n,(a,b,l) in enumerate(flows,1):edge(p,"edge"+str(n),a,b,l)

def xml_v11(cat):
 _,_,src,dst=S[cat];tree=ET.parse(D/cat/f"{src}.drawio");root=tree.getroot()
 if cat=="AC":ac_updates(root)
 elif cat=="UC":val(cm(pg(root,"ml-07"))["footer"],"Thời gian lắp đặt do Kỹ thuật và Khách hàng thỏa thuận ngoài app. BD không xác nhận khách thao tác trên app; ACT-04 không nối UC-E01.")
 elif cat=="Class":val(cm(pg(root,"CD-06"))["note"],"<b>QUY TẮC / GIỚI HẠN</b> · SiteVisit gắn với lịch trước LocationCheck; ngữ cảnh không chứng minh buổi hợp lệ. Chỉ GPS hợp lệ cho phép công nhận; ngoại lệ Q08 chưa chốt. R-27 là bội số đề xuất Q05, không phải schema vật lý.")
 else:sd08(root)
 for p in root.findall("diagram"):
  for c in p.findall("mxGraphModel/root/mxCell"):
   v=c.get("value")
   if v:c.set("value",v.replace("V1.0","V1.1").replace("v1.0","v1.1"))
 ET.indent(tree,space="  ");tree.write(D/cat/f"{dst}.drawio",encoding="utf-8",xml_declaration=True)

def sd08(root):
 p=pg(root,"SD-08");c=cm(p)
 for mid in ("SD-08.03","SD-08.04","SD-08.05","SD-08.06","SD-08.07","SD-08.08","SD-08.09","SD-08.10"):
  e=c[mid];g=e.find("mxGeometry")
  for q in g.findall("mxPoint"):q.set("y",str(float(q.get("y"))+48))
  for arr in g.findall("Array"):
   for q in arr.findall("mxPoint"):q.set("y",str(float(q.get("y"))+48))
  lab=c["v"+str(int(mid.split(".")[-1])+37)];lg=lab.find("mxGeometry");lg.set("y",str(float(lg.get("y"))+48))
 geom(c["v7"],47,227,1351,800);geom(c["v8"],59,469,1327,88);geom(c["v25"],59,469,88,25);geom(c["v26"],154,472,230,23)
 val(c["v26"],"[Xác minh vị trí của buổi này]")
 geom(c["v9"],71,750,1303,222);geom(c["v27"],71,750,88,25);geom(c["v28"],166,753,161,23);geom(c["v29"],166,840,160,23)
 val(c["v34"],"SD-07 · Một chuỗi nhắc cho lịch này")
 val(c["v51"],"Q08: chỉ công nhận buổi khi GPS hợp lệ; ngoại lệ và việc tiếp tục công việc thực tế chưa mô hình hóa.");geom(c["v51"],36,1280,1373,38)
 val(c["v52"],"META LIFT  •  SD V1.1  /  SD-08")
 vertex(p,"v53","13 Ghi ngữ cảnh SiteVisit gắn với lịch này","text;html=1;strokeColor=none;fillColor=none;align=center;verticalAlign=middle;whiteSpace=wrap;overflow=hidden;fontFamily=Arial;fontSize=13;fontColor=#183047;spacing=0;fillColor=#FFFFFF;",191,411,598,23)
 g=ET.SubElement(p.find("mxGraphModel/root"),"mxCell",{"id":"SD-08.13","value":"","style":"html=1;strokeColor=#183047;strokeWidth=1.5;rounded=0;edgeStyle=none;startArrow=none;endArrow=block;endFill=1;","edge":"1","parent":"1"})
 z=ET.SubElement(g,"mxGeometry",{"relative":"1","as":"geometry"});ET.SubElement(z,"mxPoint",{"x":"180","y":"436","as":"sourcePoint"});ET.SubElement(z,"mxPoint",{"x":"800","y":"436","as":"targetPoint"})
 vertex(p,"v54","Q08: ngoại lệ GPS và việc tiếp tục công việc thực tế chưa được mô hình hóa.","text;html=1;strokeColor=none;fillColor=none;align=left;verticalAlign=middle;whiteSpace=wrap;overflow=hidden;fontFamily=Arial;fontSize=11;fontColor=#9A3412;spacing=0;fillColor=#FFFFFF;",455,556,930,30)

def sec(t,a,b,repl):
 x=t.find(a)
 if x<0:return t
 y=t.find(b,x+len(a)) if b else -1
 return t[:x]+repl.rstrip()+"\n\n"+(t[y:] if y>=0 else "")
def mkheader(t,doc,title,comp):
 ls=t.splitlines();n=1
 while n<len(ls) and not ls[n].strip():n+=1
 while n<len(ls) and ls[n].strip():n+=1
 while n<len(ls) and not ls[n].strip():n+=1
 return (f"# META LIFT — Đặc tả {title}\n\n**DocID:** {doc} · **Phiên bản:** 1.1 · **Nguồn mô hình:** V1.0\n"
         f"**Ngày cập nhật:** {TODAY} · **Phạm vi:** Thiết kế logic\n"
         "**Nguồn BD:** [docs/bd.md](../../bd.md). Không tìm thấy bd.txt; không xác nhận hai tệp tương đương.\n"
         f"**Biểu đồ đi kèm:** [{comp}]({comp})\n**Tình trạng:** Đang rà soát kỹ thuật; chưa được phê duyệt nghiệp vụ.\n\n"+"\n".join(ls[n:]).lstrip("\n"))

def md_updates(cat,t):
 tick=chr(96)
 if cat=="UC":
  t=t.replace("## 3. Cách đọc file Draw.io","## 3. Quy ước đọc biểu đồ")
  t=re.sub(r"Mở https://app\.diagrams\.net/.*?không phải ảnh phẳng\.\n\n","",t,flags=re.S)
  t=t.replace("## 9. Kiểm tra bàn giao","## 9. Kiểm định và giới hạn")
  t=sec(t,"## 9. Kiểm định và giới hạn","", "## 9. Kiểm định và giới hạn\n\nKiểm tra cấu trúc tại [VerificationResults.json](../verification/VerificationResults.json). Render 9 trang BLOCKED; xem [RenderReview.md](../verification/RenderReview.md) và [QAReport.md](../verification/QAReport.md).")
  t=t.replace("## 3. Quy ước đọc biểu đồ","## 3. Quy ước đọc biểu đồ\n\nTheo BD E.1, Kỹ thuật và Khách hàng thỏa thuận thời gian ngoài app. BD không xác nhận Khách hàng thao tác app; ACT-04 không nối UC-E01.")
 elif cat=="AC":
  t=sec(t,"## 1. Nguồn và phạm vi","## 2.","""## 1. Nguồn và phạm vi

- Nguồn nghiệp vụ duy nhất: [docs/bd.md](../../bd.md). Không tìm thấy bd.txt để so sánh.
- Use Case tham chiếu: ML-UC-01 V1.1 trong thư mục UC.
- AC mô tả luồng, trách nhiệm, quyết định và nhánh độc lập; không thay thế UC, SD, CD, ERD hoặc đặc tả kỹ thuật.

Bốn tác nhân nghiệp vụ giữ nguyên. Hệ thống/AI là swimlane nội bộ, không phải tác nhân mới.""")
  t=t.replace("## 2. Cách đọc và mở biểu đồ","## 2. Quy ước biểu đồ")
  t=re.sub(r"Mở \[diagrams\.net\].*?ngoặc vuông\.\n\n","",t,flags=re.S)
  t=t.replace("**Luồng:** Tiếp nhận hồ sơ mới, hoặc dùng hồ sơ hiện có nếu quay lại từ AC-03; gọi/nhắn tin → lưu bằng chứng → đánh giá chăm sóc → phân loại tiềm năng → phân tích cảm xúc/gợi ý → thông báo Sale. Nếu chưa có kế hoạch ký, quay về chăm sóc; nếu có, sang AC-03. Không quy định xử lý AI phải chạy tuần tự hoặc đồng bộ.","**Luồng:** Gọi/nhắn tin và lưu bằng chứng. Sau khi lưu, đánh giá chăm sóc, phân tích khách và quyết định Sale là các nhánh độc lập. Potential và sentiment là hai đầu ra CustomerInsight; thông báo chỉ sau khi insight được ghi. Sale không phải chờ phân tích.")
  t=t.replace("Ba phân tích có thể xử lý sau khi lưu, thứ tự vẽ chỉ để dễ đọc; cơ chế thu thập/chấm điểm chưa chốt.","Đánh giá chăm sóc và phân tích khách bắt đầu sau lưu, độc lập; cơ chế thu thập/chấm điểm chưa chốt.")
  t=t.replace("| AC-06.02 | Khách hàng | Xem thông tin kỹ thuật phụ trách trên app | C07 |","| AC-06.02 | Khách hàng | Xem thông tin kỹ thuật phụ trách trên app sau phân công | C07 |")
  t=t.replace("**Luồng:** Sale theo dõi hỗ trợ; khi thông tin kỹ thuật có trên app, khách xem và chủ động liên hệ. Nếu gọi qua app và sử dụng tính năng ghi âm, hệ thống ghi âm; nếu không, bỏ qua. Hai nhánh hợp nhất trước khi xét liên hệ thành công. Nếu chưa liên hệ được, Sale tiếp tục hỗ trợ. Nếu đã liên hệ được, kết thúc hỗ trợ bàn giao. Không buộc khách liên hệ trước ngày khảo sát.","**Luồng:** Sale tiếp tục hỗ trợ khi chưa phân công. Chỉ sau khi kỹ thuật được phân công, khách mới xem thông tin và liên hệ. Ghi âm tùy chọn khi gọi qua app và dùng tính năng này. Chỉ ghi nhận kết quả sau liên hệ thực tế.")
  t=t.replace("- [Có]: Gọi qua app và sử dụng ghi âm? → ghi âm hoặc tiếp nhận chỉ thị (tùy trang).\n- [Không]: Gọi qua app và sử dụng ghi âm? → hợp nhất nhánh.","- [Đã phân công]: Khách xem thông tin và chủ động liên hệ.\n- [Chưa phân công]: Sale tiếp tục hỗ trợ; khách chưa xem/liên hệ trên app.\n- [Có]: Gọi qua app và dùng ghi âm? → ghi âm.\n- [Không]: Bỏ qua ghi âm.")
  t=t.replace("**Luồng:** Có lịch → nhắc 3 ngày, mỗi ngày một lần → đến lịch kiểm tra → vị trí/chỉ đường → xác minh GPS → khảo sát, đo đạc và cập nhật.","**Luồng:** Một lịch có một chuỗi nhắc. Trước GPS, tạo SiteVisit gắn lịch; chỉ vị trí hợp lệ xác lập buổi hợp lệ. Ngoại lệ Q08 và việc tiếp tục công việc thực tế chưa mô hình hóa.")
  t=t.replace("**Lưu ý:** Nhắc 3 ngày, 1 lần/ngày; BD chưa xác định mốc bắt đầu. Đánh giá khách là luồng sau từng buổi, không làm điều kiện chặn tiến độ. Xử lý GPS sai/mất tín hiệu chưa chốt.","**Lưu ý:** Mốc bắt đầu nhắc chưa rõ. Feedback gắn đúng buổi, sau buổi và không chặn tiến độ. GPS sai/mất tín hiệu thuộc Q08.")
  t=t.replace("**Luồng:** Theo dõi tiến độ theo thời gian đã thỏa thuận với khách. Tại từng mốc, kỹ thuật hoàn thành checklist; chỉ khi đủ checklist mới xác nhận hoàn tất mốc. Khi lắp đặt thực tế hoàn thiện, chốt vào hệ thống.","**Luồng:** Kỹ thuật và Khách hàng thỏa thuận thời gian; khách không mặc định thao tác app. Chỉ checklist đã cấu hình hợp lệ và đủ mục mới cho phép xác nhận mốc. Checklist trống/chưa cấu hình không hoàn thành.")
  t=t.replace("**Luồng:** AI rà soát liên tục. Nếu chưa có tình hình cần chỉ thị, tiếp tục rà soát. Nếu cần, gửi thông báo/yêu cầu và chờ Admin; Admin đưa chỉ thị. Hệ thống nhận chỉ thị; hành động tiếp theo chưa được BD xác định. Mũi tên quay về rà soát thể hiện hoạt động liên tục, không ngụ ý AI tự thực hiện chỉ thị.","**Luồng:** AI rà soát và có thể thông báo. Chỉ tình huống cần chỉ thị mới hỏi/chờ Admin. Hành động sau chỉ thị chưa xác định; không mô tả tự thi hành, concurrency hoặc scan trong lúc chờ.")
  a=t.find("### 4.10");b=t.find("## 5.",a);q=t[a:b]
  q=re.sub(r"(?m)^\| AC-10\.02 \|.*$","| AC-10.02 | Hệ thống / AI | Thông báo tình hình cho Admin | G01 |",q)
  qlines=q.splitlines();out=[];added=False
  for line in qlines:
   if line.startswith("| AC-10.03 |"):
    line="| AC-10.03 | Admin | Nhận thông báo tình hình; nhận yêu cầu chỉ thị nếu có | G01 |"
   if line.startswith("| AC-10.05 |"):
    out.append("| AC-10.05 | Hệ thống / AI | Nhận chỉ thị; hành động sau đó chưa rõ | G02 |")
    out.append("| AC-10.06 | Hệ thống / AI | Hỏi và chờ chỉ thị khi cần | G01 |")
    added=True
    continue
   if line.startswith("- [Có]: Cần chỉ thị Admin?"):
    line="- [Có]: Có tình hình cần thông báo? → gửi thông báo."
   elif line.startswith("- [Không]: Cần chỉ thị Admin?"):
    line="- [Không]: Không có tình hình cần thông báo → tiếp tục rà soát."
   out.append(line)
  if not added:
   raise ValueError("AC-10.05 row missing")
  if not any(x.startswith("- [Cần chỉ thị]") for x in out):
   out.append("- [Cần chỉ thị]: Hỏi và chờ Admin; đây là nhánh có điều kiện.")
  q="\n".join(out).rstrip()+"\n"
  q=q.split("**Điều kiện rẽ nhánh:**",1)[0]+"""**Điều kiện rẽ nhánh:**
- [Có tình hình]: Gửi thông báo cho Admin.
- [Không có tình hình]: Tiếp tục rà soát.
- [Không cần chỉ thị]: Admin đã nhận thông báo; tiếp tục rà soát.
- [Cần chỉ thị]: Hỏi và chờ chỉ thị Admin; hành động sau khi nhận chưa xác định.

"""
  t=t[:a]+q+t[b:]
  t=t.replace("55 hành động chi tiết","56 hành động chi tiết").replace("55/55","56/56")
  t=t.replace("| C.1 | BR-05 | 04 | Đăng ký nhận dự án, hồ sơ chủ nhà |","| C.1 | — | 04 | Liên kết khách; hồ sơ chủ nhà truy trực tiếp BD-C.1 |")
  t=t.replace("AC-10.01, AC-10.02, AC-10.03 |","AC-10.01, AC-10.02, AC-10.03, AC-10.06 |")
  t=t.replace("## 8. Kiểm tra bàn giao","## 8. Kiểm định và giới hạn")
  t=sec(t,"## 8. Kiểm định và giới hạn","", "## 8. Kiểm định và giới hạn\n\nKết quả XML và trace: [VerificationResults.json](../verification/VerificationResults.json), [QAReport.md](../verification/QAReport.md). Render 10 trang BLOCKED; xem [RenderReview.md](../verification/RenderReview.md).")
 elif cat=="Class":
  t=sec(t,"## 1. Nguồn, mục tiêu và phạm vi","## 2.","""## 1. Nguồn, mục tiêu và phạm vi

Nguồn nghiệp vụ duy nhất là [docs/bd.md](../../bd.md). Không tìm thấy bd.txt nên không xác nhận hai bản tương đương. CD mô tả lớp logic, không phải ERD, schema vật lý, API hoặc RBAC.

Kiểu, phương thức, bội số và phân rã là đề xuất mô hình. R-13, R-27, R-40 vẫn mở trong Q05; không xem là schema vật lý.""")
  t=t.replace("## 2. Cách mở và đọc biểu đồ","## 2. Quy ước đọc biểu đồ")
  t=re.sub(r"Mở \[diagrams\.net\].*?của hình lớp\)\.","Trang 01 rút gọn lớp và quan hệ; các trang sau thể hiện thuộc tính/phương thức. Mã CL/R giữ nguyên khi lặp; hình và đường nối đều chỉnh sửa được.",t,flags=re.S)
  t=t.replace("### CL-17 — SiteVisit · Buổi khảo sát / kiểm tra","### CL-17 — SiteVisit · Buổi khảo sát / kiểm tra\n\nNgữ cảnh buổi gắn với lịch trước LocationCheck; bản ghi này không khẳng định GPS hợp lệ hay buổi được công nhận. Ngoại lệ GPS thuộc Q08.")
  t=t.replace("## 10. Kiểm tra bàn giao","## 10. Kiểm định và giới hạn")
  t=t.replace("Các mã AC dưới đây được lấy từ ma trận truy vết AC V1.0, không tính trang tổng quan.","Các mã AC dưới đây lấy từ ML-AC-01 V1.1: 56 hành động chi tiết, không tính 7 hành động tổng quan.")
  t=t.replace("| UC-C01 | Hỗ trợ đăng ký và liên kết dự án | AC-04.01, AC-04.02, AC-04.03 | CL-11, CL-01, CL-09 | registerCustomer; linkCustomer; chưa thiết kế auth | BR-05 |","| UC-C01 | Hỗ trợ đăng ký và liên kết dự án | AC-04.01, AC-04.02, AC-04.03 | CL-11, CL-01, CL-09 | registerCustomer; linkCustomer; chưa thiết kế auth | — (BD-C.1) |")
  t=t.replace("| UC-G01 | Nhận thông báo và yêu cầu chỉ thị AI | AC-10.01, AC-10.02, AC-10.03 | CL-32, CL-33, CL-34, CL-30, CL-29 | scanOperations; notifyAdmin; requestInstruction | BR-15 |","| UC-G01 | Nhận thông báo và yêu cầu chỉ thị AI | AC-10.01, AC-10.02, AC-10.03, AC-10.06 | CL-32, CL-33, CL-34, CL-30, CL-29 | scanOperations; notifyAdmin; requestInstruction khi cần | BR-15 |")
  t=sec(t,"## 10. Kiểm định và giới hạn","", "## 10. Kiểm định và giới hạn\n\nKết quả cấu trúc/trace: [VerificationResults.json](../verification/VerificationResults.json), [QAReport.md](../verification/QAReport.md). Render 11 trang BLOCKED; xem [RenderReview.md](../verification/RenderReview.md). Q05 vẫn mở.")
 else:
  t=sec(t,"### 1.1. Tài liệu tham chiếu","### 1.2.", """### 1.1. Tài liệu tham chiếu

| Nguồn | Tệp | Phạm vi |
|---|---|---|
| BD | [bd.md](../../bd.md) | Nguồn duy nhất hiện có; không tìm thấy bd.txt để đối chiếu. |
| UC | [ML-UC-01 V1.1](../UC/MetaLift_UseCase_v1.1.md) | 36 UC, 15 BR, 9 trang. |
| AC | [ML-AC-01 V1.1](../AC/MetaLift_ActivityDiagram_v1.1.md) | 56 hành động chi tiết, 7 tổng quan, 10 trang. |
| CD | [ML-CD-01 V1.1](../Class/MetaLift_ClassDiagram_v1.1.md) | 35 lớp, 64 quan hệ, 11 trang. |""")
  t=t.replace("87 thông điệp, 24 combined fragment; truy vết 36/36 UC và 55/55","88 thông điệp, 24 combined fragment; truy vết 36/36 UC và 56/56")
  t=t.replace("**Ràng buộc phạm vi:** Ghi âm là tùy chọn khi gọi qua app; không xác định cơ chế thu âm hay phát hiện liên hệ thành công.","**Ràng buộc phạm vi:** Chỉ xem thông tin kỹ thuật sau phân công. Ghi âm app có điều kiện; cách ghi âm và nhận biết kết nối chưa rõ.")
  t=t.replace("| SD-06-F02 | opt | [Đã phân công kỹ thuật] |","| SD-06-F02 | opt | [Đã phân công; khi đó mới xem thông tin/liên hệ] |")
  t=t.replace("**Ràng buộc phạm vi:** Hai nhóm phân tích có thể thực hiện độc lập; không đặt thang điểm, ngưỡng tiềm năng hoặc thuật toán cảm xúc.","**Ràng buộc phạm vi:** Đánh giá chăm sóc và phân tích khách hàng độc lập. Thông báo Sale chỉ sau khi CustomerInsight đã ghi; quyết định Sale không chờ phân tích. Không đặt thang điểm, ngưỡng tiềm năng hoặc thuật toán cảm xúc.")
  t=t.replace("| SD-06.06 | Meta Lift → Meta Lift | Ghi nhận kết quả liên hệ | Tự xử lý | UC-C08 / AC-06.03 |","| SD-06.06 | Meta Lift → Meta Lift | Ghi kết quả sau liên hệ thực tế SD-06.04 | Tự xử lý | UC-C08 / AC-06.03 |")
  t=re.sub(r"(?m)^\| SD-06\.06 \| CL-14.*$","| SD-06.06 | CL-14 · "+tick+"TechnicalContact.recordOutcome()"+tick+" | Chỉ sau SD-06.04 đã phát sinh liên hệ; connected; cách thu nhận chưa rõ. |",t)
  t=t.replace("**Ràng buộc phạm vi:** Xác minh GPS là yêu cầu giai đoạn D; chưa có ngưỡng và luồng ngoại lệ. Phản hồi khách không chặn tiến độ.","**Ràng buộc phạm vi:** SiteVisit gắn lịch trước LocationCheck. Chỉ GPS hợp lệ công nhận buổi; ngoại lệ Q08 và việc tiếp tục thực tế chưa rõ. Feedback sau đúng buổi, không chặn tiến độ.")
  mark="| SD-08.03 | Kỹ thuật → Meta Lift | Gửi vị trí khi đến công trình | Yêu cầu logic | UC-D03 / AC-07.05 |"
  t=t.replace(mark,"| SD-08.13 | Kỹ thuật → Meta Lift | Ghi ngữ cảnh SiteVisit gắn lịch | Yêu cầu logic | UC-D02 / AC-07.06 |\n"+mark,1)
  t=t.replace("| SD-08.03 | CL-18 · "+tick+"LocationCheck.recordVerification()"+tick+" | latitude, longitude, checkedAt; gắn SiteVisit. |","| SD-08.13 | CL-17 · "+tick+"SiteVisit.recordVisit()"+tick+" | Tạo ngữ cảnh gắn lịch trước LocationCheck; chưa khẳng định buổi hợp lệ. |\n| SD-08.03 | CL-18 · "+tick+"LocationCheck.recordVerification()"+tick+" | latitude, longitude, checkedAt; gắn SiteVisit đã tồn tại. |")
  t=t.replace("| SD-08.04 | CL-18 · "+tick+"LocationCheck.isAtSite"+tick+" | Kết quả hợp lệ là điều kiện công nhận buổi kiểm tra theo CD; ngoại lệ ngoài phạm vi. |","| SD-08.04 | CL-18 · "+tick+"LocationCheck.isAtSite"+tick+" | Chỉ GPS hợp lệ công nhận buổi; kết quả sai/chưa rõ thuộc Q08. |")
  t=t.replace("| SD-08.05 | CL-17 · "+tick+"SiteVisit.recordVisit(); SiteVisit.recordMeasurements()"+tick+" | Đo đạc thực tế tại Site. |","| SD-08.05 | CL-17 · "+tick+"SiteVisit.recordMeasurements()"+tick+" | Đo đạc thực tế tại Site; không tạo lại ngữ cảnh buổi. |")
  t=t.replace("| SD-08-F03 | opt | [Xác minh vị trí hợp lệ] |","| SD-08-F03 | opt | [Xác minh vị trí của buổi này]; chỉ bao quanh các thông điệp xác minh. |")
  t=t.replace("Áp dụng cho mỗi lịch thuộc D; lần đầu hoặc lần tiếp theo.","Một chuỗi cho mỗi lịch D; SD-08 không tạo chuỗi thứ hai cho cùng lịch.")
  t=t.replace("| BR-05 | C.1–C.2 | Liên kết khách; gửi hồ sơ chi tiết chủ nhà để Admin phân công. | SD-04 |","| BR-05 | C.1–C.2 | Hồ sơ chủ nhà và Admin phân công; liên kết khách là BD-C.1/UC-C01 riêng. | SD-04 |")
  t=t.replace("| UC-D02 | Kiểm tra công trình | SD-08.05 |","| UC-D02 | Kiểm tra công trình | SD-08.05, SD-08.13 |")
  t=t.replace("| AC-07.06 | Khảo sát và đo đạc công trình | SD-08.05 |","| AC-07.06 | Khảo sát và đo đạc công trình | SD-08.05, SD-08.13 |")
  t=t.replace("| AC-10.02 | Thông báo, hỏi và chờ chỉ thị Admin | SD-11.03, SD-11.05, SD-11.06, SD-11.08 |","| AC-10.02 | Thông báo tình hình cho Admin | SD-11.03, SD-11.04 |\n| AC-10.06 | Hỏi và chờ chỉ thị khi cần | SD-11.05, SD-11.06, SD-11.07, SD-11.08 |")
  t=t.replace("## 9. Kiểm tra tính nhất quán tài liệu","## 9. Kiểm định và giới hạn")
  t=sec(t,"## 9. Kiểm định và giới hạn","", "## 9. Kiểm định và giới hạn\n\nKết quả page/message/fragment/trace: [VerificationResults.json](../verification/VerificationResults.json), [QAReport.md](../verification/QAReport.md). Render 11 trang BLOCKED; xem [RenderReview.md](../verification/RenderReview.md).")
 return t

def write_inventory():
 paths=[ROOT/"docs/bd.md",ROOT/"docs/tasks/MetaLift_Codex_DocumentBaseline_Plan.md"]
 for cat,(_,_,src,_) in S.items():paths += [D/cat/f"{src}.md",D/cat/f"{src}.drawio"]
 rows=[]
 for p in sorted(paths):
  rows.append({"path":p.relative_to(ROOT).as_posix(),"bytes":p.stat().st_size,"sha256":hashlib.sha256(p.read_bytes()).hexdigest(),"role":"business_source" if p.name=="bd.md" else ("execution_plan" if p.name.endswith("Plan.md") else "preserved_v1.0_source")})
 obj={"project":"Meta Lift","recorded_on":TODAY,"bd_source_of_record":"docs/bd.md","bd_txt":{"path":"docs/bd.txt","present":False,"limitation":"Not found; equivalence with docs/bd.md is unverified."},"git_repository":False,"inputs":rows,"diagram_pages":{"UC":9,"AC":10,"Class":11,"SD":11},"preservation":"V1.0 files and docs/bd.md are read-only inputs; V1.1 is written beside them."}
 V.mkdir(parents=True,exist_ok=True);(V/"source_inventory.json").write_text(json.dumps(obj,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
 return obj

def write_support():
 (D/"README.md").write_text("""# Meta Lift — Bộ biểu đồ V1.1

| DocID | Nội dung | Markdown | Draw.io |
|---|---|---|---|
| ML-UC-01 | Use Case | [UC](UC/MetaLift_UseCase_v1.1.md) | [UC](UC/MetaLift_UseCase_v1.1.drawio) |
| ML-AC-01 | Activity | [AC](AC/MetaLift_ActivityDiagram_v1.1.md) | [AC](AC/MetaLift_ActivityDiagram_v1.1.drawio) |
| ML-CD-01 | Class | [CD](Class/MetaLift_ClassDiagram_v1.1.md) | [CD](Class/MetaLift_ClassDiagram_v1.1.drawio) |
| ML-SD-01 | Sequence | [SD](SD/MetaLift_SequenceDiagram_v1.1.md) | [SD](SD/MetaLift_SequenceDiagram_v1.1.drawio) |

Nguồn BD duy nhất hiện có: [docs/bd.md](../bd.md). bd.txt chưa có; không xác nhận tương đương. Chưa có tuyên bố phê duyệt hoặc baseline phát hành.

Hồ sơ: [traceability](RequirementsTraceability.md), [decision log](DecisionLog.md), [open issues](OpenIssues.md), [QA](verification/QAReport.md), [render review](verification/RenderReview.md), [source inventory](verification/source_inventory.json). Hướng dẫn: [tools/metalift_docs/README.md](../../tools/metalift_docs/README.md).
""",encoding="utf-8")
 (D/"RequirementsTraceability.md").write_text("""# Requirements Traceability — Meta Lift V1.1

Nguồn chuẩn: [docs/bd.md](../bd.md). bd.txt không có; tương đương chưa xác nhận.

| Mục BD | Nội dung | UC / BR | AC | CD | SD |
|---|---|---|---|---|---|
| 0 | Bốn vai trò | ACT-01–04 | Swimlanes | CL-01 | ACT-01–04 |
| A | Data khách và sáu trường | UC-A01; BR-01 | AC-02.01 | CL-02 | SD-01.01–.02 |
| B.1 | Chăm sóc, lưu, đánh giá có bằng chứng | UC-B01,B02,B06; BR-02 | AC-02.02–.04 | CL-05,06,08 | SD-01, SD-02.01–.03 |
| B.2 | Phân loại tiềm năng | UC-B07; BR-03 | AC-02.05 | CL-07,08 | SD-02.04,.06 |
| B.3 | Cảm xúc, gợi ý, thông báo Sale | UC-B08,B09; BR-03 | AC-02.06–.08 | CL-07,08,29,30 | SD-02.05–.08 |
| B.4 | Đánh giá có bằng chứng | UC-B06; BR-02 | AC-02.04 | CL-06,08 | SD-02.02–.03 |
| B.5 | Ngày ký, xác nhận, ảnh | UC-B03–B05; BR-04 | AC-03.01–.05 | CL-03,04 | SD-03.01–.07 |
| C.1 | Liên kết khách; yêu cầu có owner details | UC-C01,C02; BR-05 chỉ hồ sơ/gửi | AC-04.01–.04 | CL-09–11 | SD-04.01–.06 |
| C.2 | Admin phân công kỹ thuật | UC-C03; BR-05 | AC-04.05–.06 | CL-10,12 | SD-04.06–.08 |
| C.3 | Nhận dự án/lên lịch | UC-C05 | AC-05.01 | CL-12,16 | SD-04.08, SD-05.01–.02 |
| C.4 | Thông báo; Sale hỗ trợ đến liên hệ | UC-C04,C06,C08; BR-06 | AC-04.06, AC-05.02–.04, AC-06.01,.05 | CL-13,29,30 | SD-04–06 |
| C.5 | Xem kỹ thuật, liên hệ, ghi âm có điều kiện | UC-C07–C09; BR-07 | AC-06.02–.04 | CL-12–14 | SD-06.02–.06 |
| C.6 | Khảo sát, hiện trạng, lịch hố pit | UC-C10,C11 | AC-05.05–.07 | CL-15–19 | SD-05.06–.10 |
| D.1 | Nhắc ba ngày/mỗi ngày một lần | UC-D01; BR-08 | AC-07.01–.03 | CL-28,31 | SD-07 |
| D.2 | Định vị, đo đạc, feedback sau buổi | UC-D02–D07; BR-09,10 | AC-07.04–.08 | CL-17–20,22 | SD-08.01–.07,.11–.13 |
| D.3 | Lặp tới OH | UC-D01–D06; BR-11 | AC-07.01–.07,.09 | CL-16–19,28,31 | SD-07/08; một chuỗi cho mỗi lịch |
| D.4 | Báo cáo OH | UC-D08; BR-11 | AC-07.10 | CL-21 | SD-08.09–.10 |
| E.1 | Thời gian theo thỏa thuận Kỹ thuật–Khách hàng | UC-E01; BR-12 | AC-08.01–.03 | CL-23,26 | SD-09.01–.04 |
| E.2 | Checklist hợp lệ/đủ | UC-E02,E03; BR-12 | AC-08.04–.05 | CL-24,25 | SD-09.05–.09 |
| E.3 | Chốt sau hoàn thiện thực tế | UC-E04; BR-13 | AC-08.06 | CL-23,24 | SD-09.10–.11 |
| D lần 2/F | Nhắc dịch vụ | UC-F01; BR-14 | AC-09.01–.03 | CL-27–31 | SD-10 |
| G | AI rà soát, thông báo, hỏi/chờ | UC-G01,G02; BR-15 | AC-10.01–.06 | CL-29,30,32–35 | SD-11.01–.10 |

BR-05 bao phủ owner details và phân công; liên kết khách là UC-C01, truy trực tiếp BD-C.1, không gộp vào BR-05. SD-08.13 tạo SiteVisit theo lịch trước GPS; SD-08.05 ghi đo đạc. AC-10.02 thông báo; AC-10.06 hỏi/chờ chỉ thị có điều kiện. Q01–Q13 vẫn OPEN.
""",encoding="utf-8")
 (D/"DecisionLog.md").write_text("""# Decision Log — Meta Lift V1.1

| ID | Trạng thái | Quyết định | Căn cứ/phạm vi |
|---|---|---|---|
| D-01 | Áp dụng | Tạo V1.1 cạnh V1.0; không sửa nguồn. | Bảo toàn tài liệu. |
| D-02 | Áp dụng | docs/bd.md là nguồn BD duy nhất hiện có. | bd.txt không tồn tại nên không thể so sánh. |
| D-03 | Áp dụng | Bảo trì giữ alias F vì BD đánh chữ D lần hai. | Nhất quán mã. |
| D-04 | Áp dụng | UC-E01 giữ Kỹ thuật; thỏa thuận với Khách hàng ngoài app. | BD E.1 không xác nhận khách thao tác app. |
| D-05 | Áp dụng | SiteVisit gắn lịch trước GPS; recordVisit tách khỏi recordMeasurements. | Chỉ GPS hợp lệ công nhận; Q08 mở. |
| D-06 | Áp dụng | AC-10.02 thông báo; AC-10.06 hỏi/chờ tùy tình huống. | AC chi tiết tăng 55→56. |
| D-07 | Áp dụng | Phân tích sau lưu và độc lập; thông báo dựa trên insight đã ghi. | BD B.1–B.4. |
| D-08 | Áp dụng | Guard phân công, ảnh hợp lệ, checklist hợp lệ/đủ. | Không thêm ngoại lệ. |
| D-09 | Áp dụng | Thêm SD-08.13 trước GPS, giữ ID cũ. | LocationCheck gắn SiteVisit; SD tăng 87→88 thông điệp. |
| D-10 | Giới hạn | Không chọn API/DBMS/GPS provider/retry/concurrency/scheduler mới. | Chưa có căn cứ. |
| D-11 | Giới hạn | Render review BLOCKED nếu thiếu Draw.io cục bộ. | Không upload ngoài hoặc cài renderer. |
| D-12 | Giới hạn | Chưa phê duyệt hoặc phát hành baseline. | Không có bằng chứng người duyệt. |

Q01–Q13 đều OPEN; các quyết định này chỉ kiểm soát biểu diễn.
""",encoding="utf-8")
 (D/"OpenIssues.md").write_text("""# Open Issues — Meta Lift V1.1

Tất cả trạng thái là OPEN; chưa có issue nào được chấp nhận loại trừ.

| ID | Cần xác nhận | Căn cứ/phạm vi hiện tại | Tác động |
|---|---|---|---|
| SRC-01 | Có bd.txt hay nguồn BD khác không? | Chỉ thấy docs/bd.md; tương đương chưa xác nhận. | Trace chỉ bao phủ docs/bd.md. |
| Q01 | Ai nhập data, nguồn, phân bổ và chuyển Sale? | BD-A không xác định người nhập. | Giữ tiền điều kiện data đã có. |
| Q02 | Kênh gọi/tin nhắn, quyền, đồng ý, lưu trữ/truy cập? | BD-B.1/B.4/C.5; chỉ mô tả nội dung đã thu thập. | Không cam kết tích hợp/ghi âm thực tế. |
| Q03 | Điểm, ngưỡng, phân loại/cảm xúc, quyền xem/sửa? | BD-B.1–B.4 không định lượng. | Không xác nhận thuật toán/nghiệm thu AI. |
| Q04 | Ký thất bại, hủy/đổi lịch, ảnh lỗi? | BD-B.5 yêu cầu ảnh khi xác nhận. | Không xác nhận ảnh lỗi; ngoại lệ chưa có. |
| Q05 | Tạo dự án/site, owner details, nhiều dự án/thang/kế hoạch? | BD-C.1–C.3; R-13/R-27/R-40 là đề xuất. | Không coi bội số là schema vật lý. |
| Q06 | Cơ chế xác nhận liên hệ thành công và đổi kỹ thuật? | BD-C.4/C.5 chưa định nghĩa. | Không tự đóng hỗ trợ/tái phân công. |
| Q07 | Mốc/giờ nhắc, đổi lịch, chống lặp chuỗi? | BD-D.1 nêu ba ngày, một lần/ngày. | Không tự đặt lịch/scheduler. |
| Q08 | Tiêu chí GPS, mất mạng/sai vị trí, override? | BD-D.2 không có ngưỡng/ngoại lệ. | Không công nhận buổi nếu GPS chưa hợp lệ. |
| Q09 | Thang hài lòng, không phản hồi, số lần sửa, quyền xem? | BD-D.2 chỉ nói mức độ hài lòng. | Không đặc tả UI/validation. |
| Q10 | Số đo, mẫu OH, checklist/tiêu chí nghiệm thu? | BD-C.6/D/E chưa chi tiết. | Chặn form/test chi tiết; checklist trống không hoàn tất mốc. |
| Q11 | Bảo trì/bảo hành, nguồn lịch, chu kỳ, ngày D/dừng? | BD-F chỉ yêu cầu nhắc. | Không đặc tả lịch/hoàn tất dịch vụ. |
| Q12 | AI scope/tần suất, concurrency, scan khi chờ, timeout, hành động sau? | BD-G nói rà soát, hỏi/chờ Admin. | Không tự thi hành; hành vi đồng thời chưa rõ. |
| Q13 | Auth/RBAC/audit/bảo mật/lỗi/retry/NFR? | Chưa đủ căn cứ trong BD. | Thiết kế logic chưa đủ cho triển khai. |
""",encoding="utf-8")

 (V/"VerificationResults.json").write_text(json.dumps({"project":"Meta Lift","scope":"V1.1 structural and traceability validation","overall_status":"NOT_RUN","render_status":"BLOCKED","approval_status":"NOT_PERFORMED"},ensure_ascii=False,indent=2)+"\n",encoding="utf-8")

 allp=[];spec={"UC":[f"ml-{i:02d}" for i in range(1,10)],"AC":[f"ac-{i:02d}" for i in range(1,11)],"Class":[f"CD-{i:02d}" for i in range(1,12)],"SD":[f"SD-{i:02d}" for i in range(1,12)]}
 for cat,ids in spec.items():
  root=ET.parse(D/cat/(S[cat][3]+".drawio")).getroot()
  for pid in ids:allp.append((cat,pid,pg(root,pid).get("name","")))
 lines=["# Render Review — Meta Lift V1.1","","**Trạng thái tổng thể:** BLOCKED — không có renderer/ứng dụng Draw.io cục bộ. Parse XML không được tính là render QA.","","| Loại | Trang | Tên | Trạng thái | Lý do |","|---|---|---|---|---|"]
 lines += [f"| {a} | {b} | {c.replace('|','/')} | BLOCKED | Chưa mở/render; Draw.io cục bộ không có. |" for a,b,c in allp]
 lines += ["","Đã rà soát trực quan: 0/41 trang. Không upload ra dịch vụ ngoài và không cài renderer."]
 (V/"RenderReview.md").write_text("\n".join(lines)+"\n",encoding="utf-8")
 (V/"QAReport.md").write_text("""# QA Report — Meta Lift V1.1

## Phạm vi

Kiểm tra XML, mã định danh, page count, trace tables và hash nguồn cho bốn cặp V1.1.

## Kết quả

Lần chạy mới nhất và self-test tự động nằm trong [VerificationResults.json](VerificationResults.json). Lệnh validator tự chạy bốn validator self-tests.

| Cổng | Trạng thái | Giới hạn |
|---|---|---|
| XML, IDs, pages, trace và source hashes | Theo VerificationResults.json | Chỉ kiểm tra cấu trúc và truy vết. |
| Validator self-tests | Theo VerificationResults.json | Fixture dương/âm. |
| Render 41 trang | BLOCKED | [RenderReview.md](RenderReview.md), 0/41 trang đã xem trực quan. |
| Phê duyệt nghiệp vụ | NOT_PERFORMED | Scaffold chưa nạp câu trả lời đã xác nhận; chưa có bằng chứng phê duyệt baseline. |

Không tuyên bố render, phê duyệt nghiệp vụ, baseline phát hành hoặc sẵn sàng triển khai.
""",encoding="utf-8")

def main():
 parser=argparse.ArgumentParser(description="Create the original V1.1 scaffold from preserved inputs.")
 parser.add_argument("--overwrite-active-candidate",action="store_true",help="allow replacing existing V1.1/control outputs; this discards later edits")
 args=parser.parse_args()
 existing=[
  D/"DocumentIndex.md",D/"README.md",D/"RequirementsTraceability.md",D/"DecisionLog.md",D/"OpenIssues.md",
  V/"source_inventory.json",V/"VerificationResults.json",V/"RenderReview.md",V/"QAReport.md",
  *(D/cat/f"{stem}.{suffix}" for cat,(_,_,_,stem) in S.items() for suffix in ("md","drawio")),
 ]
 existing=[path for path in existing if path.exists()]
 if existing and not args.overwrite_active_candidate:
  print("Refusing to overwrite maintained V1.1 documents. Restore a clean copy first and pass --overwrite-active-candidate only if replacing the candidate is intended.",file=sys.stderr)
  return 2
 write_inventory()
 for cat,(doc,title,src,dst) in S.items():
  xml_v11(cat)
  t=(D/cat/f"{src}.md").read_text(encoding="utf-8")
  t=mkheader(t,doc,title,dst+".drawio")
  t=md_updates(cat,t)
  (D/cat/f"{dst}.md").write_text(t.rstrip()+"\n",encoding="utf-8",newline="\n")
 write_support()
 print("Created V1.1 companions and support documents.")
 return 0

if __name__=="__main__":raise SystemExit(main())
