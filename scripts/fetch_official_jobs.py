#!/usr/bin/env python3
"""Multi-page official recruitment crawler with conservative PDF/HTML extraction."""
import hashlib, json, re, time
from collections import deque
from datetime import datetime, timezone, date
from html.parser import HTMLParser
from io import BytesIO
from urllib.parse import urljoin, urlparse, urldefrag, parse_qs
from urllib.request import Request, urlopen
try:
    from pypdf import PdfReader
except ImportError:
    PdfReader = None

SOURCES = [
("SSC","SSC","https://ssc.gov.in/"),("UPSC","UPSC","https://upsc.gov.in/"),
("Railway Recruitment Boards","Railway","https://rrbcdg.gov.in/"),("RRB Apply","Railway","https://www.rrbapply.gov.in/"),
("IBPS","Banking","https://www.ibps.in/"),("SBI Careers","Banking","https://sbi.bank.in/web/careers/current-openings"),
("RBI Opportunities","Banking","https://opportunities.rbi.org.in/scripts/vacancies.aspx"),
("CGPSC","State Jobs","https://psc.cg.gov.in/"),("CG Vyapam","State Jobs","https://vyapam.cgstate.gov.in/"),
("Employment News","Central Jobs","https://employmentnews.gov.in/"),("NABARD","Banking","https://www.nabard.org/careers-notices1.aspx?cid=693&id=26"),
("SEBI","Banking","https://www.sebi.gov.in/sebiweb/about/AboutAction.do?doVacancies=yes"),
("UPSSSC","State Jobs","https://upsssc.gov.in/"),("TNPSC","State Jobs","https://www.tnpsc.gov.in/"),
("BPSC","State Jobs","https://bpsc.bihar.gov.in/"),("UPPSC","State Jobs","https://uppsc.up.nic.in/"),
("HPSC","State Jobs","https://hpsc.gov.in/"),("MPPSC","State Jobs","https://mppsc.mp.gov.in/"),
("MPSC","State Jobs","https://mpsc.gov.in/"),("OPSC","State Jobs","https://opsc.gov.in/"),
("Kerala PSC","State Jobs","https://www.keralapsc.gov.in/"),("JPSC","State Jobs","https://jpsc.gov.in/"),
("RPSC","State Jobs","https://rpsc.rajasthan.gov.in/"),("DSSSB","State Jobs","https://dsssb.delhi.gov.in/"),
("AAI","Central Jobs","https://www.aai.aero/en/careers"),("FCI","Central Jobs","https://fci.gov.in/"),
("India Post","Central Jobs","https://indiapost.gov.in/"),("DRDO","Central Jobs","https://www.drdo.gov.in/drdo/careers"),
("ISRO","Central Jobs","https://www.isro.gov.in/Career.html"),("AIIMS Exams","Medical","https://aiimsexams.ac.in/"),
("NTA Recruitment","Central Jobs","https://nta.ac.in/Recruitment"),
]
JOB_WORDS = re.compile(r"recruit|vacan|career|advert|notification|apply|application|appointment|engagement|walk.?in|भर्ती|रिक्ति|विज्ञापन|नियुक्ति", re.I)
BAD_WORDS = re.compile(r"result|admit.?card|answer.?key|syllabus|tender|press.?release|annual.?report|exam.?date|cut.?off|scheme|quotation|purchase|license|licence|corrigendum.*result", re.I)
class PageParser(HTMLParser):
    def __init__(self):
        super().__init__(); self.href=None; self.anchor=[]; self.links=[]; self.text=[]; self.skip=0
    def handle_starttag(self, tag, attrs):
        if tag in ("script","style","noscript"): self.skip += 1
        if tag == "a": self.href=dict(attrs).get("href"); self.anchor=[]
    def handle_endtag(self, tag):
        if tag in ("script","style","noscript") and self.skip: self.skip -= 1
        if tag == "a" and self.href is not None:
            self.links.append((self.href," ".join(" ".join(self.anchor).split()))); self.href=None
    def handle_data(self, data):
        if self.skip: return
        if self.href is not None: self.anchor.append(data)
        if data.strip(): self.text.append(data.strip())
def get(url, limit=6000000):
    req=Request(url, headers={"User-Agent":"Mozilla/5.0 (compatible; SarkariJobsOfficialNoticeBot/3.0)","Accept":"text/html,application/pdf,*/*"})
    with urlopen(req, timeout=22) as r: return r.read(limit), r.headers.get("Content-Type","").lower(), r.geturl()
def clean(s): return re.sub(r"\s+"," ",s or "").strip()
def extract_pdf(data):
    if not PdfReader: return ""
    try: return clean(" ".join((p.extract_text() or "") for p in PdfReader(BytesIO(data), strict=False).pages[:35]))[:65000]
    except Exception: return ""
