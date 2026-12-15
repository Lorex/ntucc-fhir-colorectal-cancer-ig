{% include disclaimer.md %}

本頁說明資料經由哪些路徑進入指標計算、本指引的設計原則、包含與不包含的範圍，以及與臺灣核心實作指引（TW Core IG）、臺灣腫瘤基礎實作指引（腫瘤基礎 IG）、臺灣癌症登記長表實作指引（癌登長表 IG）的關係。想了解整體設計的臨床人員與資訊人員都適合閱讀。

## 資料進入指標計算的三條路徑

<p><img src="data-flow.svg" alt="資料流程圖：原始臨床資料分成癌症登記個案、指標 1 需要的資料與第五點外院資料三條路徑，分別供共通收錄規則與指標 2、3、指標 1、各指標的分母排除使用，再由臨床規則函式庫與指標定義計算出指標報告" style="display: block; float: none; margin-left: auto; margin-right: auto; width: 100%; max-width: 1000px;"/></p>

原始臨床資料（病理報告、大腸鏡檢報告、手術紀錄、放化療紀錄）經由三條路徑進入指標計算：

- **癌症登記個案**：一份符合癌登長表 IG 的個案文件（Composition，`lf-Composition-profile`），各長表欄位是它參照的 Condition、Observation、Procedure。共通收錄規則（共用函式庫 `TWCancerQICommon`）由它判斷癌別、診斷日期、院內重複個案、個案分類、跨院治療、治療前已死亡，指標 2、3（癌登資料庫）也讀取它。
- **指標 1 需要的資料**：惡性息肉（原發腫瘤）、惡性息肉病理報告、大腸鏡高風險特徵（A）、病理高風險特徵（B、C、D）、治癒性切除，每一筆都連到個案的原發腫瘤，供指標 1（醫院自行申報）使用。
- **第五點外院資料**：外院資料排除宣告（逐個案、逐指標），用於各指標的分母排除。

計算由臨床規則函式庫 `ColorectalCancerCoreIndicators` 執行，計數單位是癌症登記個案。三個指標定義（Measure）`crc-qi-01`、`crc-qi-02`、`crc-qi-03` 引用它，產出指標報告（MeasureReport）。

### 為什麼指標 2、3 讀癌登欄位，而不是臨床資料

國民健康署文件中，指標 2、3 的「癌登資料選用欄位」已逐條寫出長表欄位與值域（例如「申報醫院原發部位手術方式(4.1.4)＝30~90」）。直接讀取這些欄位，計算結果才能與國民健康署及癌症登記中心的核算方式一致。如果改從手術紀錄、檢驗結果等臨床資料推導，每個欄位都要多一層臨床到癌登的轉換，誤差來源也會變多。

臨床資料轉成癌登欄位（摘錄）屬於癌症登記作業，與本指引的指標層分開。

### 為什麼指標 1 不只讀癌登欄位

