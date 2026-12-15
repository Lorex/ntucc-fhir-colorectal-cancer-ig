"""產生 ig/input/images/ 下的循序圖與網站架構圖。

用法：python3 ig/tools/diagrams/build-diagrams.py

圖的內容直接寫在本檔。步驟或選單有變動時，改這裡再重新產生，不要直接改 SVG。
只用標準函式庫。series-architecture.svg（系列繼承關係圖）是整個癌症系列共用的圖，
由系列統一產生後複製進來，不在這裡產生。
"""
import os
from xml.sax.saxutils import escape

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'input', 'images')
FONT = "Arial, Helvetica, 'Noto Sans TC', 'Microsoft JhengHei', sans-serif"
INK, LINE, TEAL, TEAL_DARK, PALE, GREY = '#1f2d3d', '#44566c', '#005a7a', '#003d54', '#eef4f8', '#7a8794'
IG_NAME = '臺灣大腸癌診療核心測量指標實作指引'


class Svg:
    def __init__(self, width, height, title):
        self.width, self.height, self.title, self.parts = width, height, title, []

    def rect(self, x, y, w, h, fill=PALE, stroke=TEAL, rx=6):
        self.parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}" stroke-width="1.2"/>')

    def text(self, x, y, s, size=12, anchor='middle', fill=INK, bold=False):
        w = 'bold' if bold else 'normal'
        self.parts.append(f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" fill="{fill}" font-weight="{w}">{escape(s)}</text>')

    def line(self, x1, y1, x2, y2, arrow=False, dash=None, stroke=LINE):
        a = ' marker-end="url(#arr)"' if arrow else ''
        d = f' stroke-dasharray="{dash}"' if dash else ''
        self.parts.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{stroke}" stroke-width="1.3"{d}{a}/>')

    def path(self, d, arrow=False):
        a = ' marker-end="url(#arr)"' if arrow else ''
        self.parts.append(f'<path d="{d}" fill="none" stroke="{LINE}" stroke-width="1.3"{a}/>')

    def save(self, name):
        head = (
            '<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {self.width} {self.height}" width="{self.width}" height="{self.height}" '
            f'role="img" aria-label="{escape(self.title)}" font-family="{FONT}">\n'
            f'  <title>{escape(self.title)}</title>\n'
            '  <defs>\n'
            f'    <marker id="arr" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="{LINE}"/></marker>\n'
            '  </defs>\n'
            f'  <rect x="0" y="0" width="{self.width}" height="{self.height}" fill="#ffffff"/>\n')
        with open(os.path.join(OUT, name), 'w', encoding='utf-8') as f:
            f.write(head + ''.join(f'  {p}\n' for p in self.parts) + '</svg>\n')
        print(name)


def sequence_diagram():
    # 只講步驟，不寫 API 細節。細節在能力聲明與查詢參數頁。步驟文字與首頁的編號條列一致。
    steps = [
        ('msg', 0, 1, '1. 送出癌症登記長表個案'),
        ('msg', 0, 1, '2. 送出指標 1 需要的大腸鏡與病理資料、外院資料排除宣告'),
        ('msg', 2, 1, '3. 指定量測期間，要求計算指標'),
        ('self', 1, 1, '4. 逐一個案套用臨床規則：收錄、分母、排除、分子'),
        ('reply', 1, 2, '5. 回覆指標報告：各群體個案數與比率'),
        ('msg', 2, 1, '6. 需要時，要求個案清單'),
        ('reply', 1, 2, '7. 回覆落在各群體的個案清單'),
        ('self', 2, 2, '8. 檢視未達分子的個案'),
    ]
    xs = [190, 640, 1090]
    actors = [('醫院資訊系統', '癌症登記與臨床資料的來源'), ('指標計算服務', '存放資料並執行臨床規則'), ('品質管理人員', '查看指標結果與個案清單')]
    height = 130 + 48 * len(steps)
    title = '大腸癌診療核心測量指標的資料交換步驟'
    s = Svg(1320, height, title)
    s.text(660, 30, title, 16, bold=True)
    for x, (name, sub) in zip(xs, actors):
        s.rect(x - 150, 50, 300, 50)
        s.text(x, 71, name, 14, bold=True)
        s.text(x, 90, sub, 12)
        s.line(x, 100, x, height - 20, dash='5 4', stroke=GREY)
    y = 118
    for kind, a, b, label in steps:
        if kind == 'self':
            x = xs[a]
            s.path(f'M{x + 6},{y + 14} h46 v18 h-40', arrow=True)
            s.text(x + 60, y + 27, label, 12, anchor='start')
        else:
            x1, x2 = xs[a], xs[b]
            pad = 6 if x2 > x1 else -6
            s.text((x1 + x2) / 2, y + 14, label, 12)
            s.line(x1 + pad, y + 22, x2 - pad, y + 22, arrow=True, dash='6 4' if kind == 'reply' else None)
        y += 48
    s.save('sequence-diagram.svg')


def index_structure():
    top = ['應用說明', '視覺化邏輯模型', '規範說明', '規範文件', '範例', '下載', '安全性', '版本歷程']
    children = {
        '規範說明': ['一般性說明', '架構與範圍', '指標定義與原文對照', '個案組成與收錄規則', '待確認事項', '術語對應與審核', '生物標記判讀', '多專科團隊討論', '規格來源與追溯'],
        '規範文件': ['能力聲明', '查詢參數與操作定義', '邏輯模型', 'Profiles 及 Extensions', 'Measure 與 Library', '臨床規則', '專門術語', '相依性與智慧財產權'],
    }
    width, box_w, gap = 1100, 110, 10
    left = (width - (box_w * len(top) + gap * (len(top) - 1))) / 2
    rows = max(len(v) for v in children.values())
    s = Svg(width, 200 + rows * 34, IG_NAME + '網站架構圖')
    s.text(width / 2, 30, IG_NAME + '網站架構', 16, bold=True)
    s.rect(width / 2 - 180, 46, 360, 36, TEAL, TEAL_DARK)
    s.text(width / 2, 69, IG_NAME, 14, fill='#ffffff', bold=True)
    s.line(width / 2, 82, width / 2, 100)
    centers = [left + box_w / 2 + i * (box_w + gap) for i in range(len(top))]
    s.line(centers[0], 100, centers[-1], 100)
    for cx, name in zip(centers, top):
        s.line(cx, 100, cx, 118, arrow=True)
        s.rect(cx - box_w / 2, 120, box_w, 36)
        s.text(cx, 143, name, 13, bold=True)
        subs = children.get(name)
        if subs:
            s.line(cx, 156, cx, 184, arrow=True)
            # 兩欄子項目相鄰，各往外偏一點才不會重疊
            w, sx = 170, cx + (-35 if name == '規範說明' else 35)
            for j, sub in enumerate(subs):
                s.rect(sx - w / 2, 186 + j * 34, w, 28, '#ffffff', GREY, rx=4)
                s.text(sx, 205 + j * 34, sub, 12)
    s.save('index-structure.svg')


if __name__ == '__main__':
    sequence_diagram()
    index_structure()
