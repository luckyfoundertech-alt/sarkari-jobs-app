#!/usr/bin/env python3
"""Conservative crawler for recruitment links published on allow-listed official sites."""
import json, re, hashlib, time
from datetime import datetime, timezone
from html.parser import HTMLParser
from urllib.parse import urljoin, urlparse
from urllib.request import Request, urlopen

SOURCES = [
 {"name":"Staff Selection Commission","category":"SSC","url":"https://ssc.gov.in/"},
 {"name":"Union Public Service Commission","category":"UPSC","url":"https://upsc.gov.in/"},
 {"name":"Railway Recruitment Boards","category":"Railway","url":"https://rrb.indianrailways.gov.in/"},
 {"name":"Railway Recruitment Applications","category":"Railway","url":"https://www.rrbapply.gov.in/"},
 {"name":"Institute of Banking Personnel Selection","category":"Banking","url":"https://www.ibps.in/"},
 {"name":"State Bank of India Careers","category":"Banking","url":"https://sbi.bank.in/web/careers/current-openings"},
 {"name":"Reserve Bank of India Opportunities","category":"Banking","url":"https://opportunities.rbi.org.in/scripts/vacancies.aspx"},
 {"name":"Chhattisgarh Public Service Commission","category":"State Jobs","url":"https://psc.cg.gov.in/"},
 {"name":"Chhattisgarh Vyapam","category":"State Jobs","url":"https://vyapam.cgstate.gov.in/"},
 {"name":"Employment News","category":"State Jobs","url":"https://employmentnews.gov.in/"},
 {"name":"National Career Service","category":"State Jobs","url":"https://www.ncs.gov.in/"},
 {"name":"NABARD Careers","category":"Banking","url":"https://www.nabard.org/careers-notices1.aspx?cid=693&id=26"},
 {"name":"SEBI Vacancies","category":"Banking","url":"https://www.sebi.gov.in/sebiweb/about/AboutAction.do?doVacancies=yes"},
 {"name":"UPSSSC","category":"State Jobs","url":"https://upsssc.gov.in/"},
 {"name":"TNPSC","category":"State Jobs","url":"https://www.tnpsc.gov.in/"},
 {"name":"BPSC","category":"State Jobs","url":"https://bpsc.bihar.gov.in/"},
 {"name":"UPPSC","category":"State Jobs","url":"https://uppsc.up.nic.in/"},

 {"name":"Haryana Public Service Commission","category":"State Jobs","url":"https://hpsc.gov.in/"},
 {"name":"Madhya Pradesh Public Service Commission","category":"State Jobs","url":"https://mppsc.mp.gov.in/"},
 {"name":"Maharashtra Public Service Commission","category":"State Jobs","url":"https://mpsc.gov.in/"},
 {"name":"Odisha Public Service Commission","category":"State Jobs","url":"https://opsc.gov.in/"},
 {"name":"Assam Public Service Commission","category":"State Jobs","url":"https://apsc.nic.in/"},
 {"name":"Kerala Public Service Commission","category":"State Jobs","url":"https://www.keralapsc.gov.in/"},
 {"name":"Karnataka Public Service Commission","category":"State Jobs","url":"https://kpsc.kar.nic.in/"},
 {"name":"Uttarakhand Public Service Commission","category":"State Jobs","url":"https://psc.uk.gov.in/"},
 {"name":"Jharkhand Public Service Commission","category":"State Jobs","url":"https://jpsc.gov.in/"},
 {"name":"Rajasthan Public Service Commission","category":"State Jobs","url":"https://rpsc.rajasthan.gov.in/"},
 {"name":"Gujarat Public Service Commission","category":"State Jobs","url":"https://gpsc.gujarat.gov.in/"},
 {"name":"Himachal Pradesh Public Service Commission","category":"State Jobs","url":"https://hppsc.hp.gov.in/"},
 {"name":"Punjab Subordinate Services Selection Board","category":"State Jobs","url":"https://sssb.punjab.gov.in/"},
 {"name":"Delhi Subordinate Services Selection Board","category":"State Jobs","url":"https://dsssb.delhi.gov.in/"},
 {"name":"Airport Authority of India Careers","category":"Central Jobs","url":"https://www.aai.aero/en/careers"},
 {"name":"Food Corporation of India","category":"Central Jobs","url":"https://fci.gov.in/"},
 {"name":"India Post Recruitment","category":"Central Jobs","url":"https://indiapost.gov.in/"},
 {"name":"DRDO Recruitment","category":"Central Jobs","url":"https://www.drdo.gov.in/drdo/careers"},
 {"name":"ISRO Careers","category":"Central Jobs","url":"https://www.isro.gov.in/Career.html"},
 {"name":"AIIMS Exams","category":"Medical","url":"https://aiimsexams.ac.in/"},
 {"name":"National Testing Agency","category":"Central Jobs","url":"https://nta.ac.in/Recruitment"},
]
TERMS = re.compile(r"recruitment|recruiting|vacanc(?:y|ies)|career|advertisement|notification for|apply online|online application|selection post|engagement of|walk.?in interview", re.I)
EXCLUDE = re.compile(r"result|score|marks|admit card|answer key|syllabus|tender|quotation|press release|annual report|exam date|exam city|response sheet|cut.?off|provisional answer", re.I)
class Anchors(HTMLParser):
 def __init__(self):
  super().__init__(); self.href=None; self.buf=[]; self.items=[]
 def handle_starttag(self, tag, attrs):
  if tag.lower()=="a":
   self.href=dict(attrs).get("href"); self.buf=[]
 def handle_data(self, data):
  if self.href is not None: self.buf.append(data)
 def handle_endtag(self, tag):
  if tag.lower()=="a" and self.href is not None:
   self.items.append((self.href," ".join(" ".join(self.buf).split())))
   self.href=None; self.buf=[]

