{% include disclaimer.md %}

本頁說明「個案是否經多專科團隊會議討論」的判定規則與 FHIR 表示方式。這條規則來自臨床醫師提供的院內品質指標與判讀規則，**不是**國民健康署「癌症診療核心測量指標」的內容，也不屬於本指引三個 Measure 的任何群體。

規則寫在 CQL 函式庫 [ColorectalCancerSupplementaryRules](Library-ColorectalCancerSupplementaryRules.html) 的 `Has MDT Discussion`，判讀邏輯由 TW Oncology Core 的共用函式庫 `TWOncoCommon` 提供。函式庫的說明與測試見 [CQL](cql.html#supplementary)。

## 判定規則

病人有一份已完成的多專科團隊討論紀錄，同時符合下列兩項，`Has MDT Discussion` 即為 true：

1. 紀錄的**團隊別**是大腸直腸癌團隊（代碼 `CRC`）。
2. **討論日期**的年度等於量測年度。量測年度（`Measurement Year`）取量測期間起始日所在的年度。

只計狀態為 `final` 或 `amended` 的紀錄。

## 表示方式

以 TW Oncology Core 的[多專科團隊討論紀錄](https://ig.fhir.tw/oncology-core/StructureDefinition-Composition-tumor-board-twonco.html)（`Composition-tumor-board-twonco`）表示：

| 項目 | FHIR 元素 | 內容 |
|------|-----------|------|
| 文件類型 | `Composition.type` | LOINC 85231-9 |
| 病人 | `Composition.subject` | 被討論的病人 |
| 團隊別 | `Composition.event.code` | TW Oncology Core 的代碼系統 `https://ig.fhir.tw/oncology-core/CodeSystem/tumor-board-team`，大腸直腸癌團隊的代碼是 `CRC` |
| 討論日期 | `Composition.event.period.start` | 會議討論這位病人的日期。沒有填寫時，以 `Composition.date` 作為討論日期 |
{: .grid .rwd-table}

這份 Composition 與癌症登記個案的 Composition（TWCR_LF）是不同的文件類型，兩者不會混淆。

## 範例

| 範例 | 說明 |
|------|------|
| [crc-mdt-note](Composition-crc-mdt-note.html) | 合成的大腸直腸癌團隊討論紀錄，病人是[範例](examples.html#cases)的個案 E |
{: .grid .rwd-table}

## 範圍的限制

判定以病人為單位，沒有限定到某一個原發腫瘤或癌症登記個案。同一位病人在同一年度有兩個大腸癌個案時，一份紀錄會讓兩個個案都視為經過討論，見[已知歧義與待確認事項](guidance-ambiguities.html#per-patient)。

## 待確認事項

| 編號 | 問題 | 預設做法 |
|------|------|----------|
| Q1 | 團隊別有哪些值。一場會議討論多個癌別、或一個團隊負責多個癌別時如何記錄 | 使用 TW Oncology Core 的團隊別代碼，大腸直腸癌團隊為 `CRC` |
| Q14 | 「該年度」指曆年等於量測年度，還是個案的診斷年度 | 以量測期間起始日的年度判定 |
{: .grid .rwd-table}

完整的待確認事項見[已知歧義與待確認事項](guidance-ambiguities.html#physician-questions)。

## 與核心指標的關係

這條規則不影響指標 1、2、3 的計算，沒有對應的 Measure，與國民健康署核心指標分開管理。