def extract_value(patterns, body, limit=220):
    for pattern in patterns:
        m=re.search(pattern,body,re.I)
        if m:
            value=clean(m.group(1)).strip(" :-,;.")
            if value and len(value)<=limit: return value
    return "See official notification"
def parse_details(body, title, url, is_pdf):
    vacancy=extract_value([
      r"(?:total\s+(?:number\s+of\s+)?vacanc(?:y|ies)|no\.?\s+of\s+vacanc(?:y|ies)|vacanc(?:y|ies)\s*(?:are|is)?\s*[:：-])\s*([0-9,]+(?:\s*(?:posts?|vacancies))?)",
      r"(?:कुल\s+रिक्तियां?|पदों?\s+की\s+कुल\s+संख्या)\s*[:：-]?\s*([0-9,]+)"],body)
    last=extract_value([
      r"(?:last\s+date(?:\s+for\s+(?:submission|receipt|apply))?|closing\s+date|last\s+date\s+to\s+apply| आवेदन\s+की\s+अंतिम\s+तिथि)\s*[:：-]?\s*((?:[0-3]?\d[./-][01]?\d[./-]20\d{2})|(?:\d{1,2}\s+[A-Za-z]+\s+20\d{2}))"],body,100)
    age=extract_value([r"(?:age\s+limit|age\s+as\s+on|आयु\s+सीमा)\s*[:：-]?\s*([^.;\n]{3,120})"],body,130)
    fee=extract_value([r"(?:application\s+fee|examination\s+fee| आवेदन\s+शुल्क)\s*[:：-]?\s*([^.;\n]{3,120})"],body,130)
    salary=extract_value([r"(?:pay\s+scale|pay\s+level|salary|remuneration|वेतनमान)\s*[:：-]?\s*([^.;\n]{3,140})"],body,150)
    qualification=extract_value([r"(?:educational\s+qualification|essential\s+qualification|minimum\s+qualification|qualification|शैक्षणिक\s+योग्यता)\s*[:：-]?\s*([^.;\n]{8,220})"],body,230)
    location=extract_value([r"(?:place\s+of\s+posting|job\s+location|posting\s+at|location|कार्य\s+स्थल)\s*[:：-]?\s*([^.;\n]{3,120})"],body,130)
    notice_date=extract_value([r"(?:dated?|date\s+of\s+advertisement|notification\s+date)\s*[:：-]?\s*((?:[0-3]?\d[./-][01]?\d[./-]20\d{2})|(?:\d{1,2}\s+[A-Za-z]+\s+20\d{2}))"],body,100)
    status="Verify official notification"
    dm=re.search(r"(\d{1,2})[./-](\d{1,2})[./-](20\d{2})",last)
    if dm:
        try: status="Open" if date(int(dm.group(3)),int(dm.group(2)),int(dm.group(1)))>=datetime.now(timezone.utc).date() else "Closed"
        except ValueError: pass
    fields=[vacancy,last,age,fee,salary,qualification,location]
    verified=sum(v!="See official notification" for v in fields)
    summary=[]
    for label,value in [("Vacancies",vacancy),("Qualification",qualification),("Age limit",age),("Application fee",fee),("Salary",salary),("Location",location),("Last date",last)]:
        if value!="See official notification": summary.append(label+": "+value)
    description=(" | ".join(summary) if summary else "The official recruitment notice was found. Read the original notification for complete details.")+" Always verify eligibility and dates in the official notice."
    return {"vacancies":vacancy,"lastDate":last,"ageLimit":age,"fee":fee,"salary":salary,"qualification":qualification,"location":location,"noticeDate":notice_date,"status":status,"description":description,"applyUrl":"","verifiedFields":verified,"extractionType":"pdf_text" if is_pdf else ("html_text" if body else "notice_link")}
