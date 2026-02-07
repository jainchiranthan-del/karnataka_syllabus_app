#!/usr/bin/env python3
"""
Extract text from PDFs in assets/pdfs/ and generate syllabus-aware quizzes for every
grade/subject using the syllabus mapping in lib/data/syllabus_data.dart.
Produces:
 - lib/data/generated_quizzes.json
 - lib/data/generated_quizzes.dart

This script uses PyPDF2 to extract text. It prefers fill-in-the-blank and true/false
questions based on chapter sentences and keywords.
"""
import os
import re
import json
import sys
from pathlib import Path

# We'll try to import PyPDF2; if missing, instruct the caller to install it.
try:
    import PyPDF2
except Exception as e:
    print("Missing PyPDF2. Run: pip install PyPDF2")
    raise

ROOT = Path(__file__).resolve().parents[1]
ASSETS_DIR = ROOT / 'assets' / 'pdfs'
SYLLABUS_DART = ROOT / 'lib' / 'data' / 'syllabus_data.dart'
OUT_JSON = ROOT / 'lib' / 'data' / 'generated_quizzes.json'
OUT_DART = ROOT / 'lib' / 'data' / 'generated_quizzes.dart'

# Helpers
split_sent_re = re.compile(r'[\.।!?]\s+')
word_re = re.compile(r"[A-Za-z0-9]+")

STOPWORDS = set([w.strip() for w in "the and for with from that this which into between their there were have has are is a an of in on to by as be or".split()])


def extract_text_from_pdf(path: Path) -> str:
    try:
        reader = PyPDF2.PdfReader(str(path))
    except Exception as e:
        print(f"Failed reading {path}: {e}")
        return ""
    out = []
    for page in reader.pages:
        try:
            out.append(page.extract_text() or "")
        except Exception:
            try:
                # fallback
                out.append(page.extract_text() or "")
            except Exception:
                out.append("")
    return "\n".join(out)


def first_sentence(text: str) -> str:
    t = text.replace('\n', ' ').strip()
    parts = split_sent_re.split(t)
    for p in parts:
        s = p.strip()
        if len(s) >= 20:
            return s
    return (t[:160] + '...') if len(t) > 160 else t


def extract_keywords(text: str, max_k=6):
    if not text or not text.strip():
        return []
    caps = []
    for m in re.finditer(r"\b([A-Z][a-z]{2,}(?:\s+[A-Z][a-z]{2,})*)\b", text):
        s = m.group(0).strip()
        if len(s.split()) <= 4 and s not in caps:
            caps.append(s)
    cleaned = re.sub(r'[^A-Za-z0-9\s]', ' ', text).lower()
    freq = {}
    for w in cleaned.split():
        if len(w) <= 3: continue
        if w in STOPWORDS: continue
        freq[w] = freq.get(w, 0) + 1
    frequent = sorted(freq.keys(), key=lambda k: -freq[k])
    result = caps + frequent
    seen = []
    for r in result:
        if r not in seen:
            seen.append(r)
        if len(seen) >= max_k:
            break
    return seen


def make_false_variant(sentence: str) -> str:
    if ' is ' in sentence:
        return sentence.replace(' is ', ' is not ', 1)
    if ' are ' in sentence:
        return sentence.replace(' are ', ' are not ', 1)
    m = re.search(r'\b(\d+)\b', sentence)
    if m:
        n = int(m.group(1))
        return sentence.replace(m.group(1), str(n+1), 1)
    return sentence + ' (this statement is incorrect)'


# Read syllabus mapping from Dart file (we only need textbookAsset paths and grade/subject/title)

def parse_syllabus_dart(path: Path):
    text = path.read_text(encoding='utf-8')
    # crude parsing: find entries like 'grade': { 'Subject': [ { 'title': '...', 'content': '...', 'textbookAsset': 'path', ... }, ... ] }
    # We'll look for lines with 'textbookAsset': 'assets/pdfs/....'
    entries = []
    grade = None
    subject = None
    for line in text.splitlines():
        gmatch = re.match(r"\s*'(?P<grade>[^']+)':\s*{", line)
        if gmatch:
            grade = gmatch.group('grade')
            continue
        smatch = re.match(r"\s*'(?P<subject>[^']+)':\s*\[", line)
        if smatch:
            subject = smatch.group('subject')
            continue
        tb = re.search(r"'textbookAsset'\s*:\s*'(?P<asset>[^']+)'", line)
        title = re.search(r"'title'\s*:\s*'(?P<title>[^']+)'", line)
        if tb and grade and subject:
            asset = tb.group('asset')
            tit = title.group('title') if title else ''
            entries.append({'grade': grade, 'subject': subject, 'title': tit, 'asset': asset})
    return entries