def allowed(url, root):
 p=urlparse(url); base=urlparse(root)
 host=(p.hostname or "").lower(); root_host=(base.hostname or "").lower()
 return p.scheme in ("http","https") and (host==root_host or host.endswith("."+root_host))

def fetch(url):
 req=Request(url,headers={"User-Agent":"SarkariJobsResearchBot/1.0 (public recruitment link index)","Accept":"text/html,application/xhtml+xml"})
 with urlopen(req,timeout=18) as r:
  if r.status!=200: return ""
  data=r.read(2_500_000)
  return data.decode(r.headers.get_content_charset() or "utf-8","replace")

def main():
 found={}
 health=[]
 for src in SOURCES:
  try:
   html=fetch(src["url"]); parser=Anchors(); parser.feed(html)
   added=0
   for href,label in parser.items:
    title=re.sub(r"\s+"," ",label).strip(" -|:•")
    if len(title)<9 or len(title)>180 or not TERMS.search(title) or EXCLUDE.search(title): continue
    link=urljoin(src["url"],href)
    if not allowed(link,src["url"]): continue
    if link.rstrip("/") == src["url"].rstrip("/"): continue
    if not (urlparse(link).path.lower().endswith(".pdf") or re.search(r"recruit|career|vacan|notice|advert|apply|job|tender",urlparse(link).path,re.I) or TERMS.search(title)): continue
    key=hashlib.sha256((src["name"].lower()+"|"+re.sub(r"[^a-z0-9]","",title.lower())).encode()).hexdigest()[:18]
    found[key]={"id":key,"title":title,"organization":src["name"],"category":src["category"],
      "qualification":"See official notification","location":"See official notification",
      "lastDate":"See official notification","vacancies":"See official notification",
      "salary":"See official notification","description":"Recruitment link discovered on the recruiting body's official website. Open the original notice to verify eligibility, dates, vacancies and fees.",
      "applyUrl":link if re.search(r"apply|registration|online.?application", title + " " + urlparse(link).path, re.I) else "","notificationUrl":link,"ageLimit":"See official notification",
      "fee":"See official notification","status":"Check official notice","sourceName":src["name"],
      "officialUrl":src["url"],"isOfficialSource":True}
    added+=1
   health.append({"source":src["name"],"status":"checked","links_found":added})
  except Exception as e:
   health.append({"source":src["name"],"status":"unavailable","reason":str(e)[:180]})
  time.sleep(0.4)
 payload={"generatedAt":datetime.now(timezone.utc).isoformat(),"refreshHours":6,
  "notice":"Only links discovered on allow-listed recruiting-body domains are listed. Dates, eligibility, fees and vacancies are not guessed; read the linked official notice.",
  "sourceHealth":health,"jobs":list(found.values())}
 with open("data/jobs.json","w",encoding="utf-8") as f: json.dump(payload,f,ensure_ascii=False,indent=2)
 print("Official notice links indexed:",len(found))
 print("Sources checked:",len(health),"unavailable:",sum(x["status"]!="checked" for x in health))
if __name__=="__main__": main()
