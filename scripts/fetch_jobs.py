#!/usr/bin/env python3
"""Fetch public recruitment notices from official Indian government portals only."""
import hashlib, json, re, time
from datetime import datetime, timezone, date
from pathlib import Path
from urllib.parse import urljoin, urlparse
import requests
from bs4 import BeautifulSoup

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "jobs.json"
HEADERS = {"User-Agent": "SarkariJobsNoticeBot/1.0 (+public recruitment notice index)"}
SOURCES = [
    {"name":"Staff Selection Commission","category":"SSC","url":"https://ssc.gov.in/","domains":["ssc.gov.in"]},
    {"name":"Union Public Service Commission","category":"UPSC","url":"https://upsc.gov.in/","domains":["upsc.gov.in"]},
    {"name":"Institute of Banking Personnel Selection","category":"Banking","url":"https://www.ibps.in/crp-updates/","domains":["ibps.in"]},
    {"name":"Railway Recruitment Boards","category":"Railway","url":"https://rrb.indianrailways.gov.in/","domains":["indianrailways.gov.in","rrbapply.gov.in"]},
    {"name":"Chhattisgarh Public Service Commission","category":"State Jobs","url":"https://psc.cg.gov.in/","domains":["psc.cg.gov.in"]},
    {"name":"Chhattisgarh Professional Examination Board","category":"State Jobs","url":"https://vyapam.cgstate.gov.in/","domains":["cgstate.gov.in"]},
]
KEYWORDS = re.compile(r"recruit|vacan|advertisement|employment|notification|apply|career|job|CEN|CRP|selection post|direct recruitment|ऑनलाइन आवेदन|भर्ती|विज्ञापन", re.I)
DATE = r"(\d{1,2}[-/.]\d{1,2}[-/.]\d{2,4})"
def norm(s): return re.sub(r"\s+", " ", s or "").strip()
def parse_date(s):
    s=s.replace("/", "-").replace(".", "-")
    for fmt in ("%d-%m-%Y","%d-%m-%y","%Y-%m-%d"):
        try:
            d=datetime.strptime(s,fmt).date()
            if d.year < 100: d=d.replace(year=2000+d.year)
            return d.isoformat()
        except ValueError: pass
    return ""
def extract(label, text, pattern, default="Not specified in extracted text"):
    m=re.search(pattern, text, re.I|re.S)
    return norm(m.group(1))[:180] if m else default
def safe_fetch(url, timeout=22):
    r=requests.get(url,headers=HEADERS,timeout=timeout)
    r.raise_for_status()
    if len(r.content)>12_000_000: raise ValueError("response too large")
    return r
def pdf_text(url):
    try:
        r=safe_fetch(url,30)
        if "pdf" not in r.headers.get("content-type","").lower() and not url.lower().endswith(".pdf"):
            return ""
        import fitz
        doc=fitz.open(stream=r.content,filetype="pdf")
        return "\n".join(p.get_text() for p in doc[:12])[:60000]
    except Exception as e:
        print("PDF extraction skipped:",url,str(e)[:120])
        return ""
def main():
    OUT.parent.mkdir(parents=True,exist_ok=True)
    now=datetime.now(timezone.utc).isoformat()
    found={}
    session=requests.Session(); session.headers.update(HEADERS)
    for source in SOURCES:
        try:
            page=safe_fetch(source["url"])
            soup=BeautifulSoup(page.text,"html.parser")
            candidates=[]
            for a in soup.select("a[href]"):
                title=norm(a.get_text(" ",strip=True))
                href=urljoin(source["url"],a.get("href",""))
                host=urlparse(href).hostname or ""
                if not title or len(title)<12 or not KEYWORDS.search(title): continue
                if not any(host==d or host.endswith("."+d) for d in source["domains"]): continue
                if href.startswith(("javascript:","mailto:")): continue
                candidates.append((title,href))
            seen=set()
            for title,url in candidates[:60]:
                key=url.split("#")[0]
                if key in seen: continue
                seen.add(key)
                body=""
                if url.lower().split("?")[0].endswith(".pdf"): body=pdf_text(url)
                elif len(title)<25:
                    try:
                        detail=safe_fetch(url)
                        body=BeautifulSoup(detail.text,"html.parser").get_text(" ",strip=True)[:20000]
                    except Exception: pass
                text=norm(title+" "+body)
                # Keep recruitment advertisements and application notices; skip generic results/admit-card notices.
                if not re.search(r"recruit|vacan|advertisement|employment|online application|apply online|direct recruitment|भर्ती|विज्ञापन|CEN|CRP", title, re.I):
                    continue
                last_raw=extract("last date",text,rf"(?:last date(?: for (?:submission|receipt|application))?|closing date| आवेदन की अंतिम तिथि)\s*[:\-]?\s*{DATE}","")
                last_date=parse_date(last_raw) if last_raw else ""
                status="Open / verify official notice" if not last_date else ("Open" if date.fromisoformat(last_date)>=date.today() else "Deadline passed")
                vacancies=extract("vacancies",text,r"(?:total\s+)?(?:number of )?(?:vacancies|posts)\s*[:\-]?\s*([\d,]+(?:\s*(?:posts|vacancies))?)")
                qualification=extract("qualification",text,r"(?:educational qualification|essential qualification|minimum qualification|योग्यता)\s*[:\-]?\s*(.{15,240}?)(?:age limit|pay scale|salary|fee|how to apply|last date)")
                age=extract("age",text,r"(?:age limit|age criteria|आयु सीमा)\s*[:\-]?\s*(.{5,140}?)(?:relaxation|qualification|application fee|how to apply|last date)")
                fee=extract("fee",text,r"(?:application fee|exam fee|fee details|आवेदन शुल्क)\s*[:\-]?\s*(.{5,140}?)(?:how to apply|important dates|last date|age limit)")
                salary=extract("salary",text,r"(?:pay scale|salary|pay level|वेतनमान)\s*[:\-]?\s*(.{5,120}?)(?:age limit|qualification|application fee|how to apply|last date)")
                digest=hashlib.sha256((source["category"]+"|"+title.lower()+"|"+url).encode()).hexdigest()[:18]
                apply=url if re.search(r"apply|application|registration|online",title,re.I) else source["url"]
                record={"id":digest,"title":title,"organization":source["name"],"category":source["category"],"noticeDate":"", "lastDate":last_date,"status":status,"vacancies":vacancies,"qualification":qualification,"ageLimit":age,"fee":fee,"salary":salary,"location":"See official notice","description":(norm(body)[:950] if body else "Official recruitment notice link. Open the notification to verify eligibility, dates, fees and post details."),"applyUrl":apply,"notificationUrl":url,"officialUrl":source["url"],"sourceName":source["name"],"isOfficialSource":True,"fetchedAt":now}
                found[digest]=record
            print(source["name"],"links:",len(candidates))
        except Exception as e:
            print("SOURCE ERROR",source["name"],str(e)[:250])
    data={"schemaVersion":1,"updatedAt":now,"sourceCount":len(SOURCES),"jobs":sorted(found.values(),key=lambda x:(x["status"]!="Open",x["lastDate"] or "9999-99-99"),reverse=False)}
    OUT.write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    print("Wrote",len(found),"official notice records to",OUT)
if __name__=="__main__": main()
