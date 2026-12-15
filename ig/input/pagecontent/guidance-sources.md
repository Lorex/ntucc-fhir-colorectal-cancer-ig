{% include disclaimer.md %}

本頁列出本指引依據的國民健康署文件與其他來源，以及每一條規則如何從原文追溯到指標定義。想確認本指引依據哪一版文件的讀者可以看這一頁。表中的 SHA-256 是檔案的數位指紋，用來確認手上的檔案與本指引依據的是同一份。

## 國民健康署公告的文件

| 文件 | 日期 | SHA-256 |
|------|------|---------|
| 115年癌症診療核心測量指標.pdf（59 頁） | 115/04/20 | `4fde49abed511811d98aa9a8db9023b408e0edebc227f24d3f79f1bbed48f7e3` |
| 115年癌症診療核心測量指標 修訂對照表.pdf（41 頁） | 115/04/20 | `7c42f4d4e24962ac6193dae30d8a434c856217275753b1d55fa817157a7bcc54` |
| 附件1_大腸癌公告指標修訂對照表.pdf（2 頁） | 115/06/25 | `d1198d56e3844d5dba19e1633ee214b9f6b0f70fb4c7a15818b6428b414a9d13` |
| 附件2_大腸癌診療公告指標.pdf（5 頁） | 115/06/25 | `efc42f79f1be75a5d8c6dcb8523dbe5b2e841657bb6d6b74e54dd70858e87763` |
{: .grid .rwd-table}

- 公告頁：衛生福利部國民健康署「公告修訂『115年癌症診療核心測量指標』」，<https://www.hpa.gov.tw/Pages/Detail.aspx?nodeid=129&pid=20013>，發布單位：癌症防治組。
- 原檔保存在原始碼儲存庫的 `sources/hpa-115/`，數位指紋清單 `SHA256SUMS` 由自動化測試檢查。
- 國民健康署更新附件時，本指引會同時更新原檔、數位指紋、規則表、臨床規則、參考實作與測試個案，並在[指標定義與原文對照](guidance-indicators.html#revision-115)記錄差異。

主文件與大腸癌附件 2 對指標 2 的分母條件寫法不同（附件 2 多了排除闌尾與適用範圍說明），本指引依附件 2，見[指標定義與原文對照](guidance-indicators.html#hpa-check)。

## 其他來源

| 來源 | 用途 |
|------|------|
| 癌症登記長表摘錄手冊（民國 114 年版） | 生存狀態的代碼（0 為死亡、1 為存活）、身分證統一編號的特殊值、治療狀態分類各代碼的意義 |
| [臺灣癌症登記長表實作指引（癌登長表 IG）](https://ig.fhir.tw/twcrlf/) | 癌症登記欄位的資料格式、共用的臨床規則函式庫 |
| [臺灣腫瘤基礎實作指引（TW Oncology Base IG）](https://ig.fhir.tw/oncology-base/) | 各癌別共用的資料格式與判讀規則 |
| [臺灣核心實作指引（TW Core IG）](https://twcore.mohw.gov.tw/ig/twcore/0.3.2/index.html) | 整個系列的基礎資料格式 |
| 臨床醫師提供的院內品質指標與判讀規則 | 指標 1 的補充操作型定義、生物標記與多專科團隊討論的判讀規則。這份來源是院內文件，原始檔不放進原始碼儲存庫，本指引只收錄整理後的規則 |
{: .grid .rwd-table}

## 追溯鏈

```text
PDF 原文（頁碼）
  → mappings/crc-core-indicator-criteria.csv（criterion_id、source_page）
    → ig/input/cql/ColorectalCancerCoreIndicators.cql（註解標 criterion_id）
    → reference/crc_indicators.py、reference/cohort.py（註解標 criterion_id）
      → tests/fixtures/synthetic-cases.json（手寫預期值）
        → Measure crc-qi-01、crc-qi-02、crc-qi-03（population.criteria.expression 為 CQL 定義名稱）
```

共通收錄規則（IP 開頭的 criterion_id）寫在癌登長表 IG 的共用函式庫 `TWCancerQICommon`，本指引的 CQL 以註解標示對應的 criterion_id。Python 參考實作 `reference/cohort.py` 用同一批合成個案計算，確認兩者一致。

每一條 criterion 與原文的對照見[指標定義與原文對照](guidance-indicators.html)，驗證方法見[臨床規則](cql.html#testing)。
