{% include disclaimer.md %}

本頁說明「病人是否經多專科團隊討論」的判定規則與資料的表示方式。臨床醫師與品質管理人員可以用本頁核對判定規則，資訊人員可以用本頁了解討論紀錄要怎麼提供。這條規則來自臨床醫師提供的院內品質指標與判讀規則，**不是**國民健康署「癌症診療核心測量指標」的內容，也不屬於本指引三項指標的任何群體。

規則寫在臨床規則函式庫 [ColorectalCancerSupplementaryRules](Library-ColorectalCancerSupplementaryRules.html) 的 `Has MDT Discussion`，判讀規則由臺灣腫瘤基礎實作指引（腫瘤基礎 IG）的共用函式庫 `TWOncoCommon` 提供。函式庫的說明與測試見[臨床規則](cql.html#supplementary)。

## 判定規則

病人有一份已完成的多專科團隊討論紀錄，同時符合下列兩項，`Has MDT Discussion` 即為 true：

1. 紀錄的**團隊別**是大腸直腸癌團隊（代碼 `CRC`）。
2. **討論日期**的年度等於量測年度。量測年度（`Measurement Year`）取量測期間起始日所在的年度。

只計狀態為 `final` 或 `amended` 的紀錄。

## 表示方式

以腫瘤基礎 IG 的[多專科團隊討論紀錄](https://ig.fhir.tw/oncology-base/StructureDefinition-Composition-tumor-board-twonco.html)（`Composition-tumor-board-twonco`）表示：

| 項目 | 資料位置 | 內容 |
|------|-----------|------|
| 文件類型 | `Composition.type` | LOINC 85231-9 |
| 病人 | `Composition.subject` | 被討論的病人 |
| 團隊別 | `Composition.event.code` | 腫瘤基礎 IG 的代碼系統 `https://ig.fhir.tw/oncology-base/CodeSystem/tumor-board-team`，大腸直腸癌團隊的代碼是 `CRC` |
| 討論日期 | `Composition.event.period.start` | 會議討論這位病人的日期。沒有填寫時，以 `Composition.date` 作為討論日期 |
{: .grid .rwd-table}

多專科團隊討論紀錄與癌症登記個案都以 Composition 表示，但兩者的文件類型不同，不會混淆。

## 範例

| 範例 | 說明 |
|------|------|
| [crc-mdt-note](Composition-crc-mdt-note.html) | 合成的大腸直腸癌團隊討論紀錄，病人是[範例](examples.html#cases)的個案 E |
{: .grid .rwd-table}

## 範圍的限制

判定以病人為單位，沒有限定到某一個原發腫瘤或癌症登記個案。同一位病人在同一年度有兩個大腸癌個案時，一份紀錄會讓兩個個案都視為經過討論，見[待確認事項](guidance-ambiguities.html#per-patient)。

## 待確認事項

| 編號 | 問題 | 預設做法 |
|------|------|----------|
| Q1 | 團隊別有哪些值。一場會議討論多個癌別、或一個團隊負責多個癌別時如何記錄 | 使用腫瘤基礎 IG 的團隊別代碼，大腸直腸癌團隊為 `CRC` |
| Q14 | 「該年度」指曆年等於量測年度，還是個案的診斷年度 | 以量測期間起始日的年度判定 |
{: .grid .rwd-table}

完整的待確認事項見[待確認事項](guidance-ambiguities.html#physician-questions)。

## 與核心指標的關係

這條規則不影響指標 1、2、3 的計算，沒有對應的指標定義（Measure），與國民健康署核心指標分開管理。
