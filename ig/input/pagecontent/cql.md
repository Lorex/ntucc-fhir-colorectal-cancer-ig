{% include disclaimer.md %}

本頁說明本指引的兩個 CQL 函式庫，以指標函式庫 `ColorectalCancerCoreIndicators` 為主：它的結構、引用了哪些上游函式庫、指標用到的癌症登記欄位存放在哪裡、如何在本機執行測試，以及改版前後的比對。

每一條條件對應指標原文的哪一句，見[指標定義與原文對照](guidance-indicators.html)。

## 函式庫

| 名稱 | Canonical URL | 版本 | 原始檔 | 說明 |
|------|---------------|------|--------|------|
| [ColorectalCancerCoreIndicators](Library-ColorectalCancerCoreIndicators.html) | `https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerCoreIndicators` | 0.2.0-preview.1 | `ig/input/cql/ColorectalCancerCoreIndicators.cql` | 大腸癌指標編號 1、2、3 的群體條件 |
| [ColorectalCancerSupplementaryRules](Library-ColorectalCancerSupplementaryRules.html) | `https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerSupplementaryRules` | 0.2.0-preview.1 | `ig/input/cql/ColorectalCancerSupplementaryRules.cql` | 生物標記與多專科團隊會議的補充判讀規則，沒有對應的 Measure |
{: .grid .rwd-table}

使用 FHIR 4.0.1 資料模型，執行的 context 是 `Patient`。IG Publisher 建置時會把 CQL 原始檔與編譯後的 ELM 放進 Library 資源的 `content`，可以從各 Library 的頁面取得。

