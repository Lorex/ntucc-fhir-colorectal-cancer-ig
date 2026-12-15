{% include disclaimer.md %}

本指引**繼承**[臺灣癌症登記長表實作指引（TWCR_LF）](https://ig.fhir.tw/twcrlf/)，癌症登記資料直接使用它的 Profiles，沒有另外定義癌症登記欄位的 Profile。資料只要符合 TWCR_LF，就能用來計算指標 2、3。

這樣做的理由：癌症登記欄位只在 TWCR_LF 定義一次，指標實作指引不另外複製一份再對照回去，欄位定義改版時也只需要改一個地方。

指標 1 是醫院自行申報的指標，需要的大腸鏡與病理事實不在癌症登記長表內，這一部分由本指引定義 Profiles。

## 使用的 TWCR_LF Profiles

下表是大腸癌指標計算實際讀取的 Profiles。各 Profile 一路繼承自 TW Oncology Core 與 TW Core IG，相依的套件與版本見[相依性與智慧財產權](dependencies.html)。

| Resource | TWCR_LF Profile | 指標讀取的內容 |
|----------|-----------------|----------------|
| `Composition` | [lf-Composition-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Composition-profile.html) | 一個癌症登記個案，以及它參照的各欄位資源 |
| `Patient` | [lf-Patient-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Patient-profile.html) | 生存狀態、最後聯絡或死亡日期 |
| `Organization` | [lf-Organization-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Organization-profile.html) | 申報醫院代碼 |
| `Condition` | [lf-Condition-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Condition-profile.html) | 個案分類、診斷狀態分類、治療狀態分類 |
| `Condition` | [lf-DateOfDiaCondition-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-DateOfDiaCondition-profile.html) | 最初診斷日期 |
| `Condition` | [lf-DateOfFirMicroConfirm-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-DateOfFirMicroConfirm-profile.html) | 首次顯微鏡檢證實日期 |
| `Condition` | [lf-PrimaryCancer-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PrimaryCancer-profile.html) | 原發部位、組織型態與性態。指標 1 的臨床事實也以這筆 Condition 作為歸屬的對象 |
| `Observation` | [lf-CliStage-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-CliStage-profile.html) | 臨床期別組合 |
| `Observation` | [lf-PathStage-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PathStage-profile.html) | 病理期別組合 |
| `Observation` | [lf-RegLymNodesExa-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-RegLymNodesExa-profile.html) | 區域淋巴結檢查數目 |
| `Procedure` | [lf-FirCouOfTreatment-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-FirCouOfTreatment-profile.html) | 首次療程開始日期 |
| `Procedure` | [lf-SurProcOfPriSite-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-SurProcOfPriSite-profile.html) | 申報醫院原發部位手術方式 |
{: .grid .rwd-table}

指標 1 的輔助函式另外讀取病理 T（[lf-PathT-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PathT-profile.html)）、病理分級分化（[lf-GradePath-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-GradePath-profile.html)）、淋巴管或血管侵犯（[lf-LymVasInv-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-LymVasInv-profile.html)）與原發部位手術邊緣（[lf-SurMarOfPriSite-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-SurMarOfPriSite-profile.html)）。這些函式只協助醫院對帳，不屬於任何 Measure 群體，見[指標定義與原文對照](guidance-indicators.html#qi-01-operational)。

一個完整的癌症登記個案還包含 TWCR_LF 的其他 Profiles（其他期別、治療與癌症部位特定因子欄位）。它們不影響大腸癌指標的計算，但符合 TWCR_LF 的 Composition 仍然要求這些資源存在。本指引的[範例個案](examples.html#cases)是完整的 TWCR_LF 文件 Bundle。

每個欄位在 Profile 中的元素路徑見 [CQL 的欄位對照表](cql.html#fields)。

## 本指引定義的 Profiles {#local-profiles}

| Profile | 父 Profile | 說明 |
|---------|------------|------|
| [惡性息肉（crc-malignant-polyp-condition）](StructureDefinition-crc-malignant-polyp-condition.html) | TWCR_LF [lf-PrimaryCancer-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PrimaryCancer-profile.html) | 個案的原發腫瘤被標示為惡性息肉（T1）。實例的 `meta.profile` 同時列出 lf-PrimaryCancer-profile 與本 Profile，才會同時被 TWCR_LF 的共用函式庫與指標 1 讀到 |
| [惡性息肉病理報告（crc-malignant-polyp-pathology-report）](StructureDefinition-crc-malignant-polyp-pathology-report.html) | TW Core DiagnosticReport | 指標 1 的 12 週起算日來源。category 另要求 `v2-0074#SP`，報告類型為 LOINC 11529-5 |
| [病理高風險特徵（crc-pathology-high-risk-feature）](StructureDefinition-crc-pathology-high-risk-feature.html) | TW Core 檢驗結果 Observation | 條件 B、C、D。以 LOINC 問題加答案表達。TW Core DiagnosticReport 的 `result` 只能指向檢驗結果 Observation，所以繼承這個 Profile |
| [大腸鏡高風險特徵（crc-colonoscopy-high-risk-feature）](StructureDefinition-crc-colonoscopy-high-risk-feature.html) | TW Core Observation Clinical Result | 條件 A，來自大腸鏡檢報告，category 為 procedure |
| [治癒性切除（crc-curative-resection-procedure）](StructureDefinition-crc-curative-resection-procedure.html) | TW Oncology Core 癌症相關處置（`Procedure-cancer-related-twonco`） | 惡性息肉後續的治癒性切除。哪些術式屬於治癒性切除由醫院判定，本指引不列舉 |
| [外院資料排除宣告（crc-outside-data-exclusion）](StructureDefinition-crc-outside-data-exclusion.html) | FHIR R4 Observation | 收錄資料說明第五點。醫院的管理性宣告，不是臨床結果，所以不繼承 TW Core 的臨床 Observation Profiles |
{: .grid .rwd-table}

符合本指引 Profile 的實例，同時也符合它的父 Profile。反方向不成立，本指引另外要求指標 1 的本地概念代碼與病理報告 category，一般的 TW Core 資料必須補上這些內容才符合本指引。

**為什麼條件 A 與 B、C、D 分成兩個 Profile？** 條件 A 來自大腸鏡檢報告，屬於處置結果。B、C、D 來自病理報告，屬於檢驗結果，而且 TW Core 規定病理報告的 `result` 只能指向檢驗結果 Observation。CQL 分別讀取兩種 Observation，計算邏輯不受影響。

### 後續移到上游的項目 {#upstream-candidates}

上表的 Profiles，以及代碼系統 `crc-indicator-concept`、`crc-outside-data`，並不是大腸癌獨有的需求（例如外院資料宣告適用於各癌的指標）。這一版先留在本指引，後續會提案移到 TW Oncology Core 或 TWCR_LF，移轉後本指引改為直接使用上游的定義。

### 前一版移除的 Profiles

| 前一版的項目 | 現況 |
|--------------|------|
| `ColorectalCancerPatient` | 移除，改用 TWCR_LF 的 lf-Patient-profile |
| `ColorectalCancerPrimaryCondition` | 移除，改用 TWCR_LF 的 lf-PrimaryCancer-profile |
| `CRCTCRDataItemObservation`（一個欄位一筆 Observation，以 `valueString` 保存原始值） | 移除，改用 TWCR_LF 各欄位的 Profile，原始值由 `TWCRLFCommon."Field"` 讀回 |
| Extension `crc-histology-morphology-behavior` | 移除，改用 TW Oncology Core 的組織型態與性態 Extension（由 lf-PrimaryCancer-profile 帶入） |
{: .grid .rwd-table}

## 指標本身的資源

Measure 與 Library 遵循 HL7 國際實作指引的 Profiles，本指引沒有再加限制：

| Resource | 遵循的 Profile | 來源 |
|----------|----------------|------|
| `Measure` | CQM Proportion Measure、CQM CQL Measure | [Quality Measure IG](http://hl7.org/fhir/uv/cqm/2.0.0/) 2.0.0 |
| `Library` | CRMI Shareable、Computable、Publishable、Executable Library | [Canonical Resource Management Infrastructure IG](http://hl7.org/fhir/uv/crmi/STU2/) 2.0.0 |
| `Library` | CQL Library | [Using CQL with FHIR IG](http://hl7.org/fhir/uv/cql/STU2/) 2.0.0 |
{: .grid .rwd-table}

Measure 沒有宣告 CQM Publishable Measure：它要求版本無關、版本專屬與簡稱三種正式識別碼與背書資料，草稿不具備。清單見 [Measure 與 Library](measures-and-libraries.html)。

## Extensions

本指引沒有定義 Extension。Measure 使用 Quality Measure IG 的 population basis Extension 宣告群體的計數單位是 Composition。
