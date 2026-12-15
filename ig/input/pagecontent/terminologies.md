{% include disclaimer.md %}

本頁列出本指引使用的專門術語（Terminology），分為沿用外部與上游的術語，以及本指引新定義的術語。本地代碼與國際標準術語的候選對應與審核方式見[術語對應與審核](guidance-terminology.html)。

## 採用順序

本指引選用術語時依下列順序，前一順位有合適的內容就不往下找：

1. TW Oncology Core IG 與 TW Core IG 0.3.2 已定義的術語。
2. HL7 與國際標準的代碼系統（LOINC、SNOMED CT、ICD-O-3）。
3. 臺灣癌症登記長表實作指引（TWCR_LF）定義的癌症登記官方代碼表。
4. 以上都沒有合適內容時，才在本指引新定義。

指標 2、3 的條件直接比對癌症登記長表的官方代碼，這些代碼系統由 TWCR_LF 定義。本指引新定義的術語都用於指標 1 的臨床事實與第五點外院資料宣告。

## 沿用外部與上游的術語

| 術語 | 來源 | 在本指引的用途 |
|------|------|----------------|
| ICD-O-3（`http://terminology.hl7.org/CodeSystem/icd-o-3`） | 世界衛生組織 | 原發部位、組織型態與性態 |
| ICD-O-3 部位碼值集、ICD-O-3 形態碼值集 | [TW Oncology Core IG](https://ig.fhir.tw/oncology-core/) | 原發腫瘤的部位與組織型態 |
| 個案分類、診斷狀態分類、治療狀態分類的代碼系統與值集 | TWCR_LF | 共通收錄規則、指標 3 僅納入 class 1 |
| 臨床期別組合、病理期別組合的代碼系統與值集 | TWCR_LF | 指標 2、3 的分母，院內重複個案的期別比較 |
| 申報醫院原發部位手術方式的代碼系統與值集 | TWCR_LF | 指標 2 的分母 |
| LOINC 85290-5、59544-7、33732-9 與答案清單 LL4381-1、LL906-9 | LOINC | 指標 1 條件 B、C、D 的問題與答案 |
| LOINC 11529-5（Surgical pathology study） | LOINC | 指標 1 的病理報告類型 |
| SNOMED CT 分級代碼（G1 到 G4） | SNOMED International | 指標 1 條件 D 的答案 |
| SNOMED CT 73761001（Colonoscopy） | SNOMED International | 大腸鏡檢查 |
| Measure 的群體、計分方式、改善方向等代碼系統 | HL7 Terminology（THO） | Measure 與 MeasureReport |
{: .grid .rwd-table}

TWCR_LF 定義的完整術語清單見 [TWCR_LF 的專門術語頁](https://ig.fhir.tw/twcrlf/terminologies.html)。

指標 2、3 條件比對的值（例如手術方式 30 到 90、淋巴結 12 到 90、期別組合第一碼）是條件的一部分，直接寫在 CQL 裡，並逐條列在[指標定義與原文對照](guidance-indicators.html)，沒有另外做成值集。

## 本指引新定義的術語

### 代碼系統（CodeSystem）

| 代碼系統 | 內容 | 說明 |
|----------|------|------|
| [大腸癌核心指標臨床概念（crc-indicator-concept）](CodeSystem-crc-indicator-concept.html) | 惡性息肉（`malignant-polyp-t1`）、條件 A（`criterion-a-polyp-incompletely-excised`）、條件 B、C、D 的定義概念、治癒性切除（`curative-resection`） | 惡性息肉、條件 A 與治癒性切除尚無經審核的國際代碼，交換時使用本地代碼。條件 B、C、D 的本地代碼只是定義概念，交換時改用 LOINC 問題加答案 |
| [第五點外院資料（crc-outside-data）](CodeSystem-crc-outside-data.html) | 排除的指標（`excluded-qi01` 到 `excluded-qi03`）與理由（`both-outside`、`numerator-outside-not-obtained`） | 收錄資料說明第五點的宣告 |
{: .grid .rwd-table}

前一版的癌登欄位代碼系統（`crc-tcr-field`）已經移除，癌症登記欄位改由 TWCR_LF 的 Profiles 表示。

### 值集（ValueSet）

| 值集 | 代碼來源 | 使用位置 |
|------|----------|----------|
| [惡性息肉（crc-malignant-polyp）](ValueSet-crc-malignant-polyp.html) | 本地代碼 | 指標 1 分母：原發腫瘤的 `code` |
| [惡性息肉病理報告（crc-malignant-polyp-pathology-report）](ValueSet-crc-malignant-polyp-pathology-report.html) | LOINC | 指標 1 的病理報告類型 |
| [大腸鏡高風險特徵（crc-colonoscopy-high-risk-feature）](ValueSet-crc-colonoscopy-high-risk-feature.html) | 本地代碼 | 條件 A 的 `Observation.code` |
| [病理高風險特徵（crc-pathology-high-risk-feature）](ValueSet-crc-pathology-high-risk-feature.html) | LOINC | 條件 B、C、D 的 `Observation.code` |
| [惡性息肉高風險特徵（crc-malignant-polyp-high-risk-feature）](ValueSet-crc-malignant-polyp-high-risk-feature.html) | 本地代碼與 LOINC | 條件 A 到 D 的聯集 |
| [手術邊緣答案（crc-surgical-margin-answer）](ValueSet-crc-surgical-margin-answer.html) | LOINC 答案清單 LL4381-1 | 條件 B 的答案清單 |
| [淋巴血管侵犯答案（crc-lymphovascular-invasion-answer）](ValueSet-crc-lymphovascular-invasion-answer.html) | LOINC 答案清單 LL906-9 | 條件 C 的答案清單 |
| [組織分級答案（crc-histologic-grade-answer）](ValueSet-crc-histologic-grade-answer.html) | SNOMED CT | 條件 D 的答案清單 |
| [病理高風險特徵答案（crc-pathology-high-risk-answer）](ValueSet-crc-pathology-high-risk-answer.html) | LOINC、SNOMED CT | 上面三個答案清單的聯集 |
| [條件 B 成立（crc-criterion-b-met）](ValueSet-crc-criterion-b-met.html) | LOINC LA27251-0 | 條件 B 算成立的答案 |
| [條件 C 成立（crc-criterion-c-met）](ValueSet-crc-criterion-c-met.html) | LOINC LA13328-2 | 條件 C 算成立的答案 |
| [條件 D 成立（crc-criterion-d-met）](ValueSet-crc-criterion-d-met.html) | SNOMED CT 1155704001（G3） | 條件 D 算成立的答案 |
| [治癒性切除（crc-curative-resection）](ValueSet-crc-curative-resection.html) | 本地代碼 | 指標 1 分子：`Procedure.code` |
| [大腸鏡檢查（crc-colonoscopy）](ValueSet-crc-colonoscopy.html) | SNOMED CT 73761001 | 大腸鏡檢查的代碼（本版新增） |
| [結腸，排除闌尾（crc-colon-excluding-appendix）](ValueSet-crc-colon-excluding-appendix.html) | ICD-O-3 | 指標 2 的部位：C18，排除 C18.1 |
| [直腸乙狀結腸交界與直腸（crc-rectosigmoid-rectum）](ValueSet-crc-rectosigmoid-rectum.html) | ICD-O-3 | 指標 3 的部位：C19.9、C20.9 |
| [大腸癌癌別（crc-colorectal-category）](ValueSet-crc-colorectal-category.html) | ICD-O-3 | 收錄個案的癌別：上面兩者的聯集 |
| [外院資料宣告狀態（crc-outside-data-status）](ValueSet-crc-outside-data-status.html) | FHIR Observation status | 外院資料排除宣告允許的狀態 |
| [外院資料排除的指標（crc-outside-data-indicator）](ValueSet-crc-outside-data-indicator.html) | 本地代碼 | 外院資料排除宣告的 `code` |
| [外院資料排除的理由（crc-outside-data-reason）](ValueSet-crc-outside-data-reason.html) | 本地代碼 | 外院資料排除宣告的 `value` |
{: .grid .rwd-table}

前一版的值集 `crc-tcr-field-vs`、`crc-tcr-observation-status` 已隨癌登欄位 Observation 一併移除。

### 代碼對應表（ConceptMap）

| 代碼對應表 | 內容 |
|------------|------|
| [指標 1 本地概念對 SNOMED CT、LOINC（indicator-concept-to-standard）](ConceptMap-indicator-concept-to-standard.html) | 本地概念代碼與國際標準代碼的候選對應，全部待審核，指標計算不依賴它 |
{: .grid .rwd-table}

前一版的癌登欄位對 LOINC 代碼對應表（`tcr-field-to-loinc`）已經移除。本指引不再提供欄位層級的代碼對應，欄位與 Profile 的對照見 [CQL 的欄位對照表](cql.html#fields)。

## ICD-O-3 的表示與驗證限制 {#icd-o-3}

原發部位與組織型態本來就是世界衛生組織的 ICD-O-3 代碼，不需要對應。在 TWCR_LF 的原發腫瘤 Profile 上以 `http://terminology.hl7.org/CodeSystem/icd-o-3` 表達：

| 癌登欄位 | 原始值 | FHIR 位置 | ICD-O-3 代碼 |
|----------|--------|-----------|--------------|
| 原發部位 | `C187` | `Condition.bodySite` | `C18.7`（第 3 碼後補小數點） |
| 組織型態加性態碼 | `8140`、`3` | 組織型態與性態 Extension | `8140/3` |
{: .grid .rwd-table}

這個轉換是確定性的，不需要人工判斷，參考實作在 `reference/icdo3.py` 並有單元測試。欄位序號的完整對照只列在 [CQL 的欄位對照表](cql.html#fields)。

**驗證限制**：IG Publisher 會到公開術語伺服器（`tx.fhir.org`）驗證 ICD-O-3 代碼，但那裡的 ICD-O-3 只是片段（fragment），只收少數組織型態代碼，**沒有任何部位代碼**。因此：

- 範例中的 `C18.7`、`C20.9` 會出現「未知代碼」警告，已在 `ignoreWarnings.txt` 註明理由後抑制。實際資料中的其他代碼也會出現同樣的警告，這反映的是伺服器收錄範圍，不是資料錯誤。
- 三個部位值集在公開術語伺服器無法完整展開。本指引的 CQL **不經由術語服務比對部位**，直接以長表原始值的字串比對（`Is Colon Excluding Appendix`、`Is Rectosigmoid Or Rectum`），執行結果不受展開不完整的影響。值集仍然發布，作為部位清單的 FHIR 表示，測試會比對值集定義與 CQL 的判斷是否一致。
- 指標 2 特殊組織型態的清單是不含性態碼的四碼組織型態，不是完整的 ICD-O-3 代碼，所以留在 CQL 的 `Special Histology`，沒有做成值集。

## OID

本指引每個 canonical 資源（CodeSystem、ValueSet、ConceptMap、StructureDefinition、Library、Measure）都帶有 OID。OID 根節點由本指引的 canonical URL 推導（`2.25` 加上 UUID 第 5 版的十進位整數），各資源的 OID 在根節點之下由 IG Publisher 分配，記錄在各資源的 `identifier` 與原始碼的 `ig/oids.ini`，指定後不會重新分配。這些 OID 只是技術上的識別資料，不代表任何機關或組織的認可，推導方式記錄在原始碼的 `OID_ASSIGNMENT.md`。
