{% include disclaimer.md %}

本頁列出臺灣大腸癌診療核心測量指標實作指引的各個版本與異動說明。

## 目前版本

| 版本 | 日期 | 狀態 | FHIR 版本 | 說明 |
|------|------|------|-----------|------|
| [0.2.0-preview.3](index.html) | 2026-12-15 | draft | 4.0.1 | 文字與版面依系列規範全面改寫，指標的判定規則與計算結果不變。(1) 名稱改為臺灣大腸癌診療核心測量指標實作指引（TW Colorectal Cancer QI IG），套件代號與網址不變。(2) 首頁重新編排為專案介紹、專案背景、專案範圍、與其他實作指引的關係，循序圖改為白話步驟，並註明繼承的臺灣核心實作指引版本。(3) 各頁改以實作者與臨床人員的角度說明，上游一律稱為癌登長表 IG 與腫瘤基礎 IG。「已知歧義與待確認事項」改名為「待確認事項」，「生物標記判讀規則」改名為「生物標記判讀」，「多專科團隊會議」改名為「多專科團隊討論」，各頁網址不變。(4) 測試個案中第二家醫院的代碼統一為 `0601160016`。(5) 測試用的共用函式庫副本與範例更新到癌登長表 IG 的最新內容。(6) 待確認事項新增 A-27：癌登長表 IG 已可收三碼的原發部位手術方式代碼，指標條件仍是兩碼，以三碼登錄的個案目前不會進入指標 2 的分母，計算方式沒有更動。(7) 附帶腫瘤基礎 IG 的 ICD-O-3 代碼清單副本，三個部位值集的網頁可以完整列出代碼。 |
{: .grid .rwd-table}

0.2.0 版起與 0.1.0 版計算結果的比對見[臨床規則](cql.html#comparison)。

## 先前版本

| 版本 | 日期 | 狀態 | FHIR 版本 | 說明 |
|------|------|------|-----------|------|
| 0.2.0-preview.2 | 2026-12-15 | draft | 4.0.1 | 對齊上游改名與系列選單。(1) 上游「TW Oncology Core」改名為臺灣腫瘤基礎實作指引（TW Oncology Base IG），相依套件由 `tw.fhir.oncology.core` 改為 `tw.fhir.oncology.base`，CQL 的 include 改為 `tw.fhir.oncology.base.TWOncoCommon`，Profiles、Extensions、值集與四個代碼系統（`tumor-board-team`、`oncology-biomarker-code`、`ihc-score`、`genomic-variant-category`）的網址由 `https://ig.fhir.tw/oncology-core/` 改為 `https://ig.fhir.tw/oncology-base/`，範例與測試資料一併更新。(2) 選單與頁名依系列慣例調整：「指引」改為「規範說明」，「一般指引」改為「一般性說明」，「CQL」改為「臨床規則」並移到「規範文件」底下，各頁網址不變。(3) 指標的計算邏輯與結果沒有改變。 |
| 0.2.0-preview.1 | 2026-12-15 | draft | 4.0.1 | 系列格式對齊改版。(1) 改為繼承臺灣癌症登記長表實作指引（癌登長表 IG），癌症登記資料直接使用它的 Profiles，一個癌症登記個案是一份癌登長表 IG 的 Composition，Measure 的 population basis 由 Condition 改為 Composition。(2) 基礎由 TW Core IG 1.0.0 改為系列共用的 0.3.2，並相依 腫瘤基礎 IG 與癌登長表 IG。(3) CQL 改為引用癌登長表 IG 的兩個共用函式庫（`TWCRLFCommon`、`TWCancerQICommon`），共通收錄規則不再由本指引自行實作。新增函式庫 `ColorectalCancerSupplementaryRules`，引用 腫瘤基礎 IG 的 `TWOncoCommon`。(4) 移除自訂的病人、原發腫瘤、癌登欄位 Observation Profiles，癌登欄位代碼系統與值集，欄位對 LOINC 的代碼對應表，以及組織型態 Extension。(5) 指標 1 的臨床事實 Profiles 保留，惡性息肉改為繼承癌登長表 IG 的原發腫瘤 Profile，治癒性切除改為繼承 腫瘤基礎 IG 的癌症相關處置 Profile。(6) 新增指標 1 的補充操作型定義、癌症登記輔助函式、生物標記（MMR、RAS、BRAF、HER2、PD-L1）與多專科團隊討論的判讀規則及範例。(7) 網站章節依衛生福利部 FHIR IG 網站內容一致化規定重新編排，新增邏輯模型、能力聲明與 CQL 專章。(8) `experimental` 改為 false。 |
| 0.1.0-preview.2 | 2026-11-25 | draft | 4.0.1 | 以國民健康署「115 年癌症診療核心測量指標」大腸癌指標編號 1、2、3 為依據，定義 1 個 CQL 函式庫與 3 個 Measure。臨床資源 Profiles 繼承 TW Core IG 1.0.0，癌症登記欄位以自訂的欄位 Observation（一個欄位一筆，`valueString` 保存原始值）表示，不相依癌登長表 IG。共通收錄規則（院內重複個案、跨院治療、治療前已死亡）由本指引的 CQL 自行實作，第五點外院資料改為以資料宣告。 |
{: .grid .rwd-table}

## 已發布版本

尚無正式發布的版本。各版本都是草稿預覽，經由原始碼儲存庫的 GitHub Pages 發布。
