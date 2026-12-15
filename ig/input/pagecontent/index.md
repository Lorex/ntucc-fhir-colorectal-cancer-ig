{% include disclaimer.md %}

## 專案介紹

大腸癌診療核心測量指標 FHIR 實作指引（以下簡稱本指引）採用 HL7® FHIR® standard（Fast Healthcare Interoperability Resources）IG 建置方法，在 [FHIR R4.0.1](http://hl7.org/fhir/R4/) 的標準基礎上，以 FHIR Measure 與 Clinical Quality Language（CQL）表達衛生福利部國民健康署「115 年癌症診療核心測量指標」（115/04/20 發布，大腸癌附件於 115/06/18 修訂）大腸癌診療的三項強制申報指標（指標編號 1、2、3）。

| 項目 | 內容 |
|------|------|
| Package ID | `io.github.healthymind-tech.ntucc-colorectal-cancer` |
| Canonical | `https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig` |
| 版本 | `0.2.0-preview.1`（2026-12-15） |
| 狀態 | 草稿（`draft`） |
| FHIR 版本 | R4（4.0.1） |
| 邏輯表達 | CQL 1.5 |
{: .grid .rwd-table}

### 與其他實作指引的關係 {#series}

本指引是臺灣癌症系列 FHIR 實作指引的一員。系列的繼承關係如下圖，本指引繼承臺灣癌症登記長表實作指引：

<p><img src="series-architecture.svg" alt="臺灣癌症系列 FHIR 實作指引的繼承關係圖" style="display: block; float: none; margin-left: auto; margin-right: auto; width: 100%; max-width: 820px;"/></p>

| 實作指引 | 在系列中的位置 | 與本指引的關係 |
|----------|----------------|----------------|
| [臺灣核心實作指引（TW Core IG）](https://twcore.mohw.gov.tw/ig/twcore/0.3.2/) 0.3.2 | 整個系列的基礎 | 本指引使用的 Profiles 都由它一路繼承而來。指標 1 的病理報告與高風險特徵 Profiles 繼承它的 DiagnosticReport 與 Observation Profiles |
| [臺灣腫瘤核心實作指引](https://ig.fhir.tw/oncology-core/) | 繼承 TW Core IG | 定義癌症病人、原發腫瘤、期別與癌症相關處置的共用 Profiles。本指引的治癒性切除 Profile 繼承它的癌症相關處置 Profile，生物標記與多專科團隊會議的判讀規則也以它的 Profiles 與共用函式庫表示 |
| [臺灣癌症登記長表實作指引](https://ig.fhir.tw/twcrlf/) | 繼承臺灣腫瘤核心實作指引 | 本指引繼承它。個案資料直接使用它的 Profiles，一個癌症登記個案就是一份它的 Composition，CQL 引用它的兩個共用函式庫 |
| [乳癌診療核心測量指標實作指引](https://ig.fhir.tw/breast-cancer/) | 繼承臺灣癌症登記長表實作指引 | 同一層的指標實作指引，共用同一套收錄規則函式庫 |
| [肺癌診療核心測量指標實作指引](https://ig.fhir.tw/lung-cancer/) | 繼承臺灣癌症登記長表實作指引 | 同上 |
| [胃癌診療核心測量指標實作指引](https://ig.fhir.tw/gastric-cancer/) | 繼承臺灣癌症登記長表實作指引 | 同上 |
| [大腸癌診療核心測量指標實作指引](https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/) | 繼承臺灣癌症登記長表實作指引 | 本指引 |
| 其他癌別的指標實作指引 | 規劃中，繼承臺灣癌症登記長表實作指引 | 尚未發布 |
| 健保癌症藥品事前審查（TWPAS） | 不在繼承樹內，以邏輯模型 Mapping 對應到臺灣腫瘤核心實作指引 | 沒有直接關係 |
{: .grid .rwd-table}

本指引的範疇：

- **定義的內容**：1 個 CQL 函式庫（Library）、3 個指標（Measure）、指標 1 所需的 6 個臨床事實與外院資料宣告 Profiles、2 個代碼系統與相關值集、1 個說明指標所需資料項目的邏輯模型、1 個能力聲明，以及合成範例。
- **不定義的內容**：本指引沒有自己的癌症登記欄位 Profile。指標用到的每個癌症登記欄位都直接讀取 TWCR_LF 的 Profiles，資料只要符合 TWCR_LF，就能拿來計算指標 2、3，不需要另外轉換。指標 1 是醫院自行申報的指標，需要另外提供大腸鏡與病理報告的臨床事實，這一部分才由本指引定義 Profile。

與前一版（0.1.0-preview.2）相比，本版把癌症登記資料的表示方式由自訂的欄位 Observation 改為繼承臺灣癌症登記長表實作指引並使用它的 Profiles，並把基礎由 TW Core IG 1.0.0 統一為系列共用的 0.3.2，差異見[版本歷程](history.html)與 [CQL](cql.html#comparison)。

## 專案背景

國民健康署每年公告癌症診療核心測量指標，由癌症診療品質認證醫院依癌症登記資料計算並申報。指標定義以文件公告，各醫院各自把文字轉成程式，容易出現解讀不一致，同一個條件在不同醫院可能算出不同的結果，定義改版時也要各自重寫。

臺灣癌症登記長表已有 FHIR 實作指引（TWCR_LF），癌症登記資料可以用一致的格式交換。本指引在這個基礎上，把大腸癌的指標定義寫成可以直接執行的 CQL，並以 Measure 描述各群體（收錄個案、分母、分母排除、分子）對應到哪一段邏輯。任何支援 CQL 的引擎拿到符合 TWCR_LF 的資料，都能算出相同的結果。

本指引的設計原則：

1. **逐字對回原文**：指標 2、3 的 CQL 直接讀取國民健康署文件寫明的癌症登記長表欄位（例如 4.1.4、2.14），每一條 CQL 條件對應到原文的哪一句，列在[指標定義與原文對照](guidance-indicators.html)。
2. **保留原始申報值**：CQL 透過 TWCR_LF 的共用函式庫讀回長表的原始值，`00000000`、`99999999` 等特殊日期不會被推論成日期。
3. **雙實作互驗**：每條規則有 criterion_id，CQL 與 Python 參考實作分別實作同一張規則表，並以同一批合成個案驗證。
4. **不替官方做決定**：原文沒有寫清楚的地方不自行補規則，列入[已知歧義與待確認事項](guidance-ambiguities.html)。
5. **收錄規則寫在 Measure 邏輯中**：院內重複個案去重、治療前已死亡等共通收錄規則都由 CQL 計算。只有「外院資料」取決於醫院能否取得資料，由醫院以資料逐個案、逐指標宣告。

## 專案範圍

本專案制定大腸癌診療核心測量指標的計算邏輯與結果格式，不涉及應用系統開發，也不規範癌症登記資料如何申報。完整的包含與不包含項目見[架構與範圍](guidance-architecture.html#scope)。

納入的指標：

| 指標 | 名稱 | 資料來源 | Measure |
|------|------|----------|---------|
| 大腸癌指標編號 1 | malignant polyp（T1 cancer）若有 A、B、C、D 之一，於病理報告後 12 週內接受治癒性切除的比率 | 醫院自行申報 | [crc-qi-01](Measure-crc-qi-01.html) |
| 大腸癌指標編號 2 | 病理期別第 I-III 期結腸癌手術病人，淋巴結病理檢查 12 顆以上的比率 | 癌登資料庫 | [crc-qi-02](Measure-crc-qi-02.html) |
| 大腸癌指標編號 3 | 第 II、III 期（臨床期別為主）直腸癌病人，6 週內開始治療的比率 | 癌登資料庫 | [crc-qi-03](Measure-crc-qi-03.html) |
{: .grid .rwd-table}

### 使用案例

1. **醫院自行計算指標**：癌症登記或品質管理人員以院內符合 TWCR_LF 的癌症登記資料，計算指定年度的指標結果，取得各群體個案數與比率。
2. **申報指標 1 的臨床事實**：醫院把大腸鏡檢報告與病理報告中與惡性息肉有關的事實，以本指引的 Profiles 提供，計算醫院自行申報的指標 1。
3. **追蹤未達分子的個案**：取得落在分母但不在分子的個案清單，回頭檢視手術紀錄、病理報告與癌症登記編碼。
4. **驗證指標計算程式**：醫院或廠商以本指引的合成範例與測試個案，核對自己的計算程式是否與指標定義一致。
5. **指標定義改版的比對**：指標定義異動時，只需要修改 CQL 與對照表，各醫院不必各自重寫程式。

### 循序圖 {#sequence-diagram}

下圖說明資料提供端、FHIR 伺服器與指標使用端之間的資料交換流程。伺服器必須支援的能力見[能力聲明](capabilitystatements.html)，操作的用法見[查詢參數與操作定義](searchparameters-and-operations.html)。

<p><img src="sequence-diagram.svg" alt="大腸癌診療核心測量指標資料交換循序圖" style="display: block; float: none; width: 100%; max-width: 1000px;"/></p>

不透過 FHIR 伺服器，直接以 CQL 引擎在本機計算也可以，做法見 [CQL](cql.html#testing)。

## 如何閱讀這個實作指引（IG）

本指引的網站架構如下圖，各章節說明如下：

<p><img src="index-structure.svg" alt="大腸癌診療核心測量指標實作指引網站架構圖" style="display: block; float: none; margin-left: auto; margin-right: auto; width: 100%; max-width: 1000px;"/></p>

- **[應用說明](index.html)**：本指引的介紹、背景、範圍、使用案例與循序圖。
- **[視覺化邏輯模型](models.html)**：以圖呈現指標所需的資料項目對照到哪個 Profile 的哪個欄位。
- **指引**：說明性的內容，每頁一個主題。
    - **[一般指引](guidance-general.html)**：如何使用本指引、資料流程、如何執行 Measure 與解讀結果。
    - **[架構與範圍](guidance-architecture.html)**：分層架構、包含與不包含的範圍、與 TW Core、TW Oncology Core、TWCR_LF 的關係。
    - **[指標定義與原文對照](guidance-indicators.html)**：每項指標的定義、分母與分子、與指標原文的逐條對照、115 年修訂重點，以及與國民健康署原文的核對結果。
    - **[個案組成與收錄規則](guidance-case-assembly.html)**：一個癌症登記個案如何由 TWCR_LF 的資源組成，以及各癌共通的收錄規則與院內重複個案的處理。
    - **[已知歧義與待確認事項](guidance-ambiguities.html)**：指標原文沒有寫清楚的地方，以及本指引採用的解讀。
    - **[術語對應與審核](guidance-terminology.html)**：本地代碼與 LOINC、SNOMED CT 的候選對應與審核方式。
    - **[生物標記判讀規則](guidance-biomarkers.html)**：MMR、RAS、BRAF、HER2、PD-L1 的判讀規則與表示方式。
    - **[多專科團隊會議](guidance-mdt.html)**：多專科團隊會議討論的判定規則與表示方式。
    - **[規格來源與追溯](guidance-sources.html)**：指標原文的來源檔案、雜湊值與追溯鏈。
- **[CQL](cql.html)**：CQL 函式庫的結構、欄位對照表、如何在本機執行測試，以及改版前後的比對。
- **[規範文件](artifacts.html)**：本指引定義的所有規範內容。
    - **[能力聲明](capabilitystatements.html)**：伺服器應支援的資源、Profiles 與操作。
    - **[查詢參數與操作定義](searchparameters-and-operations.html)**：使用的查詢參數與 `$evaluate-measure` 操作。
    - **[邏輯模型](logical-models.html)**：以易懂名稱列出的資料項目與對應（Mappings）。
    - **[FHIR Profiles 及 Extensions](profiles-and-extensions.html)**：本指引使用的 TWCR_LF Profiles 與自行定義的 Profiles。
    - **[Measure 與 Library](measures-and-libraries.html)**：指標與 CQL 函式庫的清單。
    - **[專門術語](terminologies.html)**：本指引使用的代碼系統與值集。
    - **[相依性與智慧財產權](dependencies.html)**：相依的實作指引與智慧財產權聲明。
- **[範例](examples.html)**：合成的癌症登記個案、指標 1 臨床事實與指標結果範例。
- **[下載](downloads.html)**：下載整個 IG、Package、定義檔與範例檔。
- **[安全性](security.html)**：實作時有關資料存取授權與安全的要求。
- **[版本歷程](history.html)**：各版本的清單與說明。

## 作者與貢獻者 {#authors}

<div style="padding-left: 10px;">
<table class="grid rwd-table">
<thead>
<tr class="header">
<th style="width:12%; vertical-align: middle;">角色</th>
<th style="width:38%; vertical-align: middle;">名稱</th>
<th style="vertical-align: middle;">說明</th>
</tr>
</thead>
<tbody>
<tr>
<td style="vertical-align: middle;">原作者</td>
<td style="vertical-align: middle;"><a href="https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig">NTUCC FHIR Colorectal Cancer IG（healthymind-tech）</a></td>
<td style="vertical-align: middle;">本指引的原始設計、CQL、參考實作、測試與發布流程</td>
</tr>
<tr>
<td style="vertical-align: middle;">貢獻者</td>
<td style="vertical-align: middle;">Lorex</td>
<td style="vertical-align: middle;">系列格式對齊改版（0.2.0-preview.1）</td>
</tr>
</tbody>
</table>
</div>

問題回報與建議請至原始碼儲存庫的 [Issues](https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig/issues)。回報時請不要附上真實病人資料。
