{% include disclaimer.md %}

本頁說明本指引的臨床規則，也就是判定每個個案是否計入各項指標的規則。要執行指標計算的資訊人員與廠商，可以在這一頁找到規則的取得方式、執行需要的條件、規則的結構與它讀取的癌症登記欄位。想知道這些規則是否可靠的臨床醫師與品質管理人員，可以直接看[規則如何被驗證](#testing)。

每一條條件對應指標原文的哪一句，見[指標定義與原文對照](guidance-indicators.html)。

## 臨床規則是什麼

本指引的臨床規則以 CQL（Clinical Quality Language，臨床品質語言）寫成。CQL 是一種專門用來描述臨床判定條件的語言，寫好的規則可以直接交給支援 CQL 的引擎執行，醫院不需要依照文字敘述自行重寫一次程式，各院因此能以同一套規則計算指標。

規則分成兩個函式庫，各以一個 Library（存放規則的 FHIR 資源）發布：

| 名稱 | 網址 | 版本 | 說明 |
|------|------|------|------|
| [ColorectalCancerCoreIndicators](Library-ColorectalCancerCoreIndicators.html) | `https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerCoreIndicators` | 與本指引的版本相同 | 大腸癌指標編號 1、2、3 的群體條件 |
| [ColorectalCancerSupplementaryRules](Library-ColorectalCancerSupplementaryRules.html) | `https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerSupplementaryRules` | 與本指引的版本相同 | 生物標記與多專科團隊討論的補充判讀規則，沒有對應的指標定義 |
{: .grid .rwd-table}

本頁以下各節先說明 `ColorectalCancerCoreIndicators`，第二個函式庫的說明集中在[補充判讀規則函式庫](#supplementary)。

## 取得與執行 {#other-engines}

兩個函式庫都使用 FHIR 4.0.1 資料模型，以病人為單位執行，也就是 CQL 的 context 為 `Patient`。規則的 CQL 原始檔與編譯後供引擎執行的 ELM 格式，都放在 Library 資源的 `content` 裡，可以從各 Library 的頁面取得。

任何支援 CQL 1.5 與 FHIR 4.0.1 資料模型的引擎都可以執行本指引的函式庫。執行 `ColorectalCancerCoreIndicators` 時，引擎需要：

- `ColorectalCancerCoreIndicators`、`TWCRLFCommon`、`TWCancerQICommon` 與 `FHIRHelpers` 的 ELM 或 CQL。`ColorectalCancerCoreIndicators` 在本指引的套件內，`TWCRLFCommon` 與 `TWCancerQICommon` 在臺灣癌症登記長表實作指引（癌登長表 IG）的套件內。兩個共用函式庫的版本見[共用函式庫的版本](#upstream-version)。
- 本指引套件內的值集，指標 1 與第五點使用，見[值集與術語服務](#value-sets)。
- 一位病人的 Patient，以及這位病人所有的 Composition、Condition、Observation、Procedure、DiagnosticReport 與個案參照的 Organization。每次計算只能有一位病人。

執行 `ColorectalCancerSupplementaryRules` 的需求見[補充判讀規則函式庫](#supplementary)。以 FHIR 伺服器執行的方式見[查詢參數與操作定義](searchparameters-and-operations.html#operations)。本指引另外提供可以在本機執行的工具與測試個案，見[規則如何被驗證](#testing)。

## 引用的共用函式庫 {#includes}

`ColorectalCancerCoreIndicators` 不重寫各癌別都用得到的規則，而是引用癌登長表 IG 提供的兩個共用函式庫。自行撰寫或移植規則時，在 CQL 加上同樣的 include 即可引用：

```
include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include fhir.twcrlf.TWCRLFCommon called LF
include fhir.twcrlf.TWCancerQICommon called QI
```

| 別名 | 函式庫 | 來源 | 本指引用到的部分 |
|------|--------|------|------------------|
| `LF` | `TWCRLFCommon` | 癌登長表 IG | `"Registry Cases"`：病人所有有效的長表個案。`"Field"(個案, 欄位序號)`：讀回欄位的原始申報值。`"Registry Integer"(原始值)`、`"Registry Date"(原始值)`：把原始值轉成整數或日期，格式不符回傳 null。`"Case Conditions"(個案, Profile)`：個案參照的 Condition。`"Reference Matches"`：比對參照 |
| `QI` | `TWCancerQICommon` | 癌登長表 IG | `"Eligible Cases"(候選個案)`：套用各癌共通的收錄規則 |
| `FHIRHelpers` | `FHIRHelpers` 4.0.1 | HL7 CQL IG | FHIR 型別與 CQL 型別的轉換 |
{: .grid .rwd-table}

include 裡的 `fhir.twcrlf` 是癌登長表 IG 的套件代號，在 CQL 中作為函式庫的命名空間。兩個共用函式庫提供的函式、原始值的表示規則與完整的欄位對照表，見[癌登長表 IG 的臨床規則頁](https://ig.fhir.tw/twcrlf/cql.html)。共通收錄規則在大腸癌指標的用法見[個案組成與收錄規則](guidance-case-assembly.html)。

### 共用函式庫的版本 {#upstream-version}

癌登長表 IG 兩個共用函式庫的 include **沒有寫版本**，實際使用的版本由本指引相依的癌登長表 IG 套件決定。`ColorectalCancerSupplementaryRules` 引用臺灣腫瘤基礎實作指引（腫瘤基礎 IG）的 `TWOncoCommon` 也是同樣的寫法，版本由相依的腫瘤基礎 IG 套件決定。本指引的計算結果因此取決於執行環境載入了哪一版的套件，執行時請注意：

- 執行環境請載入與本指引相依宣告一致的癌登長表 IG 與腫瘤基礎 IG 套件，相依的版本見[相依性與智慧財產權](dependencies.html)。
- 同一個環境不要同時載入兩個版本的 `TWCRLFCommon`、`TWCancerQICommon` 或 `TWOncoCommon`，否則引擎解析到哪一個版本沒有保證。
- 共用函式庫改版後，本指引會重新執行全部測試，確認結果再發布。

## 規則的結構

`ColorectalCancerCoreIndicators` 的內容由上到下分成六段：

| 段落 | 定義 | 說明 |
|------|------|------|
| 宣告 | 值集、LOINC 代碼、`parameter "Measurement Period"` | 指標 1 與第五點用到的值集，條件 B、C、D 的 LOINC 問題，量測期間 |
| 收錄 | `Primary Site`、`Is Colorectal Category`、`Colorectal Cases`、`Initial Population` | 挑出大腸癌候選個案，套用共通收錄規則 |
| 原發腫瘤與第五點 | `Primary Tumour`、`Points To Tumour`、`Outside Data Exclusions`、`Is Outside Excluded` | 找出個案的原發腫瘤，讀取醫院的外院資料排除宣告 |
| 指標 1 | `Is Malignant Polyp`、`Has High Risk Feature`、`Taiwan Date`、`Pathology Report Date`、`Resected Within 12 Weeks`、`Denominator 1`、`Numerator 1`、`Outside Data Excluded 1`、`Denominator 1 Exclusion` | 醫院自行申報的臨床資料 |
| 指標 1 輔助函式 | `Registry Suggests T1`、`Registry Suggests Criterion B`、`Registry Suggests Criterion C`、`Registry Suggests Criterion D`、`Registry Candidate Malignant Polyps` | 從癌登欄位找出可能符合分母的個案，不屬於任何 Measure 群體 |
| 指標 2、3 | `Is Colon Excluding Appendix`、`Has Resection Surgery 30 To 90`、`Is Pathological Stage I To III`、`Special Histology`、`Denominator 2`、`Denominator 2 Exclusion`、`Numerator 2`、`Outside Data Excluded 2`、`Is Rectosigmoid Or Rectum`、`Is Clinical Stage II To III`、`Days From Confirmation To First Course`、`Denominator 3`、`Numerator 3`、`Outside Data Excluded 3`、`Denominator 3 Exclusion` | 直接寫在原文指定的癌登欄位上 |
{: .grid .rwd-table}

指標定義（Measure）引用的定義：

| 定義 | 回傳 | 被哪個 Measure 引用 |
|------|------|----------------------|
| `Initial Population` | 收錄的大腸癌個案（Composition 清單） | 三個 Measure |
| `Denominator 1`、`Denominator 1 Exclusion`、`Numerator 1`、`Outside Data Excluded 1` | 指標 1 的分母、分母排除、分子、第五點排除 | [crc-qi-01](Measure-crc-qi-01.html) |
| `Denominator 2`、`Denominator 2 Exclusion`、`Numerator 2`、`Outside Data Excluded 2` | 指標 2 的分母、分母排除、分子、第五點排除 | [crc-qi-02](Measure-crc-qi-02.html) |
| `Denominator 3`、`Denominator 3 Exclusion`、`Numerator 3`、`Outside Data Excluded 3` | 指標 3 的分母、分母排除、分子、第五點排除 | [crc-qi-03](Measure-crc-qi-03.html) |
{: .grid .rwd-table}

每個定義回傳的是 Composition 的清單，一個 Composition 代表一個癌症登記個案，所以各群體的計數單位是個案，不是病人。

### 參數

| 參數 | 型別 | 說明 |
|------|------|------|
| `Measurement Period` | `Interval<DateTime>` | 量測期間。最初診斷日期落在這個期間內的個案才會收錄，意義見[一般性說明](guidance-general.html#measurement-period) |
{: .grid .rwd-table}

第五點外院資料、收錄起始日與生存狀態的死亡代碼刻意不做成參數，理由見[查詢參數與操作定義](searchparameters-and-operations.html#not-parameters)。

### 值集與術語服務 {#value-sets}

指標 1 與第五點以值集比對代碼（惡性息肉、病理報告類型、條件 A 到 D、治癒性切除、外院資料排除理由），執行時要能取得本指引套件內的值集。這些值集的內容都是列舉的代碼，不需要外部術語伺服器。

原發部位與特殊組織型態**不經由值集比對**，直接以長表原始值的字串比對，因為公開術語伺服器的 ICD-O-3 不完整，見[專門術語](terminologies.html#icd-o-3)。

## 欄位對照表 {#fields}

下表是 `ColorectalCancerCoreIndicators` 與共通收錄規則讀取的欄位，以及每個欄位存放在癌登長表 IG 哪個 Profile（資料格式）的哪個元素。欄位序號的寫法與指標原文相同。完整的對照表由癌登長表 IG 維護，下表只列大腸癌指標用到的部分。**本指引的欄位序號對照只列在這一處**，其他頁面以連結引用。

| 欄位序號 | 欄位名稱 | 癌登長表 IG 的 Profile | 元素 | 原始值範例 | 用途 |
|----------|----------|-----------------|------|------------|------|
| 1.1 | 申報醫院代碼 | [lf-Organization-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Organization-profile.html) | `identifier.value`，由 `Composition.author` 參照 | `0401020013` | 院內重複個案 |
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
- 日期的特殊值（`00000000`、`99999999`、月或日不詳）以癌登長表 IG 的原始值 Extension 保留，`"Field"` 讀回原始字串，`"Registry Date"` 對這些值回傳 null。

### 為什麼讀原始值 {#raw-values}

癌登欄位混有日期、代碼、數字與特殊值（`00000000` 無、`99999999` 不詳、`988` 不適用）。國民健康署的指標直接以長表原始值定義（例如「2.14 = 12~90」、「4.1.4 < 30」），CQL 需要讀到與申報檔相同的值。共用函式庫的 `"Field"` 負責把 FHIR 資源還原成原始值，`"Registry Date"`、`"Registry Integer"` 在計算時明確判讀，判讀規則可以測試，也可以還原。

以易懂名稱呈現的同一份對照見[視覺化邏輯模型](models.html)。

## 補充判讀規則函式庫 {#supplementary}

`ColorectalCancerSupplementaryRules` 收錄國民健康署核心指標以外的判讀規則，來源是臨床醫師提供的院內品質指標與判讀規則。它與 `ColorectalCancerCoreIndicators` 分開，**沒有對應的指標定義（Measure）**，每個定義是針對單一病人的判讀結果，可供院內統計使用。

```
include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include tw.fhir.oncology.base.TWOncoCommon called Onco
```

判讀規則全部在腫瘤基礎 IG 的共用函式庫 `TWOncoCommon`，本函式庫只決定取用範圍（病人所有已完成的檢驗結果與多專科團隊討論紀錄）與大腸直腸癌的團隊別代碼。include 不寫版本，見[共用函式庫的版本](#upstream-version)。

| 定義 | 回傳 | 說明頁 |
|------|------|--------|
| `MMR Status` | `dMMR`、`pMMR` 或 null | [生物標記判讀](guidance-biomarkers.html#mmr) |
| `RAS Status` | `mutated`、`wild-type` 或 null | [生物標記判讀](guidance-biomarkers.html#ras) |
| `BRAF Status` | `mutated`、`wild-type` 或 null | [生物標記判讀](guidance-biomarkers.html#braf) |
| `HER2 Status` | `positive`、`negative`、`equivocal` 或 null | [生物標記判讀](guidance-biomarkers.html#her2) |
| `PD-L1 CPS` | Quantity（保留 comparator）或 null | [生物標記判讀](guidance-biomarkers.html#pd-l1) |
| `PD-L1 CPS Value` | `PD-L1 CPS` 的數值部分 | [生物標記判讀](guidance-biomarkers.html#pd-l1) |
| `Measurement Year` | 量測期間起始日所在的年度 | [多專科團隊討論](guidance-mdt.html) |
| `Has MDT Discussion` | 該年度是否有大腸直腸癌團隊（代碼 `CRC`）的討論紀錄 | [多專科團隊討論](guidance-mdt.html) |
{: .grid .rwd-table}

- 參數只有 `Measurement Period`，用於決定量測年度。生物標記的判讀不受量測期間限制。
- 回傳 null 表示資料不足以判讀，不代表陰性。
- 判讀以病人為單位，沒有限定到某一個原發腫瘤，見[待確認事項](guidance-ambiguities.html#per-patient)。
- 執行時需要病人的 Observation 與 Composition，不需要值集，也不需要外部術語伺服器。
- 測試見[測試涵蓋的範圍](#test-coverage)與[測試結果](#test-results)，範例見[範例](examples.html#biomarkers)。

## 規則如何被驗證 {#testing}

本指引的每一條規則都以合成個案實際執行過。測試工具以 [cql-execution](https://github.com/cqframework/cql-execution) 執行 CQL，把每個合成個案的計算結果與事先寫好的預期結果逐一比對。另外有一份獨立撰寫的 Python 參考實作，以同一批個案計算，兩者的結果必須相同。測試工具與全部測試個案都在公開的原始碼儲存庫，實作者可以在本機重跑一次，也可以拿同一批個案核對自己的計算程式。

### 在本機執行測試

執行需要 Java 17 以上、Node 20 以上、curl 與 Python 3。

```bash
git clone https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig.git
cd ntucc-fhir-colorectal-cancer-ig
python3 -m pytest -q
ig/tools/cql-test/run.sh
```

第一個指令執行 Python 參考實作與規格一致性的測試，第二個指令轉譯 CQL 並執行所有 CQL 測試。

第一次執行會安裝 Node 套件並下載 CQL 轉譯器（cql-to-elm）。`run.sh` 先把本指引的兩個函式庫與三個共用函式庫轉譯成 ELM，再對 `ig/tools/cql-test/tests/` 下每個測試檔的每個個案執行 CQL，比對各定義回傳的結果。任何一項不符，結束代碼為 1。測試時使用的共用函式庫，是隨原始碼附上的癌登長表 IG 與腫瘤基礎 IG 函式庫原始檔，內容與兩份實作指引發布的相同。

### 測試涵蓋的範圍 {#test-coverage}

| 測試檔 | 內容 |
|--------|------|
| `ig/tools/cql-test/tests/crc-qi.test.js` | `tests/fixtures/synthetic-cases.json` 的全部合成個案，轉成符合癌登長表 IG 的資料（一個個案一份 Composition 加上它的欄位資源，指標 1 的資料與第五點宣告連到個案的原發腫瘤）。涵蓋每條規則的邊界值，例如淋巴結 11、12、90、95 顆，手術方式 27、30、90、99，第 42 天與第 43 天開始治療，病理報告後第 0、84、85 天切除與報告前一天切除，闌尾、特殊組織型態、跨院治療、各種個案分類、不存在的日期、院內重複個案與治療前已死亡 |
| `ig/tools/cql-test/tests/examples.test.js` | 本指引的[合成範例個案](examples.html#cases)，確認它們落在範例頁所寫的群體。另外測試指標 1 的輔助函式 `Registry Candidate Malignant Polyps` |
| `ig/tools/cql-test/tests/supplementary.test.js` | `ColorectalCancerSupplementaryRules` 的每個定義：MMR、RAS、BRAF、HER2、PD-L1 的各種結果組合與資料不足的情形，以及多專科團隊討論的團隊別與年度 |
{: .grid .rwd-table}

測試的原則：

- 測試用的癌症登記個案以癌登長表 IG 提供的產生工具建立，資料結構與癌登長表 IG 的 Profiles 一致，不手寫資源。
- 每個個案的預期值都依原文手寫，不從任何一份實作的輸出複製。
- 指標原文有待確認之處時，預期結果依[待確認事項](guidance-ambiguities.html)記載的解讀手寫。

### 測試結果 {#test-results}

以下是本指引目前內容的測試結果。

| 項目 | 結果 |
|------|------|
| Python 參考實作與規格一致性（pytest） | 332 項測試，全部通過 |
| `tests/crc-qi.test.js` | 126 個個案、1638 項比對，全部通過 |
| `tests/examples.test.js` | 20 個個案、220 項比對，全部通過 |
| `tests/supplementary.test.js` | 48 個個案、61 項比對，全部通過 |
{: .grid .rwd-table}

`tests/crc-qi.test.js` 的每個個案比對三項指標的 13 個群體與補充資料定義，所以比對的項數是個案數的 13 倍。

## 與 0.1.0 版的差異 {#comparison}

本指引自 0.2.0 版起，癌症登記資料由自訂的資料格式改為直接使用癌登長表 IG 的資料格式，共通收錄規則改由癌登長表 IG 的共用函式庫計算。為了確認這次調整沒有改變指標的結果，以同一批合成個案在調整前後各執行一次，逐個案比對 13 個群體：

| 項目 | 0.1.0 版 | 0.2.0 版起 |
|------|----------|------------|
| 執行的合成個案 | 120 個 | 119 個 |
| 比對項目（每個個案 13 個群體） | 1560 項，0 項失敗 | 1547 項，0 項失敗 |
| 以全部合成個案計算的指標 1（收錄、分母、分母排除、分子） | 97、15、1、9 | 97、15、1、9 |
| 以全部合成個案計算的指標 2 | 97、53、4、44 | 97、53、4、44 |
| 以全部合成個案計算的指標 3 | 97、12、1、5 | 97、12、1、5 |
{: .grid .rwd-table}

上表是 0.2.0 版改版當時以同一批 120 個合成個案比對的結果。之後為三碼的手術方式代碼新增了 7 個合成個案，這些個案不在這次比對之內，目前的個案數與比對項目數見[測試結果](#test-results)。

少執行的 1 個個案測的是舊資料格式才有的情形（一筆欄位資料同時歸屬兩個腫瘤），在癌登長表 IG 的資料格式沒有對等的寫法。另有 1 個個案的結果不同：原發部位寫成格式錯誤的「C1.87」時，舊版判為格式錯誤而不收錄，現在取值時去掉小數點得到 C187，視為乙狀結腸而收錄。符合癌登長表 IG 的資料不會出現這種代碼。

曾經使用 0.1.0 版的實作者要留意三項行為上的差異：

| 項目 | 0.1.0 版 | 0.2.0 版起 |
|------|----------|------------|
| 計數單位 | 原發腫瘤（Condition） | 癌症登記個案（Composition） |
| 院內重複個案的比對範圍 | 量測期間內的個案 | 113 年 1 月 1 日以後的全部個案 |
| 不完整的最初診斷日期（日不詳、月日不詳） | 不收錄 | 整個月或整年落在量測期間內就收錄 |
{: .grid .rwd-table}

後兩項是癌登長表 IG 共用函式庫的行為，與系列其他癌別一致。目前的合成個案沒有涵蓋這兩種情形，所以沒有反映在上面的比對結果，說明見[待確認事項](guidance-ambiguities.html#series-differences)。

## 移植規則時要注意的地方 {#porting-notes}

以下是驗證過程中實際遇到的問題，自行移植計算規則的實作者可以先留意：

- **以個案為單位，不是以病人為單位**：同一位病人可能有兩個原發腫瘤。規則以癌症登記個案（Composition）為單位，欄位由 Composition 的 `section.entry` 歸屬到個案。
- **原始值只做最小的整理**：只去除前後的半形空白，數字只接受半形數字。空白與全形數字的處理不一致，是不同實作算出不同結果最常見的原因。
- **不存在的日期**：有些引擎不會拒絕 2 月 31 日這類日期，`20250231` 會被當成有效日期並計入指標 3 的分子。共用函式庫的 `"Registry Date"` 會先檢查該月的天數，自行實作時要做同樣的檢查。
- **JavaScript 引擎（cql-execution）的特性**：`Version`、`Code` 是 CQL 保留字，不能當作識別字。以 FHIR 的 `id` 元素排序時比較的是物件而不是字串，要先取出字串。`Coalesce` 的參數若是 List 會被展開成元素。沒有提供、也沒有預設值的參數不是 null。
