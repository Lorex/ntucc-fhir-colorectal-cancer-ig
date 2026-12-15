{% include disclaimer.md %}

本頁以圖呈現[大腸癌指標計算資料項目邏輯模型](StructureDefinition-CRCIndicatorDataModel.html)的資料項目對照到哪個 Profile（資料格式）的哪個欄位，協助資訊人員盤點指標計算會讀取哪些資料。

癌症登記欄位的右側全部是臺灣癌症登記長表實作指引（癌登長表 IG）的 Profiles。指標 1 需要的資料與第五點外院資料宣告不在癌症登記長表內，右側是本指引的 Profiles。

## 邏輯模型與 Profiles 對照圖

<p><img src="visual-logical-model.svg" alt="大腸癌指標計算資料項目邏輯模型與 Profiles 對照圖" style="display: block; float: none; width: 100%; max-width: 1000px;"/></p>

## 對照總表

| 資料項目群組 | 內容 | 對應的 Profile | 用在哪裡 |
|--------------|------|----------------|----------|
| 癌症登記個案 | 個案文件狀態、申報醫院代碼 | 癌登長表 IG [Composition](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Composition-profile.html)、[Organization](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Organization-profile.html) | 有效個案的認定、院內重複個案 |
| 病人 | 生存狀態、最後聯絡或死亡日期 | 癌登長表 IG [Patient](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Patient-profile.html) | 治療前已死亡 |
| 個案分類 | 個案分類、診斷狀態分類、治療狀態分類 | 癌登長表 IG [Condition](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Condition-profile.html) | 個案分類、跨院治療、治療前已死亡、指標 3 僅納入 class 1 |
| 診斷 | 最初診斷日期、首次顯微鏡檢證實日期、原發部位、組織型態與性態 | 癌登長表 IG [Date Of Diagnosis Condition](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-DateOfDiaCondition-profile.html)、[Date Of First Microscopic Confirmation](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-DateOfFirMicroConfirm-profile.html)、[Primary Cancer](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PrimaryCancer-profile.html) | 收錄期間、大腸癌個案、指標 2 的部位與特殊組織型態、指標 3 的部位與分子 |
| 期別與病理 | 臨床期別組合、病理期別組合、區域淋巴結檢查數目 | 癌登長表 IG [Clinical Stage](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-CliStage-profile.html)、[Pathologic Stage](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PathStage-profile.html)、[Regional Lymph Nodes Examined](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-RegLymNodesExa-profile.html) | 指標 2 的分母與分子、指標 3 的分母、院內重複個案 |
| 首次療程 | 首次療程開始日期、申報醫院原發部位手術方式 | 癌登長表 IG [First Course of Treatment](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-FirCouOfTreatment-profile.html)、[Surgical Procedure of Primary Site](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-SurProcOfPriSite-profile.html) | 治療前已死亡、指標 2 的分母、指標 3 的分子 |
| 指標 1 需要的資料 | 惡性息肉、病理報告、條件 A 到 D、治癒性切除 | 本指引的 [惡性息肉](StructureDefinition-crc-malignant-polyp-condition.html)、[病理報告](StructureDefinition-crc-malignant-polyp-pathology-report.html)、[大腸鏡高風險特徵](StructureDefinition-crc-colonoscopy-high-risk-feature.html)、[病理高風險特徵](StructureDefinition-crc-pathology-high-risk-feature.html)、[治癒性切除](StructureDefinition-crc-curative-resection-procedure.html) | 指標 1 的分母與分子 |
| 第五點外院資料 | 排除的指標與理由 | 本指引的 [外院資料排除宣告](StructureDefinition-crc-outside-data-exclusion.html) | 三項指標的分母排除 |
{: .grid .rwd-table}

每個資料項目的逐項對應，請看邏輯模型頁面的「Mappings」頁籤。以癌症登記長表欄位序號查詢的對照表在[臨床規則](cql.html#fields)。

## 資料之間如何關聯

- 一個癌症登記個案是一份 Composition，以 `subject` 參照病人，以 `author` 參照申報醫院。
- 個案的各個欄位資源（Condition、Observation、Procedure）由 Composition 的 `section.entry` 參照。
- 指標計算只讀取被該個案的 Composition 參照、而且宣告了對應 Profile 的資源，見[個案組成與收錄規則](guidance-case-assembly.html#case-resources)。
- 指標 1 需要的資料與第五點宣告都必須連到同一個個案的原發腫瘤（符合癌登長表 IG 原發腫瘤 Profile 的 Condition）：高風險特徵與外院資料宣告以 `Observation.focus`，病理報告以原發腫瘤的 `Condition.evidence.detail`，治癒性切除以 `Procedure.reasonReference`。