原文寫明：「癌登資料指標分母僅能提供條件 B/D」、「條件 A/C 無法由現行癌登資料庫取得」，「癌登資料選用欄位：醫院自行申報」。因此指標 1 讀取臨床來源的資料：大腸鏡檢報告（條件 A）、病理報告（條件 B、C、D）及後續手術。癌登欄位只用在輔助函式，協助醫院找出可能符合的個案，不進入指標的任何群體，見[指標定義與原文對照](guidance-indicators.html#qi-01-operational)。

## 設計原則 {#principles}

1. **逐字對回原文**：指標 2、3 的臨床規則直接讀取國民健康署文件寫明的癌症登記長表欄位（例如 4.1.4、2.14），每一條條件對應到原文的哪一句，列在[指標定義與原文對照](guidance-indicators.html)。
2. **保留原始申報值**：臨床規則透過癌登長表 IG 的共用函式庫讀回長表的原始值，`00000000`、`99999999` 等特殊日期不會被推論成日期。
3. **兩份實作互相驗證**：每條規則有一個編號（criterion_id），CQL 與 Python 參考實作分別實作同一張規則表，並以同一批合成個案驗證。
4. **不替主管機關做決定**：原文沒有寫清楚的地方不自行補規則，列入[待確認事項](guidance-ambiguities.html)。
5. **收錄規則由臨床規則計算**：院內重複個案、治療前已死亡等共通收錄規則都由臨床規則計算。只有「外院資料」取決於醫院能否取得資料，由醫院以資料逐個案、逐指標宣告。

## 範圍 {#scope}

### 包含

- 國民健康署「115 年癌症診療核心測量指標」**大腸癌 3 項**，依 115/06/18 修訂的「附件1 大腸癌公告指標修訂對照表」與「附件2 大腸癌診療公告指標」。
- 說明檔（收錄資料說明）中適用於大腸癌的共通收錄規則。
- 指標 1 所需資料與第五點外院資料宣告的資料格式。
- 可執行的臨床規則（CQL）、指標定義（Measure）、合成範例、Python 參考實作與自動化測試。
- 臨床醫師提供的院內品質指標與判讀規則中，與指標 1 對應的補充操作型定義，以及生物標記與多專科團隊討論的判讀規則（函式庫 `ColorectalCancerSupplementaryRules`，沒有對應的 Measure）。

### 不包含

- 其他 12 種癌別的指標。乳癌、肺癌、胃癌由系列的其他實作指引處理。
- 期別存活率：原文說明由國民健康署委託的癌症登記中心統一分析後回饋醫院，醫院不需申報。
- 癌症登記長表的完整欄位與完整代碼表。這些由癌登長表 IG 定義，本指引不重複，也**不列舉**手術方式等欄位的代碼意義，以免與長表摘錄手冊不一致。
- 臨床資料轉成癌登欄位的摘錄規則。
- 任何官方核准、申報保證或臨床決策建議。

## 與所繼承實作指引的關係 {#upstream}

### TW Core IG

系列的所有實作指引統一以同一版 [TW Core IG](https://twcore.mohw.gov.tw/ig/twcore/0.3.2/index.html) 為基礎。本指引的惡性息肉病理報告繼承 TW Core IG 的 DiagnosticReport，病理高風險特徵繼承 TW Core IG 的檢驗結果 Observation，大腸鏡高風險特徵繼承 TW Core IG 的 Observation Clinical Result。

### 腫瘤基礎 IG

[腫瘤基礎 IG](https://ig.fhir.tw/oncology-base/) 定義癌症病人、原發腫瘤、期別、癌症相關處置等各癌共用的 Profiles。本指引的治癒性切除繼承它的癌症相關處置 Profile。原發腫瘤的部位與組織型態表示法（`bodySite` 與組織型態性態 Extension）也來自它，經由癌登長表 IG 的原發腫瘤 Profile 沿用。

生物標記與多專科團隊討論的資料以腫瘤基礎 IG 的腫瘤標記 Observation、基因變異 Observation 與多專科團隊討論紀錄表示，判讀規則來自它的共用函式庫 `TWOncoCommon`，見[生物標記判讀](guidance-biomarkers.html)與[多專科團隊討論](guidance-mdt.html)。

### 癌登長表 IG {#twcr-lf}

[癌登長表 IG](https://ig.fhir.tw/twcrlf/) 定義整份癌症登記長表的 FHIR 表示方式：一個癌症登記個案是一份文件，Composition 參照各欄位的 Condition、Observation 與 Procedure，每個欄位有自己的 Profile，有代碼表的欄位綁定官方代碼表的值集。

本指引繼承自癌登長表 IG，關係如下：

1. **直接使用它的資料格式**：癌症登記資料直接使用癌登長表 IG 的 Profiles，本指引不另外定義，也不需要欄位對欄位的轉換。
2. **引用它的共用函式庫**：`TWCRLFCommon."Field"(個案, 欄位序號)` 讀回長表欄位的原始申報值，`TWCancerQICommon."Eligible Cases"` 套用各癌共通的收錄規則。要引用時，在 CQL 加上[臨床規則](cql.html#includes)頁列出的 include 即可。
3. **惡性息肉繼承它的原發腫瘤**：本指引的惡性息肉 Profile 繼承癌登長表 IG 的原發腫瘤 Profile。

指標需要的幾種值，共用函式庫都能原樣讀回：區域淋巴結檢查數目的實際顆數（判斷 12 顆的門檻）、手術方式的原始代碼（判斷 30 的門檻），以及日期的特殊值（例如 `99999999`）。癌登欄位存放在癌登長表 IG 哪個資料格式的哪個位置，只列在[臨床規則的欄位對照表](cql.html#fields)，共用函式庫的說明見[癌登長表 IG 的臨床規則頁](https://ig.fhir.tw/twcrlf/cql.html)。

#### 代碼表：原始值的意義

臨床規則讀取的是原始代碼，代碼的意義以國民健康署公布的長表摘錄手冊為準。癌登長表 IG 的代碼系統收錄了這些代碼表，可作為查閱的參考：

- **個案分類（2.3）**：共通收錄規則選取 class 1（申報醫院診斷，並於申報醫院接受全部或部份的首次療程）與 class 2（他院診斷，於申報醫院接受全部或部份的首次療程）。
- **診斷狀態分類（2.3.1）**：代碼 2 為「於他院診斷，因該癌症於首次療程內、未復發或復發狀況不明下，至申報醫院就診」。
- **治療狀態分類（2.3.2）**：代碼 3 為「於申報醫院接受部分首次療程，也於他院接受部分首次療程，或申報醫院委託他院執行部分放射治療」。代碼 0 為未於申報醫院接受任何治療即死亡。代碼 4 為首次療程是不予治療、密切觀察或僅緩和照護。

## 遵循的標準

| 標準 | 本指引的做法 |
|------|--------------|
| HL7 Quality Measure IG（`hl7.fhir.uv.cqm` 2.0.0） | 三個指標定義都是比率型指標，宣告 `cqm-proportionmeasure` 與 `cqm-cqlmeasure`，並宣告群體的計數單位是 Composition（癌症登記個案）。沒有宣告 `cqm-publishablemeasure`，因為草稿不具備它要求的正式識別碼與背書資料 |
| CRMI（`hl7.fhir.uv.crmi` 2.0.0） | 臨床規則函式庫宣告 `crmi-shareablelibrary`、`crmi-computablelibrary`、`crmi-publishablelibrary`、`crmi-executablelibrary`，Library 資源同時帶有 CQL 原始檔與可供引擎執行的 ELM |
| Using CQL（`hl7.fhir.uv.cql` 2.0.0） | 臨床規則函式庫宣告 `cql-library` |
| TW Core IG | 指標 1 的病理報告與高風險特徵直接繼承，其餘經由腫瘤基礎 IG 與癌登長表 IG 繼承。外院資料排除宣告是管理性宣告，直接繼承 FHIR R4 的 Observation |
| 腫瘤基礎 IG | 治癒性切除繼承癌症相關處置 Profile |
| 癌登長表 IG | 本指引繼承自癌登長表 IG。個案資料直接使用它的 Profiles，臨床規則引用它的共用函式庫 |
| mCODE | 不直接相依。原發腫瘤的部位與組織型態表示法經由腫瘤基礎 IG 而來 |
{: .grid .rwd-table}

## 本指引定義的內容

| 類型 | 內容 |
|------|----------|
| Profile | 惡性息肉、惡性息肉病理報告、病理高風險特徵、大腸鏡高風險特徵、治癒性切除、外院資料排除宣告，見 [FHIR Profiles 及 Extensions](profiles-and-extensions.html#local-profiles) |
| CodeSystem | `crc-indicator-concept`（指標 1 的自訂代碼）、`crc-outside-data`（第五點排除的指標與理由），見[專門術語](terminologies.html) |
| 邏輯模型 | [CRCIndicatorDataModel](StructureDefinition-CRCIndicatorDataModel.html) |
| Library | [ColorectalCancerCoreIndicators](Library-ColorectalCancerCoreIndicators.html)、[ColorectalCancerSupplementaryRules](Library-ColorectalCancerSupplementaryRules.html) |
| Measure | [crc-qi-01](Measure-crc-qi-01.html)、[crc-qi-02](Measure-crc-qi-02.html)、[crc-qi-03](Measure-crc-qi-03.html) |
| CapabilityStatement | [crc-qi-server](CapabilityStatement-crc-qi-server.html) |
{: .grid .rwd-table}

完整清單見[規範文件](artifacts.html)。
