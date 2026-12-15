{% include disclaimer.md %}

本頁說明本指引的分層架構、包含與不包含的範圍，以及與 TW Core IG、TW Oncology Core IG、臺灣癌症登記長表實作指引（TWCR_LF）的關係。

## 分層架構

<p><img src="data-flow.svg" alt="資料流程圖：原始臨床資料分成癌症登記個案、指標 1 臨床事實與第五點外院資料三條路徑，分別供共通收錄規則與指標 2、3、指標 1、各指標的分母排除使用，再由 Library 與 Measure 計算出 MeasureReport" style="display: block; float: none; margin-left: auto; margin-right: auto; width: 100%; max-width: 1000px;"/></p>

原始臨床資料（病理報告、大腸鏡檢報告、手術紀錄、放化療紀錄）經由三條路徑進入指標計算：

- **癌症登記個案**：一份 TWCR_LF 的 Composition（`lf-Composition-profile`），各長表欄位是它參照的 TWCR_LF Condition、Observation、Procedure。共通收錄規則（`TWCancerQICommon`）由它判斷癌別、診斷日期、院內重複個案、個案分類、跨院治療、治療前已死亡，指標 2、3（癌登資料庫）也讀取它。
- **指標 1 臨床事實**：惡性息肉（原發腫瘤）、惡性息肉病理報告、大腸鏡高風險特徵（A）、病理高風險特徵（B、C、D）、治癒性切除，每一筆都連到個案的原發腫瘤，供指標 1（醫院自行申報）使用。
- **第五點外院資料**：外院資料排除宣告（逐個案、逐指標），用於各指標的分母排除。

計算由 Library `ColorectalCancerCoreIndicators`（CQL，population basis 為 Composition）執行，Measure `crc-qi-01`、`crc-qi-02`、`crc-qi-03`（CQM proportion measure）引用它，產出 MeasureReport。

### 為什麼指標 2、3 讀癌登欄位，而不是臨床資源

國民健康署文件中，指標 2、3 的「癌登資料選用欄位」已逐條寫出長表欄位與值域（例如「申報醫院原發部位手術方式(4.1.4)＝30~90」）。直接讀取這些欄位，計算結果才能與國民健康署及癌症登記中心的核算方式一致。如果改從 Procedure、Observation 等臨床資源推導，每個欄位都要多一層臨床到癌登的轉換，誤差來源也會變多。

臨床資料轉成癌登欄位（摘錄）屬於癌症登記作業，與本指引的指標層分開。

### 為什麼指標 1 不只讀癌登欄位

