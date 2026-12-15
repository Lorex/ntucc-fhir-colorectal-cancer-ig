{% include disclaimer.md %}

本頁列出本指引依據的規格來源、原檔的雜湊值，以及從原文到 Measure 的追溯鏈。

## 國民健康署公告的文件

| 文件 | 日期 | SHA-256 |
|------|------|---------|
| 115年癌症診療核心測量指標.pdf（59 頁） | 115/04/20 | `4fde49abed511811d98aa9a8db9023b408e0edebc227f24d3f79f1bbed48f7e3` |
| 115年癌症診療核心測量指標 修訂對照表.pdf（41 頁） | 115/04/20 | `7c42f4d4e24962ac6193dae30d8a434c856217275753b1d55fa817157a7bcc54` |
| 附件1_大腸癌公告指標修訂對照表.pdf（2 頁） | 115/06/25 | `d1198d56e3844d5dba19e1633ee214b9f6b0f70fb4c7a15818b6428b414a9d13` |
| 附件2_大腸癌診療公告指標.pdf（5 頁） | 115/06/25 | `efc42f79f1be75a5d8c6dcb8523dbe5b2e841657bb6d6b74e54dd70858e87763` |
{: .grid .rwd-table}

- 公告頁：衛生福利部國民健康署「公告修訂『115年癌症診療核心測量指標』」，<https://www.hpa.gov.tw/Pages/Detail.aspx?nodeid=129&pid=20013>，發布單位：癌症防治組。
- 原檔保存在原始碼儲存庫的 `sources/hpa-115/`，`SHA256SUMS` 由測試檢查。
- 若國民健康署更新附件，必須同時更新原檔、雜湊值、`mappings/crc-core-indicator-criteria.csv`、CQL、參考實作與測試個案，並在[指標定義與原文對照](guidance-indicators.html#revision-115)記錄差異。

主文件與大腸癌附件 2 對指標 2 的分母條件寫法不同（附件 2 多了排除闌尾與適用範圍說明），本指引依附件 2，見[指標定義與原文對照](guidance-indicators.html#hpa-check)。

## 其他來源

| 來源 | 用途 |
|------|------|
| 癌症登記長表摘錄手冊（民國 114 年版） | 生存狀態的代碼（0 為死亡、1 為存活）、身分證統一編號的特殊值、治療狀態分類各代碼的意義 |
| [臺灣癌症登記長表實作指引（TWCR_LF）](https://ig.fhir.tw/twcrlf/) | 癌症登記欄位的 FHIR 表示、共用 CQL 函式庫 |
| [臺灣腫瘤核心實作指引（TW Oncology Core IG）](https://ig.fhir.tw/oncology-core/) | 癌症共用的 Profiles |
| [臺灣核心實作指引（TW Core IG）0.3.2](https://twcore.mohw.gov.tw/ig/twcore/0.3.2/) | 基礎 Profiles |
| 臨床醫師提供的院內品質指標與判讀規則 | 指標 1 的補充操作型定義、生物標記與多專科團隊會議的判讀規則。這份來源是院內文件，原始檔不放進原始碼儲存庫，本指引只收錄整理後的規則 |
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

共通收錄規則（IP 開頭的 criterion_id）的 CQL 實作在上游 TWCR_LF 的 `TWCancerQICommon`，本指引的 CQL 以註解標示對應的 criterion_id，參考實作 `reference/cohort.py` 仍保留，用同一批合成個案驗證兩者一致。

每一條 criterion 與原文的對照見[指標定義與原文對照](guidance-indicators.html)，驗證方法見 [CQL](cql.html#testing)。