def main():
    jobs={}; health=[]
    for org,cat,root in SOURCES:
        root_host=(urlparse(root).hostname or "").lower()
        queue=deque([(root,0)]); visited=set(); found=0; pages=0; errors=[]
        while queue and pages<6 and found<35:
            page,depth=queue.popleft()
            if page in visited: continue
            visited.add(page); pages+=1
            try:
                raw,ctype,final=get(page)
                is_pdf=raw[:4]==b"%PDF" or "pdf" in ctype
                if is_pdf:
                    body=extract_pdf(raw); title=urlparse(final).path.rsplit("/",1)[-1].replace("_"," ").replace("-"," ")
                    if body and (JOB_WORDS.search(body[:5000]) or JOB_WORDS.search(title)) and not BAD_WORDS.search(title+" "+body[:1000]):
                        d=parse_details(body,title,final,True); key=hashlib.sha256((org+"|"+final).lower().encode()).hexdigest()[:18]
                        jobs[final]={"id":key,"title":title[:180],"organization":org,"category":cat,**d,"notificationUrl":final,"sourceName":org,"officialUrl":root,"isOfficialSource":True}
                        found+=1
                    continue
                parser=PageParser(); parser.feed(raw.decode("utf-8","replace"))
                page_text=clean(" ".join(parser.text))[:70000]
                for href,label in parser.links:
                    link=urldefrag(urljoin(final,href))[0]
                    parsed=urlparse(link); host=(parsed.hostname or "").lower()
                    if parsed.scheme not in ("http","https") or not (host==root_host or host.endswith("."+root_host)): continue
                    text=clean(label) or parsed.path.rsplit("/",1)[-1].replace("_"," ").replace("-"," ")
                    path=(parsed.path+" "+text).lower()
                    if len(text)<8 or len(text)>220 or BAD_WORDS.search(path): continue
                    looks_pdf=parsed.path.lower().endswith(".pdf") or "pdf" in parse_qs(parsed.query).get("type",[""])[0].lower()
                    looks_notice=bool(JOB_WORDS.search(text+" "+path))
                    if looks_pdf or looks_notice:
                        try:
                            data,ct2,final2=get(link)
                            pdf=data[:4]==b"%PDF" or "pdf" in ct2
                            body=extract_pdf(data) if pdf else ""
                            if not pdf:
                                pp=PageParser(); pp.feed(data.decode("utf-8","replace")); body=clean(" ".join(pp.text))[:60000]
                            if BAD_WORDS.search(text+" "+body[:800]) or (not looks_notice and not JOB_WORDS.search(body[:5000])): continue
                            title=text if len(text)>10 else parsed.path.rsplit("/",1)[-1]
                            d=parse_details(body,title,final2,pdf)
                            key=hashlib.sha256((org+"|"+final2).lower().encode()).hexdigest()[:18]
                            apply_url=final2 if re.search(r"apply|registration|application",final2+" "+text,re.I) else ""
                            d["applyUrl"]=apply_url
                            jobs[final2]={"id":key,"title":title[:180],"organization":org,"category":cat,**d,"notificationUrl":final2,"sourceName":org,"officialUrl":root,"isOfficialSource":True}
                            found+=1
                        except Exception: pass
                    elif depth<2 and re.search(r"recruit|career|vacan|notice|advert|job|opportun|employment",path,re.I) and link not in visited:
                        queue.append((link,depth+1))
                # Also treat a detail page as a notice when its content is explicitly about recruitment.
                if depth>0 and JOB_WORDS.search(page_text[:5000]) and not BAD_WORDS.search(page_text[:1000]):
                    title=clean(parser.text[0] if parser.text else "Official recruitment notice")
                    d=parse_details(page_text,title,final,False)
                    if d["verifiedFields"]>0:
                        key=hashlib.sha256((org+"|"+final).lower().encode()).hexdigest()[:18]
                        jobs[final]={"id":key,"title":title[:180],"organization":org,"category":cat,**d,"notificationUrl":final,"sourceName":org,"officialUrl":root,"isOfficialSource":True}
            except Exception as e: errors.append(str(e)[:120])
            time.sleep(.12)
        health.append({"source":org,"status":"checked" if pages else "unavailable","pages_scanned":pages,"notices_found":found,"error":errors[0] if errors else ""})
        time.sleep(.15)
    result=sorted(jobs.values(),key=lambda j:(j["status"]=="Open",j["verifiedFields"],j["noticeDate"]),reverse=True)
    payload={"generatedAt":datetime.now(timezone.utc).isoformat(),"refreshHours":6,"sourceCount":len(SOURCES),"notice":"Official-source notices only. Text PDFs and readable HTML pages are parsed. Scanned/image-only PDFs need OCR and may show unverified fields. Missing values are never guessed; confirm all details in the original notice.","sourceHealth":health,"jobs":result}
    with open("data/jobs.json","w",encoding="utf-8") as f: json.dump(payload,f,ensure_ascii=False,indent=2)
    print("Sources:",len(SOURCES),"Notices:",len(result),"PDF parsed:",sum(j["extractionType"]=="pdf_text" for j in result),"HTML parsed:",sum(j["extractionType"]=="html_text" for j in result),"with extracted fields:",sum(j["verifiedFields"]>0 for j in result),"unavailable:",sum(x["status"]!="checked" for x in health))
if __name__=="__main__": main()
