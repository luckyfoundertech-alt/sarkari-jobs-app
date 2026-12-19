#!/usr/bin/env python3
"""Official recruitment notice crawler with PDF text extraction."""
import hashlib,json,re,time
from datetime import datetime,timezone,date
from html.parser import HTMLParser
from urllib.parse import urljoin,urlparse,urldefrag
from urllib.request import Request,urlopen
from io import BytesIO
try:
 from pypdf import PdfReader
except ImportError: PdfReader=None
SOURCES=[
("SSC","SSC","https://ssc.gov.in/"),("UPSC","UPSC","https://upsc.gov.in/"),
("Railway Recruitment Boards","Railway","https://rrbcdg.gov.in/"),
("RRB Apply","Railway","https://www.rrbapply.gov.in/"),("IBPS","Banking","https://www.ibps.in/"),
("SBI Careers","Banking","https://sbi.bank.in/web/careers/current-openings"),
("RBI Opportunities","Banking","https://opportunities.rbi.org.in/scripts/vacancies.aspx"),
("CGPSC","State Jobs","https://psc.cg.gov.in/"),("CG Vyapam","State Jobs","https://vyapam.cgstate.gov.in/"),
("Employment News","Central Jobs","https://employmentnews.gov.in/"),
("NABARD","Banking","https://www.nabard.org/careers-notices1.aspx?cid=693&id=26"),
("SEBI","Banking","https://www.sebi.gov.in/sebiweb/about/AboutAction.do?doVacancies=yes"),
("UPSSSC","State Jobs","https://upsssc.gov.in/"),("TNPSC","State Jobs","https://www.tnpsc.gov.in/"),
("BPSC","State Jobs","https://bpsc.bihar.gov.in/"),("UPPSC","State Jobs","https://uppsc.up.nic.in/"),
("HPSC","State Jobs","https://hpsc.gov.in/"),("MPPSC","State Jobs","https://mppsc.mp.gov.in/"),
("MPSC","State Jobs","https://mpsc.gov.in/"),("OPSC","State Jobs","https://opsc.gov.in/"),
("Kerala PSC","State Jobs","https://www.keralapsc.gov.in/"),("JPSC","State Jobs","https://jpsc.gov.in/"),
("RPSC","State Jobs","https://rpsc.rajasthan.gov.in/"),("DSSSB","State Jobs","https://dsssb.delhi.gov.in/"),
("AAI","Central Jobs","https://www.aai.aero/en/careers"),("FCI","Central Jobs","https://fci.gov.in/"),
("India Post","Central Jobs","https://indiapost.gov.in/"),("DRDO","Central Jobs","https://www.drdo.gov.in/drdo/careers"),
("ISRO","Central Jobs","https://www.isro.gov.in/Career.html"),("AIIMS","Medical","https://aiimsexams.ac.in/"),
("NTA","Central Jobs","https://nta.ac.in/Recruitment")]
RE=re.compile(r"recruit|vacanc|career|advertisement|notification|apply online|application form|walk.?in|भर्ती|रिक्ति|विज्ञापन",re.I)
BAD=re.compile(r"result|admit.?card|answer.?key|syllabus|tender|press.?release|annual.?report|exam.?date|cut.?off|career.?center|scheme",re.I)
class Links(HTMLParser):
 def __init__(self): super().__init__(); self.href=None; self.buf=[]; self.rows=[]
 def handle_starttag(self,t,a):
  if t=="a": self.href=dict(a).get("href"); self.buf=[]
 def handle_data(self,d):
  if self.href is not None:self.buf.append(d)
 def handle_endtag(self,t):
  if t=="a" and self.href is not None:self.rows.append((self.href," ".join(" ".join(self.buf).split())));self.href=None
def get(url,limit=5000000):
 q=Request(url,headers={"User-Agent":"Mozilla/5.0 (compatible; SarkariJobsNoticeBot/2.0)","Accept":"text/html,application/pdf,*/*"})
 with urlopen(q,timeout=20) as r:return r.read(limit),r.headers.get("Content-Type","").lower(),r.geturl()
def textpdf(url):
 if not PdfReader:return ""
 try:
  b,ct,_=get(url)
  if b[:4]!=b"%PDF" and "pdf" not in ct:return ""
  return re.sub(r"\s+"," "," ".join((p.extract_text() or "") for p in PdfReader(BytesIO(b),strict=False).pages[:20]))[:40000]
 except Exception:return ""
def field(patterns,body):
 for p in patterns:
  m=re.search(p,body,re.I)
  if m:
   v=re.sub(r"\s+"," ",m.group(1)).strip(" :-,;.")
   if v and len(v)<180:return v
 return "See official notification"
