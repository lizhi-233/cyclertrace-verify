"""Offline heuristic scan of all reachable Git objects plus current tracked files.
Print only object IDs and pattern classes, never matched credentials or private strings.
Manual review remains necessary. No network access.
"""
import pathlib,re,subprocess,sys
root=pathlib.Path(__file__).resolve().parent.parent
def git(*args):
    return subprocess.check_output(["git",*args],cwd=root)
patterns={
    "private_key":rb"-----BEGIN (?:RSA |EC |OPENSSH |DSA |ENCRYPTED )?PRIVATE KEY-----",
    "github_token":rb"\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,})\b",
    "api_token":rb"\b(?:sk-[A-Za-z0-9_-]{26,}|AKIA[A-Z0-9]{16})\b",
    "embedded_secret":rb'(?i)(?:password|api[_-]?key|client[_-]?secret|access[_-]?token)\s*[:=]\s*["\x27][A-Za-z0-9_!@#$%+/-]{12,}["\x27]',
    "private_path":rb"(?i)(?:/workspace/(?:scratch|shared)/|/home/(?:agent)/|[A-Z]:\\Users\\[^\\/\r\n]+\\|file:///(?:home)/)",
    "mobile_number":rb"(?<![0-9A-Za-z])1[3-9][0-9]{9}(?![0-9A-Za-z])",
    "consumer_email":rb"(?i)[A-Za-z0-9._%+-]+@(?:163\.com|qq\.com|126\.com|gmail\.com|outlook\.com|hotmail\.com)\b",
}
# Build patterns by concatenation in regex source; a literal credential/path is
# never inserted into this repository. Match recognized formats only.
findings=[]
def scan(label,data):
    for name,pattern in patterns.items():
        if re.search(pattern,data):findings.append((label,name))
    if b"\x00" in data and label.startswith("blob"):
        findings.append((label,"binary_requires_manual_review"))
entries=git("rev-list","--objects","--all").splitlines()
objects=[line.split(b" ",1)[0] for line in entries]
types=subprocess.run(["git","cat-file","--batch-check=%(objectname) %(objecttype)"],input=b"\n".join(objects)+b"\n",stdout=subprocess.PIPE,check=True,cwd=root).stdout.splitlines()
counts={}
for row in types:
    oid,kind=row.decode().split();counts[kind]=counts.get(kind,0)+1
    if kind in ("commit","blob","tag"):
        scan(kind+" "+oid,git("cat-file",kind,oid))
for line in entries:
    if b" " in line:
        oid,path=line.split(b" ",1);scan("historical path "+oid.decode(),path)
for line in git("ls-files","-z").split(b"\x00"):
    if line:
        path=root/line.decode();scan("tracked "+line.decode(),path.read_bytes())
        scan("tracked path",line)
print("Reachable objects by type:",counts)
print("Tracked files:",len([x for x in git("ls-files","-z").split(b"\x00") if x]))
print("Heuristic findings:",len(findings))
for label,name in findings:print(label,name)
if findings:raise SystemExit(1)