原文寫明：「癌登資料指標分母僅能提供條件 B/D」、「條件 A/C 無法由現行癌登資料庫取得」，「癌登資料選用欄位：醫院自行申報」。因此指標 1 讀取臨床來源事實：大腸鏡檢報告（條件 A）、病理報告（條件 B、C、D）及後續手術。癌登欄位只用在輔助函式，協助醫院找出可能符合的個案，不進入 Measure 群體，見[指標定義與原文對照](guidance-indicators.html#qi-01-operational)。

## 範圍 {#scope}

### 包含

- 國民健康署「115 年癌症診療核心測量指標」**大腸癌 3 項**，依 115/06/18 修訂的「附件1 大腸癌公告指標修訂對照表」與「附件2 大腸癌診療公告指標」。
- 說明檔（收錄資料說明）中適用於大腸癌的共通收錄規則。
- 指標 1 所需臨床事實與第五點外院資料宣告的 FHIR 表達。
- 可執行的 CQL、Measure、合成範例、Python 參考實作與自動化測試。
- 臨床醫師提供的院內品質指標與判讀規則中，與指標 1 對應的補充操作型定義，以及生物標記與多專科團隊會議的判讀規則（函式庫 `ColorectalCancerSupplementaryRules`，沒有對應的 Measure）。

### 不包含

- 其他 12 癌別的指標。乳癌、肺癌、胃癌由系列的其他實作指引處理。
- 期別存活率：原文說明由國民健康署委託的癌症登記中心統一分析後回饋醫院，醫院不需申報。
- 癌症登記長表的完整欄位與完整代碼表。這些由 TWCR_LF 定義，本指引不重複，也**不列舉**手術方式等欄位的代碼意義，以免與長表摘錄手冊不一致。
- 臨床資料轉成癌登欄位的摘錄規則。
- 任何官方核准、申報保證或臨床決策建議。

## 與上游實作指引的關係 {#upstream}

### TW Core IG 0.3.2

系列的所有實作指引統一以 [TW Core IG 0.3.2](https://twcore.mohw.gov.tw/ig/twcore/0.3.2/) 為基礎。本指引的惡性息肉病理報告繼承 TW Core DiagnosticReport，病理高風險特徵繼承 TW Core 檢驗結果 Observation，大腸鏡高風險特徵繼承 TW Core Observation Clinical Result。

前一版以 TW Core IG 1.0.0 為基礎，並為了該版本臺灣版 ICD-10-CM 代碼系統收錄不全，在自訂的原發腫瘤 Profile 上改用國際 ICD-10-CM。本版不再自訂原發腫瘤 Profile，這項處理也隨之移除。

### TW Oncology Core IG

[TW Oncology Core IG](https://ig.fhir.tw/oncology-core/) 定義癌症病人、原發腫瘤、期別、癌症相關處置等各癌共用的 Profiles。本指引的治癒性切除繼承它的癌症相關處置 Profile。原發腫瘤的部位與組織型態表示法（`bodySite` 與組織型態性態 Extension）也來自它，由 TWCR_LF 的原發腫瘤 Profile 帶入。

生物標記與多專科團隊會議的判讀規則以 TW Oncology Core 的腫瘤標記 Observation、基因變異 Observation 與多專科團隊討論紀錄表示，判讀邏輯來自它的共用函式庫 `TWOncoCommon`，見[生物標記判讀規則](guidance-biomarkers.html)與[多專科團隊會議](guidance-mdt.html)。

### 臺灣癌症登記長表實作指引（TWCR_LF） {#twcr-lf}

[TWCR_LF](https://ig.fhir.tw/twcrlf/)（套件 `fhir.twcrlf`，canonical `https://ig.fhir.tw/twcrlf`）定義整份癌症登記長表的 FHIR 表示：一個癌症登記個案是一份文件，Composition 參照各欄位的 Condition、Observation 與 Procedure，每個欄位有自己的 Profile，有代碼表的欄位綁定官方代碼表的值集。

本指引與它的關係：

1. **繼承並使用它的 Profiles**：本指引繼承 TWCR_LF，癌症登記資料直接使用它的 Profiles，不另外定義 Profile，也不寫欄位層級的對應（Mapping）。
2. **引用共用 CQL 函式庫**：`TWCRLFCommon."Field"(個案, 欄位序號)` 讀回長表欄位的原始申報值，`TWCancerQICommon."Eligible Cases"` 套用各癌共通的收錄規則。
3. **Profile 繼承**：本指引的惡性息肉 Profile 繼承 TWCR_LF 的原發腫瘤 Profile。

#### 與前一版做法的差異

前一版（0.1.0-preview.2）**不相依、也不繼承** TWCR_LF，當時參考的是它較早的版本（套件 `fhir.TWCRLF` 0.1.1），理由是那個版本沒有相依 TW Core、沒有發布到套件登錄、而且部分欄位的代碼化表示無法還原長表原始值。前一版因此自訂了一個欄位 Observation，每個長表欄位一筆，以字串保存原始值。

這些理由在現行的 TWCR_LF 已不成立：

| 前一版的顧慮 | 現行 TWCR_LF 的情形 |
|--------------|---------------------|
| 沒有相依 TW Core，無法在同一條繼承鏈上整合 | 各 Profile 經由 TW Oncology Core 繼承 TW Core IG 0.3.2 |
| IG Publisher 無法以套件名稱取得 | 套件 `fhir.twcrlf` 可由 CI Build 取得 |
| 區域淋巴結檢查數目以代碼申報時無法判斷 12 顆的門檻 | 共用函式庫 `"Field"` 回傳長表原始值，數量與代碼兩種寫法都讀得到 |
| 手術方式的代碼系統只有區間代碼，無法判斷 30 的門檻 | 同上，`"Field"` 回傳原始代碼 |
| 日期的「不詳」值（例如 `99999999`）沒有表示方式 | 特殊日期值以 TWCR_LF 的原始值 Extension 保留，`"Field"` 讀回原始字串，由 `"Registry Date"` 判讀 |
{: .grid .rwd-table}

因此本版改為繼承 TWCR_LF，直接使用它的 Profiles。癌登欄位在 TWCR_LF 中的位置只列在 [CQL 的欄位對照表](cql.html#fields)，共用函式庫的 API 與原始值的表示規則見 [TWCR_LF 的 CQL 共用函式庫頁](https://ig.fhir.tw/twcrlf/cql.html)。

#### 代碼表：原始值的意義

CQL 讀取的是原始代碼，代碼的意義以國民健康署公布的長表摘錄手冊為準。TWCR_LF 的代碼系統收錄了這些代碼表，可作為查閱的參考：

- **個案分類（2.3）**：共通收錄規則選取 class 1（申報醫院診斷，並於申報醫院接受全部或部份的首次療程）與 class 2（他院診斷，於申報醫院接受全部或部份的首次療程）。
- **診斷狀態分類（2.3.1）**：代碼 2 為「於他院診斷，因該癌症於首次療程內、未復發或復發狀況不明下，至申報醫院就診」。
- **治療狀態分類（2.3.2）**：代碼 3 為「於申報醫院接受部分首次療程，也於他院接受部分首次療程，或申報醫院委託他院執行部分放射治療」。代碼 0 為未於申報醫院接受任何治療即死亡。代碼 4 為首次療程是不予治療、密切觀察或僅緩和照護。

## 標準符合度

| 標準 | 本指引的宣告 |
|------|--------------|
| HL7 Quality Measure IG（`hl7.fhir.uv.cqm` 2.0.0） | Measure 宣告 `cqm-proportionmeasure`、`cqm-cqlmeasure`，以 `cqm-populationBasis` 宣告 population basis，group 與 population 帶 linkId。未宣告 `cqm-publishablemeasure`，草稿不具備它要求的正式識別碼與背書資料 |
| CRMI（`hl7.fhir.uv.crmi` 2.0.0） | Library 宣告 `crmi-shareablelibrary`、`crmi-computablelibrary`、`crmi-publishablelibrary`、`crmi-executablelibrary`（Publisher 由 CQL 產生 ELM、`parameter` 與 `dataRequirement`） |
| Using CQL（`hl7.fhir.uv.cql` 2.0.0） | Library 宣告 `cql-library` |
| TW Core IG 0.3.2 | 指標 1 的病理報告與高風險特徵 Profiles 直接繼承，其餘經由 TW Oncology Core 與 TWCR_LF 繼承。外院資料排除宣告是管理性宣告，直接繼承 FHIR R4 Observation |
| TW Oncology Core IG | 治癒性切除繼承癌症相關處置 Profile |
| TWCR_LF | 繼承。個案資料直接使用它的 Profiles，CQL 引用它的共用函式庫 |
| mCODE | 不直接相依。原發腫瘤的部位與組織型態形狀經由 TW Oncology Core 而來 |
{: .grid .rwd-table}

## 本指引定義的 Artifacts

| 類型 | Artifact |
|------|----------|
| Profile | 惡性息肉、惡性息肉病理報告、病理高風險特徵、大腸鏡高風險特徵、治癒性切除、外院資料排除宣告，見 [FHIR Profiles 及 Extensions](profiles-and-extensions.html#local-profiles) |
| CodeSystem | `crc-indicator-concept`（指標 1 本地概念）、`crc-outside-data`（第五點排除的指標與理由），見[專門術語](terminologies.html) |
| 邏輯模型 | [CRCIndicatorDataModel](StructureDefinition-CRCIndicatorDataModel.html) |
| Library | [ColorectalCancerCoreIndicators](Library-ColorectalCancerCoreIndicators.html) |
| Measure | [crc-qi-01](Measure-crc-qi-01.html)、[crc-qi-02](Measure-crc-qi-02.html)、[crc-qi-03](Measure-crc-qi-03.html) |
| CapabilityStatement | [crc-qi-server](CapabilityStatement-crc-qi-server.html) |
{: .grid .rwd-table}

完整清單見[規範文件](artifacts.html)。

## 年度改版檢查清單 {#yearly-checklist}

國民健康署公告新年度指標時，除了依修訂對照表修改 CQL 邏輯外，下列各處要一併檢查：

- **收錄起始日**：共通的起始日（2024-01-01）在上游 TWCR_LF 的 `TWCancerQICommon`（`Collection Start Date`），新年度若有變動要與上游一起改。本指引要檢查的有參考實作 `reference/cohort.py` 的 `REGISTRY_START`、三個 Measure 的說明文字、[個案組成與收錄規則](guidance-case-assembly.html)、`mappings/crc-core-indicator-criteria.csv` 的 IP-DXDATE，以及合成個案的邊界日期。
- **版本**：`sushi-config.yaml`、CQL 的 `library` 宣告、Measure 與 ConceptMap 的版本、[應用說明](index.html)與[版本歷程](history.html)，之後重新產生 MeasureReport 範例與測試資料。
- **適用期間**：`Measure.effectivePeriod`，見[已知歧義與待確認事項](guidance-ambiguities.html) A-16。
- **年度標示**：IG 的說明與各頁中的「115 年」，以及[指標定義與原文對照](guidance-indicators.html#revision-115)的修訂重點一節。
- **來源**：`sources/hpa-<年度>/` 的新年度 PDF 與 `SHA256SUMS`，以及[規格來源與追溯](guidance-sources.html)。
- **範例資料年度**（選擇性）：合成個案的預設量測期間是 2025 年，隨改版調整時各處要一致。
