{% include disclaimer.md %}

本頁說明如何使用本指引：誰需要做什麼、資料怎麼流動、如何執行指標計算，以及如何解讀結果。所有讀者都可以從這一頁開始，再依自己的角色讀後面的頁面。

## 本指引提供什麼

| 內容 | 用途 | 在哪裡 |
|------|------|--------|
| 臨床規則函式庫 `ColorectalCancerCoreIndicators` | 三項指標的判定規則，以 CQL（Clinical Quality Language，臨床品質語言）寫成，可以直接交給支援 CQL 的引擎執行 | [Library](Library-ColorectalCancerCoreIndicators.html)、[臨床規則](cql.html) |
| 指標定義 `crc-qi-01`、`crc-qi-02`、`crc-qi-03` | 描述每項指標有哪些群體，各群體對應臨床規則的哪個定義 | [Measure 與 Library](measures-and-libraries.html) |
| 指標 1 的資料格式 | 惡性息肉、病理報告、條件 A 到 D、治癒性切除如何表示 | [FHIR Profiles 及 Extensions](profiles-and-extensions.html#local-profiles) |
| 外院資料排除宣告的資料格式 | 收錄資料說明第五點如何宣告 | [個案組成與收錄規則](guidance-case-assembly.html#outside-data) |
| 生物標記與多專科團隊討論的判讀規則 | 臨床醫師提供的院內判讀規則，不屬於國民健康署指標 | [生物標記判讀](guidance-biomarkers.html)、[多專科團隊討論](guidance-mdt.html) |
| 合成範例與測試個案 | 核對計算程式是否正確 | [範例](examples.html)、[臨床規則](cql.html#testing) |
{: .grid .rwd-table}

本指引沒有另外定義癌症登記欄位的資料格式。指標讀取的癌症登記資料，就是符合[臺灣癌症登記長表實作指引（癌登長表 IG）](https://ig.fhir.tw/twcrlf/)的資料。

## 依角色閱讀

- **臨床醫師、癌症登記與品質管理人員**：先看[指標定義與原文對照](guidance-indicators.html)確認每個條件的解讀，再看[待確認事項](guidance-ambiguities.html)了解原文沒有寫明的地方本指引怎麼處理。
- **提供癌症登記資料的資訊人員**：資料只要符合癌登長表 IG 即可，不需要為指標 2、3 另外準備資料。重點是[個案組成與收錄規則](guidance-case-assembly.html)說明的個案組成方式，以及[視覺化邏輯模型](models.html)列出的欄位必須填寫正確。
- **提供指標 1 資料的資訊人員**：看[指標定義與原文對照](guidance-indicators.html#qi-01)與[FHIR Profiles 及 Extensions](profiles-and-extensions.html#local-profiles)，每一筆資料都必須連到個案的原發腫瘤。
- **建置指標計算服務的資訊人員與廠商**：看[臨床規則](cql.html)與[查詢參數與操作定義](searchparameters-and-operations.html)，並用[範例](examples.html)與測試個案驗證。
- **術語與臨床專家**：看[術語對應與審核](guidance-terminology.html)、[生物標記判讀](guidance-biomarkers.html)與[多專科團隊討論](guidance-mdt.html)。

## 資料流程

1. 醫院的癌症登記系統把每個癌症登記長表個案轉成一份符合癌登長表 IG 的文件。每份文件有一個 Composition（文件的主體），個案的各個欄位是 Composition 參照的 Condition、Observation 與 Procedure 資源。
2. 要計算指標 1 的醫院，另外把大腸鏡檢報告與病理報告中的發現（惡性息肉、條件 A 到 D、病理報告、治癒性切除）以本指引定義的資料格式提供，並連到個案的原發腫瘤。
3. 依收錄資料說明第五點要排除的個案，由醫院逐個案、逐指標提供一筆外院資料排除宣告。
4. 這些資料存入指標計算服務（FHIR 伺服器），或直接交給 CQL 引擎。同一位病人的所有個案必須掛在同一個 Patient 之下，否則院內重複個案無法比對，見[個案組成與收錄規則](guidance-case-assembly.html#same-patient)。
5. 計算時指定量測期間（Measurement Period），引擎逐一病人執行 `ColorectalCancerCoreIndicators`，得到每項指標各群體的個案。
6. 把所有病人的結果加總成指標報告（MeasureReport）。

整體的步驟見[應用說明的循序圖](index.html#sequence-diagram)。

## 執行指標計算

### 以 FHIR 伺服器執行

支援 [`Measure/$evaluate-measure`](http://hl7.org/fhir/R4/measure-operation-evaluate-measure.html) 操作的伺服器，載入本指引的套件與相依的癌登長表 IG 套件後，可以這樣計算 114 年（2025 年）診斷個案的指標 2：

```
GET [base]/Measure/crc-qi-02/$evaluate-measure?periodStart=2025-01-01&periodEnd=2025-12-31
```

伺服器回傳一份 MeasureReport。需要個案清單時加上 `reportType=subject-list`。參數說明見[查詢參數與操作定義](searchparameters-and-operations.html#operations)。

### 以 CQL 引擎在本機執行

不經過 FHIR 伺服器也能計算。本指引的原始碼附有以 [cql-execution](https://github.com/cqframework/cql-execution) 執行的工具，做法見[臨床規則](cql.html#testing)。

### 計算前的資料要求

- **一人一個 Patient**：同一人的多個 Patient 資源無法在臨床規則內合併，送進計算的資料必須先完成病人身分整合。
- **單一醫院**：一次計算只涵蓋單一醫院的資料。
- **參照可解析**：支援 `Condition/id`、以其結尾的絕對 URL，以及帶 `/_history/n` 的版本參照。`urn:uuid:` 參照需要在計算前解析。
- **先通過資料格式驗證**：`code`、`status` 等值前後帶空白這類不合法的 FHIR 資料，不同引擎的處理不一致，計算前資料應先通過 FHIR 驗證。

## 量測期間的意義 {#measurement-period}

量測期間（`Measurement Period`）指的是**最初診斷日期**所在的期間，不是手術日期或申報日期。最初診斷日期落在量測期間內的個案才會進入收錄群體。

指標文件規定收錄對象是自 113 年 1 月 1 日起新診斷的個案。這個起始日寫在共通收錄規則裡，即使量測期間設得更早，最初診斷日期早於 2024-01-01 的個案也不會被收錄。

期間以日期比較，起日與訖日當天都算在內。指標定義（Measure）的 `effectivePeriod` 是 115 年指標定義的生效期間，與量測期間是兩回事。

## 解讀結果 {#results}

每項指標有四個群體：

| 群體 | 意義 |
|------|------|
| 收錄個案（Initial Population） | 通過共通收錄規則的大腸癌個案。三項指標的收錄個案相同 |
| 分母（Denominator） | 收錄個案中符合該指標分母條件的個案 |
| 分母排除（Denominator Exclusion） | 分母中依第五點宣告排除的個案。指標 2 另外包含特殊組織型態的個案 |
| 分子（Numerator） | 分母中符合分子條件的個案 |
{: .grid .rwd-table}

- **指標值**是分子除以（分母減分母排除），MeasureReport 的 `measureScore` 已依此計算。
- MeasureReport 的分母個案數**包含**分母排除。要與國民健康署所稱的「分母」比較時，請用分母減分母排除。
- 臨床規則的 `Numerator n` 定義本身仍然包含被分母排除的個案。依比率型指標的計算方式，報告的分子是分子減分母排除。直接讀取 `Numerator n` 的結果而不經指標計算服務加總，會高估分子。
- 群體的計數單位是**癌症登記個案**，不是病人。原文的分子與分母是「人數」，依註 1 排除院內重複個案後，同一醫院、同一癌別每人只留一筆個案，所以在同一醫院內個案數等於人數。
- 三項指標都是正向指標，比率越高越好。分母減分母排除為 0 時沒有指標值。

MeasureReport 的範例見[範例](examples.html#measure-reports)。

## 外院資料 {#outside-data}

指標文件「壹、收錄資料說明」第五點說明外院資料是否納入計算的原則：分子與分母都屬外院資料時不列入計算，分母屬於本院而能取得外院的分子資料時必須納入，取不到時不列入計算。

是否取得外院資料不是癌症登記長表的欄位，本指引不推測，由醫院以[外院資料排除宣告](StructureDefinition-crc-outside-data-exclusion.html)逐個案、逐指標宣告，沒有宣告就是納入。規則見[個案組成與收錄規則](guidance-case-assembly.html#outside-data)。

## 版本與相依

本指引的臨床規則函式庫與指標定義，版本都與本指引的版本相同。`ColorectalCancerCoreIndicators` 引用癌登長表 IG 的共用函式庫 `TWCRLFCommon` 與 `TWCancerQICommon`，引用時不指定版本，實際使用的是執行環境所載入的癌登長表 IG 套件裡的版本，注意事項見[臨床規則](cql.html#upstream-version)。指標定義依據 115 年版，日後國民健康署修訂指標時，本指引會以新版本對應。