本頁以下各節先說明 `ColorectalCancerCoreIndicators`，第二個函式庫的說明集中在[補充判讀規則函式庫](#supplementary)。

## 引用的函式庫

```
include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include fhir.twcrlf.TWCRLFCommon called LF
include fhir.twcrlf.TWCancerQICommon called QI
```

| 別名 | 函式庫 | 來源 | 本指引用到的部分 |
|------|--------|------|------------------|
| `LF` | `TWCRLFCommon` | TWCR_LF | `"Registry Cases"`：病人所有有效的長表個案。`"Field"(個案, 欄位序號)`：讀回欄位的原始申報值。`"Registry Integer"(原始值)`、`"Registry Date"(原始值)`：把原始值轉成整數或日期，格式不符回傳 null。`"Case Conditions"(個案, Profile)`：個案參照的 Condition。`"Reference Matches"`：比對參照 |
| `QI` | `TWCancerQICommon` | TWCR_LF | `"Eligible Cases"(候選個案)`：套用各癌共通的收錄規則 |
| `FHIRHelpers` | `FHIRHelpers` 4.0.1 | HL7 CQL IG | FHIR 型別與 CQL 型別的轉換 |
{: .grid .rwd-table}

`fhir.twcrlf` 是 TWCR_LF 的套件代號，在 CQL 的 include 中作為命名空間。兩個共用函式庫的 API、原始值的表示規則與完整的欄位對照表，見 [TWCR_LF 的 CQL 共用函式庫頁](https://ig.fhir.tw/twcrlf/cql.html)。共通收錄規則在大腸癌指標的用法見[個案組成與收錄規則](guidance-case-assembly.html)。

### 上游函式庫的版本 {#upstream-version}

TWCR_LF 兩個共用函式庫的 include **沒有寫版本**，實際使用的版本由本指引相依的 TWCR_LF Package 決定。本版測試時使用的是 TWCR_LF 0.5.0 的函式庫（函式庫本身的版本是 1.0.0）。`ColorectalCancerSupplementaryRules` 引用 TW Oncology Core 的 `TWOncoCommon` 也是同樣的寫法，版本由相依的 TW Oncology Core Package 決定，本版測試時使用的是 TW Oncology Core 0.2.0 的函式庫。

這樣寫的原因是上游函式庫的版號目前跟著 TWCR_LF 的版號一起變動。include 寫死版號的話，TWCR_LF 每次改版，本指引即使內容不變也會建置失敗。代價是本指引的結果取決於載入的 TWCR_LF 版本，所以：

- 執行環境請載入與本指引相依宣告一致的 TWCR_LF Package，相依的版本見[相依性](dependencies.html)。
- 同一個環境不要同時載入兩個版本的 `TWCRLFCommon` 或 `TWCancerQICommon`，否則引擎解析到哪一個版本沒有保證。
- TWCR_LF 改版後，本指引會重新執行全部測試，確認結果不變再發布。

## 結構

`ColorectalCancerCoreIndicators` 的內容由上到下分成六段：

| 段落 | 定義 | 說明 |
|------|------|------|
| 宣告 | 值集、LOINC 代碼、`parameter "Measurement Period"` | 指標 1 與第五點用到的值集，條件 B、C、D 的 LOINC 問題，量測期間 |
| 收錄 | `Primary Site`、`Is Colorectal Category`、`Colorectal Cases`、`Initial Population` | 挑出大腸癌候選個案，套用共通收錄規則 |
| 原發腫瘤與第五點 | `Primary Tumour`、`Points To Tumour`、`Outside Data Exclusions`、`Is Outside Excluded` | 找出個案的原發腫瘤，讀取醫院的外院資料排除宣告 |
| 指標 1 | `Is Malignant Polyp`、`Has High Risk Feature`、`Taiwan Date`、`Pathology Report Date`、`Resected Within 12 Weeks`、`Denominator 1`、`Numerator 1`、`Outside Data Excluded 1`、`Denominator 1 Exclusion` | 醫院自行申報的臨床事實 |
| 指標 1 輔助函式 | `Registry Suggests T1`、`Registry Suggests Criterion B`、`Registry Suggests Criterion C`、`Registry Suggests Criterion D`、`Registry Candidate Malignant Polyps` | 從癌登欄位找出可能符合分母的個案，不屬於任何 Measure 群體 |
| 指標 2、3 | `Is Colon Excluding Appendix`、`Has Resection Surgery 30 To 90`、`Is Pathological Stage I To III`、`Special Histology`、`Denominator 2`、`Denominator 2 Exclusion`、`Numerator 2`、`Outside Data Excluded 2`、`Is Rectosigmoid Or Rectum`、`Is Clinical Stage II To III`、`Days From Confirmation To First Course`、`Denominator 3`、`Numerator 3`、`Outside Data Excluded 3`、`Denominator 3 Exclusion` | 直接寫在原文指定的癌登欄位上 |
{: .grid .rwd-table}

Measure 引用的定義：

| 定義 | 回傳 | 被哪個 Measure 引用 |
|------|------|----------------------|
| `Initial Population` | 收錄的大腸癌個案（Composition 清單） | 三個 Measure |
| `Denominator 1`、`Denominator 1 Exclusion`、`Numerator 1`、`Outside Data Excluded 1` | 指標 1 的分母、分母排除、分子、第五點排除 | [crc-qi-01](Measure-crc-qi-01.html) |
| `Denominator 2`、`Denominator 2 Exclusion`、`Numerator 2`、`Outside Data Excluded 2` | 指標 2 的分母、分母排除、分子、第五點排除 | [crc-qi-02](Measure-crc-qi-02.html) |
| `Denominator 3`、`Denominator 3 Exclusion`、`Numerator 3`、`Outside Data Excluded 3` | 指標 3 的分母、分母排除、分子、第五點排除 | [crc-qi-03](Measure-crc-qi-03.html) |
{: .grid .rwd-table}

每個定義回傳的是 Composition 的清單，一個 Composition 代表一個癌症登記個案。Measure 的群體計數單位因此是個案（population basis 為 `Composition`）。

### 參數

| 參數 | 型別 | 說明 |
|------|------|------|
| `Measurement Period` | `Interval<DateTime>` | 量測期間。最初診斷日期落在這個期間內的個案才會收錄，意義見[一般指引](guidance-general.html#measurement-period) |
{: .grid .rwd-table}

第五點外院資料、收錄起始日與生存狀態的死亡代碼刻意不做成參數，理由見[查詢參數與操作定義](searchparameters-and-operations.html#not-parameters)。

### 值集與術語服務

指標 1 與第五點以值集比對代碼（惡性息肉、病理報告類型、條件 A 到 D、治癒性切除、外院資料排除理由），執行時要能取得本指引 Package 內的值集。這些值集的內容都是列舉的代碼，不需要外部術語伺服器。

原發部位與特殊組織型態**不經由值集比對**，直接以長表原始值的字串比對，因為公開術語伺服器的 ICD-O-3 不完整，見[專門術語](terminologies.html#icd-o-3)。

## 欄位對照表 {#fields}

下表是 `ColorectalCancerCoreIndicators` 與共通收錄規則讀取的欄位，以及每個欄位存放在 TWCR_LF 哪個 Profile 的哪個元素。欄位序號的寫法與指標原文相同。完整的對照表由 TWCR_LF 維護，下表只列大腸癌指標用到的部分。**本指引的欄位序號對照只列在這一處**，其他頁面以連結引用。

| 欄位序號 | 欄位名稱 | TWCR_LF Profile | 元素 | 原始值範例 | 用途 |
|----------|----------|-----------------|------|------------|------|
| 1.1 | 申報醫院代碼 | [lf-Organization-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Organization-profile.html) | `identifier.value`，由 `Composition.author` 參照 | 醫事機構代碼 | 院內重複個案 |
| 2.3 | 個案分類 | [lf-Condition-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Condition-profile.html) | `extension:ClassOfCase` | `1` | 收錄規則、指標 3 僅納入 class 1 |
| 2.3.1 | 診斷狀態分類 | lf-Condition-profile | `extension:ClassOfDiagnosisStatus` | `1` | 跨院治療 |
| 2.3.2 | 治療狀態分類 | lf-Condition-profile | `extension:ClassOfTreatmentStatus` | `1` | 跨院治療、治療前已死亡 |
| 2.5 | 最初診斷日期 | [lf-DateOfDiaCondition-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-DateOfDiaCondition-profile.html) | `onsetPeriod.start` | `20250305` | 收錄期間、院內重複個案 |
| 2.6 | 原發部位 | [lf-PrimaryCancer-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PrimaryCancer-profile.html) | `bodySite:primarySite` | `C187` | 大腸癌候選個案、指標 2 與指標 3 的部位 |
| 2.8 | 組織型態 | lf-PrimaryCancer-profile | `extension:histologyMorphologyBehavior`，形態碼斜線前的部分 | `8140` | 指標 2 的特殊組織型態 |
| 2.9 | 性態碼 | lf-PrimaryCancer-profile | `extension:histologyMorphologyBehavior`，形態碼斜線後的部分 | `3` | 指標 2 的特殊組織型態 |
| 2.10.2 | 病理分級分化 | [lf-GradePath-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-GradePath-profile.html) | `valueCodeableConcept` | `2` | 指標 1 輔助函式（條件 D） |
| 2.12 | 首次顯微鏡檢證實日期 | [lf-DateOfFirMicroConfirm-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-DateOfFirMicroConfirm-profile.html) | `onsetDateTime` | `20250110` | 指標 3 的分子 |
| 2.13.2 | 淋巴管或血管侵犯 | [lf-LymVasInv-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-LymVasInv-profile.html) | `valueCodeableConcept` | `0` | 指標 1 輔助函式（條件 C） |
| 2.14 | 區域淋巴結檢查數目 | [lf-RegLymNodesExa-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-RegLymNodesExa-profile.html) | `valueQuantity`，特殊值為 `valueCodeableConcept` | `15` | 指標 2 的分子 |
| 3.7 | 臨床期別組合 | [lf-CliStage-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-CliStage-profile.html) | `valueCodeableConcept` | `2A` | 指標 3 的分母、院內重複個案 |
| 3.10 | 病理 T | [lf-PathT-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PathT-profile.html) | `valueCodeableConcept` | `1` | 指標 1 輔助函式（T1） |
| 3.13 | 病理期別組合 | [lf-PathStage-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PathStage-profile.html) | `valueCodeableConcept` | `3B` | 指標 2 的分母、院內重複個案 |
| 4.1 | 首次療程開始日期 | [lf-FirCouOfTreatment-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-FirCouOfTreatment-profile.html) | `performedPeriod.start` | `20250207` | 指標 3 的分子、治療前已死亡 |
| 4.1.4 | 申報醫院原發部位手術方式 | [lf-SurProcOfPriSite-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-SurProcOfPriSite-profile.html) | `code` | `30` | 指標 2 的分母 |
| 4.1.5 | 原發部位手術邊緣 | [lf-SurMarOfPriSite-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-SurMarOfPriSite-profile.html) | `valueCodeableConcept` | `0` | 指標 1 輔助函式（條件 B） |
| 5.3 | 最後聯絡或死亡日期 | [lf-Patient-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Patient-profile.html) | `extension:LastContactOrDeath` | `20260630` | 治療前已死亡 |
| 5.4 | 生存狀態 | lf-Patient-profile | `deceasedBoolean` | `1` | 治療前已死亡 |
{: .grid .rwd-table}

幾個要注意的表示方式：

- 原發部位在資源中是 ICD-O-3 部位碼 `C18.7`，`"Field"` 回傳的原始值不含小數點（`C187`）。
- 組織型態與性態在資源中是一個 ICD-O-3 形態碼 `8140/3`，`"Field"` 分別回傳 `8140` 與 `3`。
- 生存狀態的原始值 `0` 是死亡、`1` 是存活，方向與 `deceasedBoolean` 相反。
- 區域淋巴結檢查數目必須保有實際顆數，指標才能判斷 12 顆的門檻。
- 日期的特殊值（`00000000`、`99999999`、月或日不詳）以 TWCR_LF 的原始值 Extension 保留，`"Field"` 讀回原始字串，`"Registry Date"` 對這些值回傳 null。

### 為什麼讀原始值 {#raw-values}

癌登欄位混有日期、代碼、數字與特殊值（`00000000` 無、`99999999` 不詳、`988` 不適用）。國民健康署的指標直接以長表原始值定義（例如「2.14 = 12~90」、「4.1.4 < 30」），CQL 需要讀到與申報檔相同的值。共用函式庫的 `"Field"` 負責把 FHIR 資源還原成原始值，`"Registry Date"`、`"Registry Integer"` 在計算時明確判讀，判讀規則可以測試，也可以還原。

前一版為了同一個目的，自訂了一個欄位 Observation，每個欄位一筆，以 `valueString` 保存原始字串，並以 `issued` 最晚者為現行值。本版改由 TWCR_LF 的 Profiles 與共用函式庫達成，欄位的現行值就是現行 Composition 參照的資源。

以易懂名稱呈現的同一份對照見[視覺化邏輯模型](models.html)。

## 在本機執行測試 {#testing}

本指引的原始碼附有測試工具 `ig/tools/cql-test`，以 [cql-execution](https://github.com/cqframework/cql-execution) 實際執行 CQL，逐一比對合成個案的預期結果。工具本身來自 TWCR_LF，本指引沿用。

需求：Java 17 以上、Node 20 以上、curl、Python 3。

```bash
git clone https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig.git
cd ntucc-fhir-colorectal-cancer-ig
python3 -m pytest -q
ig/tools/cql-test/run.sh
```

第一個指令執行 Python 參考實作與規格一致性的測試，第二個指令轉譯 CQL 並執行所有 CQL 測試。

第一次執行會安裝 Node 套件並下載 CQL 轉譯器（cql-to-elm）。`run.sh` 的步驟：

1. 把 `ig/input/cql/` 下的兩個函式庫，與 `ig/tools/cql-test/vendor/` 下的上游共用函式庫原始檔（`twcrlf/` 的兩個、`oncology-core/` 的 `TWOncoCommon`）集中到暫存目錄。
2. 轉譯成 ELM。轉譯時不載入 IG 的相依套件，不讀寫使用者的 FHIR 套件快取（`~/.fhir/packages`）。
3. 對 `ig/tools/cql-test/tests/` 下每個測試檔的每個個案執行測試檔指定的函式庫，比對各定義的回傳值。任何一項不符，結束代碼為 1。

`vendor/twcrlf/` 是 TWCR_LF 0.5.0 原始檔的副本，`vendor/oncology-core/` 是 TW Oncology Core 0.2.0 原始檔的副本，內容一字不改，只供測試時轉譯使用，不放進本指引的 Package。上游改版時要重新複製。

### 驗證的層次

| 層次 | 工具 | 檢查內容 |
|------|------|----------|
| FSH | SUSHI | 0 errors、0 warnings |
| CQL 轉譯 | cql-to-elm-cli 3.26.0 | 轉譯成功且無 error |
| CQL 執行 | cql-execution、cql-exec-fhir | 全部合成個案，每個個案的 13 個群體與補充資料定義都與 Python 參考實作的結果逐一比對。另外驗證 IG 的範例個案落在[範例](examples.html)頁所寫的群體，以及指標 1 輔助函式 |
| 參考實作 | pytest | Python 參考實作（`reference/crc_indicators.py`、`reference/cohort.py`）通過手寫預期值。產生 CQL 測試資料時，參考實作的結果若與手寫預期值不符，建置即失敗 |
| IG Publisher | HL7 IG Publisher 3.0.5（鎖定版本） | QA 0 errors、0 broken links。Publisher 即使有 QA 錯誤仍會回傳成功，因此 `scripts/check_qa.py` 讀取 `qa.json`，只要有任何 error、broken link，或報告格式缺少預期欄位，就讓建置失敗 |
| 術語候選 | pytest、`scripts/verify_terminology.py` | CSV 格式、ConceptMap 與審核表由 CSV 產生且一致。`verify_terminology.py` 連線公開術語伺服器確認每個候選代碼存在、為 active、名稱未變（需要網路，不在 CI 中執行） |
| OID | pytest、CI | OID 根節點由 canonical URL 推導，`ig/oids.ini` 涵蓋所有 canonical 資源、無重複、都在根節點之下。CI 建置若分配了未提交的 OID 即失敗 |
| 規格一致性 | pytest | criterion_id 唯一，CSV 指向的定義存在，已實作的 criterion 同時出現在 CQL 與 Python 中，Measure 的群體都對應到定義，來源 PDF 的 SHA-256 吻合 |
{: .grid .rwd-table}

### 測試涵蓋的範圍 {#test-coverage}

| 測試檔 | 內容 |
|--------|------|
| `ig/tools/cql-test/tests/crc-qi.test.js` | `tests/fixtures/synthetic-cases.json` 的全部合成個案，轉成本版的資料形狀（一個個案一份 TWCR_LF Composition 加上它的欄位資源，指標 1 的臨床事實與第五點宣告連到個案的原發腫瘤）。涵蓋每條規則的邊界值，例如淋巴結 11、12、90、95 顆，手術方式 27、30、90、99，第 42 天與第 43 天開始治療，病理報告後第 0、84、85 天切除與報告前一天切除，闌尾、特殊組織型態、跨院治療、各種個案分類、不存在的日期、院內重複個案與治療前已死亡 |
| `ig/tools/cql-test/tests/examples.test.js` | 本指引的[合成範例個案](examples.html#cases)，確認它們落在範例頁所寫的群體。另外測試指標 1 的輔助函式 `Registry Candidate Malignant Polyps` |
| `ig/tools/cql-test/tests/supplementary.test.js` | `ColorectalCancerSupplementaryRules` 的每個定義：MMR、RAS、BRAF、HER2、PD-L1 的各種結果組合與資料不足的情形，以及多專科團隊會議的團隊別與年度 |
{: .grid .rwd-table}

測試的原則：

- 個案以 TWCR_LF 提供的產生器建立，資源形狀與 TWCR_LF 的 Profiles 一致，不手寫資源。
- 每個個案的預期值都依原文手寫，不從任何一份實作的輸出複製。
- 屬於原文歧義的情形，預期結果依[已知歧義與待確認事項](guidance-ambiguities.html)記載的解讀手寫。

### 測試結果 {#test-results}

本版（0.2.0-preview.1）的結果，上游函式庫為 TWCR_LF 0.5.0 與 TW Oncology Core 0.2.0：

| 項目 | 結果 |
|------|------|
| pytest（參考實作與規格一致性） | 323 passed |
| `tests/crc-qi.test.js` | 119 個測試個案，1547 項比對，0 項失敗 |
| `tests/examples.test.js` | 20 個測試個案，220 項比對，0 項失敗 |
| `tests/supplementary.test.js` | 48 個測試個案，61 項比對，0 項失敗 |
| SUSHI 3.20.0 | 0 errors，0 warnings |
| IG Publisher 3.0.5 QA | 0 errors，0 broken links，47 warnings |
{: .grid .rwd-table}

## 改版前後比對 {#comparison}

本版把資料模型由「一個欄位一筆 Observation」改為「一個個案一份 TWCR_LF Composition」，CQL 的收錄規則改由上游共用函式庫計算。為了確認改版沒有改變指標的結果，以同一批合成個案在改版前後各執行一次，逐個案比對 13 個群體。

| 項目 | 前一版（0.1.0-preview.2） | 本版（0.2.0-preview.1） |
|------|---------------------------|-------------------------|
| 癌登欄位的表示 | 自訂的欄位 Observation，`valueString` 保存原始值 | TWCR_LF 各欄位的 Profile，`TWCRLFCommon."Field"` 讀回原始值 |
| 計數單位（population basis） | Condition（原發腫瘤） | Composition（癌症登記個案） |
| 共通收錄規則 | 本指引的 CQL 自行實作 | `TWCancerQICommon."Eligible Cases"` |
| 欄位歸屬 | `Observation.focus` 指向原發腫瘤 | Composition 的 `section.entry` |
| 欄位的現行值 | 同一欄位多筆時取 `issued` 最晚者 | 現行 Composition 參照的資源 |
| 指標 1 臨床事實的歸屬 | 連到自訂的原發腫瘤 Condition | 連到 TWCR_LF 的原發腫瘤 Condition |
| 同日同期別的重複個案 | 保留腫瘤 `id` 最小者 | 保留 Composition `id` 最小者 |
| 院內重複個案的比對範圍 | 量測期間內的個案 | 113 年 1 月 1 日以後的全部個案（共用函式庫的行為） |
| 不完整的最初診斷日期（日不詳、月日不詳） | 不收錄 | 整個月或整年落在量測期間內就收錄（共用函式庫的行為） |
| CQL 引擎 | JavaScript 與 Java 兩個引擎交叉驗證 | JavaScript 引擎。Java 引擎的交叉驗證這一版停用，列為後續項目 |
{: .grid .rwd-table}

比對結果：

| 項目 | 前一版（0.1.0-preview.2） | 本版（0.2.0-preview.1） |
|------|---------------------------|-------------------------|
| 執行的合成個案 | 120 個 | 119 個 |
| 比對項目（每個個案 13 個群體） | 1560 項，0 項失敗 | 1547 項，0 項失敗 |
| 預期值與前一版完全相同的個案 | | 118 個 |
| 其中轉換時改用新模型對等寫法的個案 | | 14 個，結果不變 |
| 新模型無法表示而不執行的個案 | | 1 個 |
| 結果與前一版不同的個案 | | 1 個 |
| 摘要 MeasureReport，指標 1（收錄、分母、分母排除、分子） | 97、15、1、9 | 97、15、1、9 |
| 摘要 MeasureReport，指標 2 | 97、53、4、44 | 97、53、4、44 |
| 摘要 MeasureReport，指標 3 | 97、12、1、5 | 97、12、1、5 |
{: .grid .rwd-table}

兩版的預期值是同一份（依指標原文手寫，參考實作 `reference/` 也以它驗證）。前一版的數字是改版前的 CQL 以舊資料形狀執行的結果，本版的數字是改寫後的 CQL 以 TWCR_LF 資料形狀執行的結果，兩者使用同一個轉譯器與執行引擎。摘要 MeasureReport 計入 116 個使用預設量測期間的個案，不計入的 4 個是 2 個自帶量測期間的個案與下表「不執行」「結果不同」的 2 個個案，這 4 個個案在前一版也都沒有落在任何群體，所以兩版的數字相同。

上表最後兩列（重複個案的比對範圍、不完整的最初診斷日期）是共用函式庫與前一版不同的地方。合成個案沒有這兩種情形，所以沒有反映在比對結果上，說明見[已知歧義與待確認事項](guidance-ambiguities.html#series-differences)。

少數合成個案測的是舊模型才有的資料形狀（例如同一欄位的多個版本），在新模型沒有對等的寫法。這些個案的轉換方式，以及結果與舊模型不同的個案：

| 個案 | 處理 | 說明 |
|------|------|------|
| `registry-item-two-focus` | 不執行 | 舊模型測一筆欄位 Observation 同時 focus 兩個 Condition。新模型的欄位資源由 Composition.section.entry 歸屬個案，沒有對等的資料形狀 |
| `ws-site-malformed` | 結果不同 | 2.6 原始值「C1.87」。舊模型保留原始字串並判為格式錯誤。新模型的原發部位是 ICD-O-3 代碼，TWCRLFCommon 取值時去掉小數點得到 C187，視為乙狀結腸。符合 profile 的資料不會出現這種代碼。新模型的預期：個案落在 Initial Population、Denominator 2、Numerator 2 |
| `issued-missing-only` | 轉換調整，結果不變 | 欄位版本（issued）。新模型一個個案只有一份現行 Composition，轉換時取舊規則選出的現行值 |
| `issued-missing-loses` | 轉換調整，結果不變 | 欄位版本（issued）。同上 |
| `amended-raises-nodes` | 轉換調整，結果不變 | 欄位版本（final 之後 amended）。同上，修正後的申報值是現行 Composition 的內容 |
| `amended-lowers-nodes` | 轉換調整，結果不變 | 欄位版本（final 之後 corrected）。同上 |
| `entered-in-error-ignored` | 轉換調整，結果不變 | 欄位版本（entered-in-error）。同上 |
| `same-issued-tie-break` | 轉換調整，結果不變 | 欄位版本（issued 相同）。同上 |
| `tumour-entered-in-error` | 轉換調整，結果不變 | 舊模型是 Condition.verificationStatus = entered-in-error，新模型改為 Composition.status = entered-in-error |
| `registry-items-other-subject` | 轉換調整，結果不變 | 舊模型是欄位 Observation 的 subject 為他人，新模型改為 Composition 與欄位資源的 subject 為他人 |
| `reference-versioned` | 轉換調整，結果不變 | 舊模型是欄位 Observation.focus 帶版本，新模型改為 Composition.section.entry 帶版本 |
| `reference-absolute` | 轉換調整，結果不變 | 舊模型是欄位 Observation.focus 為絕對網址，新模型改為 Composition.section.entry 為絕對網址 |
| `foreign-coding` | 轉換調整，結果不變 | 舊模型測欄位 Observation.code 另帶其他系統代碼。新模型的欄位身分由 profile 與 Composition.section 決定，沒有欄位代碼，照一般個案轉換 |
| `vital-trailing-blank` | 轉換調整，結果不變 | 5.4 改由 Patient.deceasedBoolean 承載，沒有前後空白可言，轉換為 true（死亡） |
| `ws-vital-internal` | 轉換調整，結果不變 | 5.4 改由 Patient.deceasedBoolean 承載，無法表示「0 0」，轉換為不填 |
| `vital-boolean-true` | 轉換調整，結果不變 | 5.4 改由 Patient.deceasedBoolean 承載，長表以外的字串「true」無法表示，轉換為不填 |
{: .grid .rwd-table}

這張表的來源是 `tests/fixtures/cql/model-notes.json`，手寫維護，測試與 MeasureReport 範例的產生腳本都讀它。

## 以其他引擎執行 {#other-engines}

任何支援 CQL 1.5 與 FHIR 4.0.1 資料模型的引擎都可以執行本指引的函式庫。執行 `ColorectalCancerCoreIndicators` 時，引擎需要：

- `ColorectalCancerCoreIndicators`、`TWCRLFCommon`、`TWCancerQICommon` 與 `FHIRHelpers` 的 ELM 或 CQL。前三者可以從本指引與 TWCR_LF 的 Package 取得。上游兩個函式庫的版本見[上游函式庫的版本](#upstream-version)。
- 本指引 Package 內的值集（指標 1 與第五點使用）。
- 一位病人的 Patient，以及這位病人所有的 Composition、Condition、Observation、Procedure、DiagnosticReport 與個案參照的 Organization。每次評估只能有一位病人。

執行 `ColorectalCancerSupplementaryRules` 的需求見[補充判讀規則函式庫](#supplementary)。以 FHIR 伺服器執行的方式見[查詢參數與操作定義](searchparameters-and-operations.html#operations)。

## 補充判讀規則函式庫 {#supplementary}

`ColorectalCancerSupplementaryRules` 收錄國民健康署核心指標以外的判讀規則，來源是臨床醫師提供的院內品質指標與判讀規則。它與 `ColorectalCancerCoreIndicators` 分開，**沒有對應的 Measure**，每個定義是病人層級的判讀結果，可供院內統計使用。

```
include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include tw.fhir.oncology.core.TWOncoCommon called Onco
```

判讀邏輯全部在 TW Oncology Core 的共用函式庫 `TWOncoCommon`，本函式庫只決定取用範圍（病人所有已完成的檢驗結果與多專科團隊討論紀錄）與大腸直腸癌的團隊別代碼。include 不寫版本，見[上游函式庫的版本](#upstream-version)。

| 定義 | 回傳 | 說明頁 |
|------|------|--------|
| `MMR Status` | `dMMR`、`pMMR` 或 null | [生物標記判讀規則](guidance-biomarkers.html#mmr) |
| `RAS Status` | `mutated`、`wild-type` 或 null | [生物標記判讀規則](guidance-biomarkers.html#ras) |
| `BRAF Status` | `mutated`、`wild-type` 或 null | [生物標記判讀規則](guidance-biomarkers.html#braf) |
| `HER2 Status` | `positive`、`negative`、`equivocal` 或 null | [生物標記判讀規則](guidance-biomarkers.html#her2) |
| `PD-L1 CPS` | Quantity（保留 comparator）或 null | [生物標記判讀規則](guidance-biomarkers.html#pd-l1) |
| `PD-L1 CPS Value` | `PD-L1 CPS` 的數值部分 | [生物標記判讀規則](guidance-biomarkers.html#pd-l1) |
| `Measurement Year` | 量測期間起始日所在的年度 | [多專科團隊會議](guidance-mdt.html) |
| `Has MDT Discussion` | 該年度是否有大腸直腸癌團隊（代碼 `CRC`）的討論紀錄 | [多專科團隊會議](guidance-mdt.html) |
{: .grid .rwd-table}

- 參數只有 `Measurement Period`，用於決定量測年度。生物標記的判讀不受量測期間限制。
- 回傳 null 表示資料不足以判讀，不代表陰性。
- 判讀以病人為單位，沒有限定到某一個原發腫瘤，見[已知歧義與待確認事項](guidance-ambiguities.html#per-patient)。
- 執行時需要病人的 Observation 與 Composition，不需要值集，也不需要外部術語伺服器。
- 測試見[測試涵蓋的範圍](#test-coverage)與[測試結果](#test-results)，範例見[範例](examples.html#biomarkers)。

## 驗證過程中找到的問題

以下問題都是由測試或獨立驗證找到，並已修正，記錄下來供移植計算邏輯的實作者參考：

- **計算單位與欄位歸屬**：早期的 CQL 以病人為單位，同一病人兩個原發腫瘤時結果不確定。現在以個案（Composition）為單位，欄位由 `section.entry` 歸屬。
- **原始值正規化不一致**：CQL 與 Python 對空白、全形數字的處理曾經不同，一輪獨立驗證以一批對抗性個案找出 17 個不一致。現已統一為只去除前後半形空白，只接受半形數字。
- **JavaScript 引擎的陷阱**：`Version`、`Code` 是 CQL 保留字。以 FHIR `id` 元素排序比的是物件而非字串。`Coalesce` 的參數若是 List 會被展開成元素。未提供、無預設值的參數不是 null。
- **不存在的日期**：JavaScript 引擎不會拒絕 `Date(2025, 2, 31)`，`20250231` 因此會被算成有效日期並計入指標 3 的分子。現在的 `"Registry Date"` 會先明確檢查該月的天數。
- **測試資料產生器的錯誤**：變數重複命名讓惡性息肉代碼寫到別的資源上。Python 參考實作讀的是抽象事實，所以只有讀 FHIR 資料的 CQL 抓得到。這正是讓 CQL 的結果直接對照參考實作的原因。