def parse(body,title,url):
 vacancy=field([r"(?:total\s+(?:number\s+of\s+)?vacanc(?:y|ies)|no\.?\s+of\s+vacanc(?:y|ies)|vacanc(?:y|ies)\s*[:：-])\s*(?:is|are)?\s*([\d,]+(?:\s+posts?)?)",r"(?:कुल\s+रिक्तियां?|पदों?\s+की\s+कुल\s+संख्या)\s*[:：-]?\s*([\d,]+)"],body)
 last=field([r"(?:last\s+date(?:\s+for\s+(?:submission|receipt|apply))?|closing\s+date|last\s+date\s+to\s+apply)\s*[:：-]?\s*([0-3]?\d[./-][01]?\d[./-]20\d{2}|\d{1,2}\s+[A-Za-z]+\s+20\d{2})"],body)
 age=field([r"(?:age\s+limit|age\s+as\s+on)\s*[:：-]?\s*([^.;]{3,100})"],body)
 fee=field([r"(?:application\s+fee|examination\s+fee)\s*[:：-]?\s*([^.;]{3,100})"],body)
 salary=field([r"(?:pay\s+scale|pay\s+level|salary|remuneration)\s*[:：-]?\s*([^.;]{3,120})"],body)
 qual=field([r"(?:educational\s+qualification|essential\s+qualification|minimum\s+qualification)\s*[:：-]?\s*([^.;]{8,180})"],body)
 loc=field([r"(?:place\s+of\s+posting|job\s+location|posting\s+at)\s*[:：-]?\s*([^.;]{3,100})"],body)
 status="Check official notice"; m=re.search(r"(\d{1,2})[./-](\d{1,2})[./-](20\d{2})",last)
 if m:
  try:status="Open" if date(int(m.group(3)),int(m.group(2)),int(m.group(1)))>=datetime.now(timezone.utc).date() else "Closed"
  except ValueError:pass
 n=sum(x!="See official notification" for x in [vacancy,last,age,fee,salary,qual,loc])
 summary=f"{title}. "+("Vacancies: "+vacancy+". " if vacancy!="See official notification" else "")+("Eligibility: "+qual+". " if qual!="See official notification" else "")+("Last date: "+last+". " if last!="See official notification" else "")+"Please read the complete official notification."
 return {"vacancies":vacancy,"lastDate":last,"ageLimit":age,"fee":fee,"salary":salary,"qualification":qual,"location":loc,"status":status,"description":summary,"applyUrl":url if re.search(r"apply|registration|application",url,re.I) else "","verifiedFields":n,"extractionType":"pdf_text" if body else "notice_link"}
def main():
 jobs={};health=[]
 for org,cat,root in SOURCES:
  try:
   raw,ct,base=get(root,3000000); html=raw.decode("utf-8","replace") if "html" in ct or b"<html" in raw[:1000].lower() else ""
   p=Links();p.feed(html);seen=set();count=0
   for href,label in p.rows:
    title=" ".join(label.split()).strip(" -|:•");link=urldefrag(urljoin(base,href))[0];host=(urlparse(link).hostname or "").lower();rh=(urlparse(base).hostname or "").lower();path=urlparse(link).path.lower()
    if len(title)<12 or len(title)>180 or not RE.search(title) or BAD.search(title):continue
    if not (host==rh or host.endswith("."+rh)) or link in seen or link.rstrip("/") == base.rstrip("/"):continue
    if not(path.endswith(".pdf") or re.search(r"recruit|career|vacan|notice|advert|apply|job|download",path)):continue
    seen.add(link);body=textpdf(link) if path.endswith(".pdf") else ""
    d=parse(body,title,link);key=hashlib.sha256((org+"|"+link).lower().encode()).hexdigest()[:18]
    jobs[link]={"id":key,"title":title,"organization":org,"category":cat,**d,"notificationUrl":link,"sourceName":org,"officialUrl":root,"isOfficialSource":True}
    count+=1
    if count>=30:break
   health.append({"source":org,"status":"checked","links_found":count})
  except Exception as e:health.append({"source":org,"status":"unavailable","reason":str(e)[:150]})
  time.sleep(.2)
 result=sorted(jobs.values(),key=lambda j:(j["status"]=="Open",j["verifiedFields"]),reverse=True)
 payload={"generatedAt":datetime.now(timezone.utc).isoformat(),"refreshHours":6,"notice":"Only official portal notices. Text-based PDFs are parsed; scanned PDFs and fields not found remain unverified. Missing details are never guessed.","sourceHealth":health,"jobs":result}
 with open("data/jobs.json","w",encoding="utf-8") as f:json.dump(payload,f,ensure_ascii=False,indent=2)
 print("Notices:",len(result),"PDF parsed:",sum(x["extractionType"]=="pdf_text" for x in result),"with extracted fields:",sum(x["verifiedFields"]>0 for x in result),"sources unavailable:",sum(x["status"]!="checked" for x in health))
if __name__=="__main__":main()
