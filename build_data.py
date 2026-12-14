# -*- coding: utf-8 -*-
"""扫描资源目录，生成平台内嵌的 DATA JSON。"""
import os, re, json

import os as _os
_BASE = _os.path.dirname(_os.path.abspath(__file__))
# 优先用本地平台目录（脱离U盘也能重建）；本地没有时回退到U盘源目录
SRC_NCE = _BASE + "/新概念网课" if _os.path.isdir(_BASE + "/新概念网课") else "/Volumes/aigo U393/新概念英语（新东方800102霍娜）"
SRC_AUD = _BASE + "/七上音频" if _os.path.isdir(_BASE + "/七上音频") else "/Volumes/aigo U393/七上英语音频"

def stage_of(n):
    return 1 if n <= 81 else (2 if n <= 90 else 3)

def build_nce():
    out = []
    for name in sorted(os.listdir(SRC_NCE)):
        m = re.match(r"Lesson\s+(\d+)-(\d+)\s+(.+)", name)
        if not m:
            continue
        start, end = int(m.group(1)), int(m.group(2))
        title = m.group(3).strip()
        folder = os.path.join(SRC_NCE, name)
        if not os.path.isdir(folder):
            continue
        videos = []
        for f in sorted(os.listdir(folder)):
            if not f.lower().endswith(".mp4") or f.startswith("._"):
                continue
            # 提取语法主题
            gm = re.search(r"语法讲解[-－—](.+?)\.mp4$", f)
            grammar = gm.group(1).strip() if gm else ""
            # 归类视频类型并生成友好标签
            if "预习" in f:
                label = "① 预习"
            elif "语法讲解" in f:
                label = "② 语法：" + (grammar or "本课语法")
            elif "单词讲解" in f:
                label = "单词讲解"
            elif "课文讲解" in f:
                label = "③ 课文讲解"
            elif "单词句型" in f:
                label = "④ 单词句型"
            elif "知识拓展" in f:
                label = "⑤ 知识拓展"
            else:
                label = f.replace(".mp4", "")
            # 真实体积(MB)，用于「缓存整课」显示准确占用
            try:
                size_mb = round(_os.path.getsize(_os.path.join(folder, f)) / 1048576, 1)
            except OSError:
                size_mb = 25
            videos.append({
                "file": f,
                "label": label,
                "grammar": grammar,
                "size": size_mb,
                "url": f"新概念网课/{name}/{f}"
            })
        videos.sort(key=lambda v: (0 if v["label"].startswith("①") else 1 if v["label"].startswith("②") else 2 if v["label"].startswith("③") else 3 if v["label"].startswith("④") else 4 if v["label"].startswith("⑤") else 5, v["label"]))
        out.append({
            "id": start, "start": start, "end": end, "title": title,
            "stage": stage_of(start), "folder": name, "videos": videos
        })
    return out

UNIT_META = [
    ("Starter", "Welcome to junior high", "名词单复数 / 冠词 / there be / 一般将来时", ["3页", "5页", "6页", "9页", "10页"]),
    ("Unit 1", "A new start", "代词 Pronouns", ["17页", "20页", "21页", "22页", "23页", "25页"]),
    ("Unit 2", "More than fun", "一般现在时 Simple present", ["32页", "36页", "37页", "38页", "39页", "40页"]),
    ("Unit 3", "Family ties", "物主名词 Possessive nouns", ["48页", "52页", "53页", "54页", "55页", "56页"]),
    ("Unit 4", "Time to celebrate", "频度副词 Adverbs of frequency", ["64", "68", "69", "70", "71", "72"]),
    ("Unit 5", "The power of plants", "一般将来时 Simple future", ["81", "84", "85", "86", "87", "88"]),
    ("Unit 6", "Fantastic friends", "现在进行时 Present continuous", ["96", "101", "102", "103", "104"]),
]

def build_g7():
    audios = [f for f in os.listdir(SRC_AUD) if f.lower().endswith(".mp3") and not f.startswith("._")]
    out = []
    assigned = set()
    for label, name, grammar, prefixes in UNIT_META:
        unit_audios = []
        for f in audios:
            for p in prefixes:
                if f.startswith(p):
                    unit_audios.append(f)
                    assigned.add(f)
                    break
        unit_audios.sort(key=lambda x: (len(re.match(r"\d+", x).group()) if re.match(r"\d+", x) else 99, x))
        vdir = os.path.join(SRC_AUD, "七年级单词跟读")
        videos = []
        key = "Starter" if label == "Starter" else label.replace(" ", "")
        for f in sorted(os.listdir(vdir)):
            if f.lower().endswith(".mp4") and not f.startswith("._") and key in f:
                videos.append(f)
        out.append({
            "label": label, "name": name, "grammar": grammar,
            "audios": [{"file": a, "url": f"七上音频/{a}"} for a in unit_audios],
            "videos": videos
        })
    # 词汇表/附录
    leftover = sorted(a for a in audios if a not in assigned)
    vdir = os.path.join(SRC_AUD, "七年级单词跟读")
    out.append({
        "label": "附录", "name": "词汇表与音标", "grammar": "Names / Places / Others",
        "audios": [{"file": a, "url": f"七上音频/{a}"} for a in leftover],
        "videos": []
    })
    return out

def main():
    data = {"nce": build_nce(), "g7": build_g7()}
    base = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(base, "data.json"), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    # 注入模板
    tpl_path = os.path.join(base, "template.html")
    with open(tpl_path, encoding="utf-8") as f:
        tpl = f.read()
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    html = tpl.replace("/*__DATA__*/", payload)
    out_path = os.path.join(base, "index.html")
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(html)
    print(f"NCE lessons: {len(data['nce'])}, videos: {sum(len(l['videos']) for l in data['nce'])}")
    print(f"G7 units: {len(data['g7'])}, audios: {sum(len(u['audios']) for u in data['g7'])}, videos: {sum(len(u['videos']) for u in data['g7'])}")
    print(f"HTML bytes: {len(html)}")

if __name__ == "__main__":
    main()