def generate_questions_for_text(text, title, grade, subject, num_questions=4):
    # split into sentences
    sentences = split_sent_re.split(text)
    summary = first_sentence(text)
    keywords = extract_keywords(text, max_k=8)
    questions = []
    import random
    for i in range(num_questions):
        roll = random.randint(0, 99)
        if keywords and roll < 60:
            # fill-in-the-blank
            chosen = None
            key = None
            for s in sentences:
                for k in keywords:
                    if k.lower() in s.lower() and len(s.strip())>20:
                        chosen = s.strip()
                        key = k
                        break
                if chosen:
                    break
            if chosen and key:
                blank = re.sub(re.escape(key), '_____', chosen, flags=re.IGNORECASE)
                # build distractors from other keywords
                pool = [k for k in keywords if k.lower()!=key.lower()]
                random.shuffle(pool)
                distractors = pool[:3]
                # fallback generic words
                for g in ['environment','mathematics','history','geography']:
                    if len(distractors)>=3: break
                    if g not in distractors: distractors.append(g)
                opts = [key] + distractors
                random.shuffle(opts)
                questions.append({'type':'blank','q': blank[:200], 'options': opts, 'answer': opts.index(key)})
                continue
        if summary and 60 <= roll < 85:
            true_stmt = summary[:200]
            false_stmt = make_false_variant(true_stmt)
            opts = [true_stmt, false_stmt]
            import random as _r
            _r.shuffle(opts)
            questions.append({'type':'tf','q':'Which statement about this chapter is correct?','options':opts,'answer':opts.index(true_stmt)})
            continue
        # fallback MCQ using titles: choose other titles from same subject if possible
        # We'll leave distractors generic if not available
        opts = [title]
        # attempt to pick some other titles later by caller
        questions.append({'type':'mcq','q': first_sentence(text)[:180] or f'Which chapter is about {subject}?','options': opts, 'answer':0})
    return questions


def main():
    print('Parsing syllabus...')
    entries = parse_syllabus_dart(SYLLABUS_DART)
    print(f'Found {len(entries)} syllabus entries')
    # map asset -> extracted text
    pdf_texts = {}
    for asset_path in sorted({e['asset'] for e in entries}):
        p = ROOT / asset_path
        if not p.exists():
            print(f'Warning: PDF not found: {p}')
            pdf_texts[asset_path] = ''
            continue
        # skip very large PDFs to avoid long extraction times in this environment
        try:
            size = p.stat().st_size
        except Exception:
            size = 0
        if size > 25 * 1024 * 1024:
            print(f'Skipping large PDF (>25MB): {asset_path} ({size} bytes)')
            pdf_texts[asset_path] = ''
            continue
        print(f'Extracting {asset_path}...')
        txt = extract_text_from_pdf(p)
        pdf_texts[asset_path] = txt

    generated = {}
    # We'll also collect titles per subject to enhance MCQ distractors
    subject_titles = {}
    for e in entries:
        key = (e['grade'], e['subject'])
        subject_titles.setdefault(key, []).append(e['title'])

    for e in entries:
        asset = e['asset']
        txt = pdf_texts.get(asset, '')
        title = e['title'] or f"{e['grade']} {e['subject']}"
        qs = generate_questions_for_text(txt, title, e['grade'], e['subject'], num_questions=5)
        # post-process MCQ fallbacks: fill other options with same-subject titles
        for q in qs:
            if q['type'] == 'mcq' and len(q['options'])<4:
                pool = [t for t in subject_titles.get((e['grade'], e['subject']), []) if t!=title]
                import random
                random.shuffle(pool)
                for p in pool:
                    if len(q['options'])>=4: break
                    if p not in q['options']:
                        q['options'].append(p)
                # pad with generic distractors
                for g in ['Mathematics','Science','History','Geography']:
                    if len(q['options'])>=4: break
                    if g not in q['options']: q['options'].append(g)
        gid = f"gen_{e['grade'].replace(' ','_')}_{e['subject'].replace(' ','_')}_{title.replace(' ','_')[:30]}"
        generated[gid] = {
            'id': gid,
            'title': title,
            'grade': e['grade'],
            'subject': e['subject'],
            'textbookAsset': asset,
            'questions': qs
        }

    OUT_JSON.write_text(json.dumps(generated, ensure_ascii=False, indent=2), encoding='utf-8')
    print('Wrote', OUT_JSON)

    # write a Dart file mapping
    with open(OUT_DART, 'w', encoding='utf-8') as f:
        f.write("// Generated quizzes from PDFs. Regenerate with tools/generate_quizzes_from_pdfs.py\n")
        f.write("const Map<String, dynamic> generatedQuizzes = ")
        json.dump(generated, f, ensure_ascii=False, indent=2)
        f.write(";\n")
    print('Wrote', OUT_DART)


if __name__ == '__main__':
    main()
