{% include disclaimer.md %}

本頁說明查詢資料與要求計算指標時使用的查詢參數（Search Parameters）與操作（Operations），供建置指標計算服務的資訊人員與廠商使用。

## 查詢參數

本指引沒有自訂查詢參數，全部沿用 FHIR R4 定義的標準查詢參數。[能力聲明](capabilitystatements.html)列出的查詢參數如下：

| Resource | 查詢參數 | 型別 | 要求 | 查詢範例 |
|----------|----------|------|------|----------|
| `Measure` | `url` | `uri` | SHALL | `GET [base]/Measure?url=https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Measure/crc-qi-02` |
| `Measure` | `version` | `token` | SHOULD | `GET [base]/Measure?url=[ig]/Measure/crc-qi-02&version=[版本]` |
| `Library` | `url` | `uri` | SHALL | `GET [base]/Library?url=[ig]/Library/ColorectalCancerCoreIndicators` |
| `Library` | `version` | `token` | SHOULD | `GET [base]/Library?url=[ig]/Library/ColorectalCancerCoreIndicators&version=[版本]` |
| `Composition` | `patient` | `reference` | SHALL | `GET [base]/Composition?patient=Patient/[id]` |
| `Composition` | `type` | `token` | SHOULD | `GET [base]/Composition?type=http://loinc.org\|72134-0` |
| `Condition` | `patient` | `reference` | SHALL | `GET [base]/Condition?patient=Patient/[id]` |
| `Observation` | `patient` | `reference` | SHALL | `GET [base]/Observation?patient=Patient/[id]` |
| `Procedure` | `patient` | `reference` | SHALL | `GET [base]/Procedure?patient=Patient/[id]` |
| `DiagnosticReport` | `patient` | `reference` | SHALL | `GET [base]/DiagnosticReport?patient=Patient/[id]` |
{: .grid .rwd-table}

表中的 `[ig]` 是本指引的網址 `https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig`，`[版本]` 是要查詢的版本。

計算指標時，引擎需要一位病人所有的 Composition、Condition、Observation、Procedure 與 DiagnosticReport，以及 Composition 參照的 Organization。以 `patient` 參數查詢各類資源即可取得，Organization 以 `read` 取得。

## 操作 {#operations}

本指引沒有自訂操作（OperationDefinition），使用 FHIR R4 的標準操作 [`Measure/$evaluate-measure`](http://hl7.org/fhir/R4/measure-operation-evaluate-measure.html)。伺服器必須（SHALL）支援。

### 參數

| 參數 | 必填 | 說明 |
|------|------|------|
| `periodStart` | 是 | 量測期間的起日。最初診斷日期落在期間內的個案才會收錄 |
| `periodEnd` | 是 | 量測期間的訖日 |
| `reportType` | 否 | `summary`（預設，回傳各群體個案數）、`subject-list`（另外回傳各群體的對象清單）或 `subject`（單一病人） |
| `subject` | 否 | 只計算指定的病人，搭配 `reportType=subject` |
{: .grid .rwd-table}

臨床規則函式庫只有一個輸入參數 `Measurement Period`（`Interval<DateTime>`），由 `periodStart` 與 `periodEnd` 提供，不需要其他參數。

### 範例

計算 2025 年診斷個案的大腸癌指標 2：

```
GET [base]/Measure/crc-qi-02/$evaluate-measure?periodStart=2025-01-01&periodEnd=2025-12-31
```

以 Parameters 資源呼叫：

```json
{
  "resourceType": "Parameters",
  "parameter": [
    { "name": "periodStart", "valueDate": "2025-01-01" },
    { "name": "periodEnd", "valueDate": "2025-12-31" },
    { "name": "reportType", "valueCode": "summary" }
  ]
}
```

直接以 `Library/$evaluate` 執行時，量測期間放在 `parameters` 中：`{ "name": "Measurement Period", "valuePeriod": { "start": "2025-01-01T00:00:00+08:00", "end": "2025-12-31T23:59:59.999+08:00" } }`。

回傳的 MeasureReport 範例見[範例](examples.html#measure-reports)，各群體的意義見[一般性說明](guidance-general.html#results)。

### 刻意不做成參數的輸入 {#not-parameters}

- **第五點外院資料**：醫院以資料宣告，每個個案、每項指標一筆[外院資料排除宣告](StructureDefinition-crc-outside-data-exclusion.html)（`code` 為排除的指標，`value` 為第五點 1 或 2 的理由，`focus` 指向個案的原發腫瘤）。FHIR R4 的 `$evaluate-measure` 沒有傳入這類清單的參數，而且參數無法驗證與稽核，所以用資料表示。
- **收錄起始日（2024-01-01）**：收錄資料說明第一點「自 113 年 1 月 1 日起新診斷個案」屬於 115 年指標定義本身，寫在共用函式庫 `TWCancerQICommon` 的 `Collection Start Date`，不由呼叫端提供。若作為參數，同一版 Measure 可能被算出不同結果，MeasureReport 的標準欄位只記錄 Measure 與版本，結果難以重現。
- **生存狀態的死亡代碼**：長表摘錄手冊規定 5.4 生存狀態 `0` 為死亡、`1` 為存活，共用函式庫直接使用，不由呼叫端提供。

### 實作注意事項

- 群體的計數單位是癌症登記個案（Composition），不是病人。伺服器必須依指標定義裡宣告的計數單位（`cqm-populationBasis` Extension）計數。
- 伺服器執行 CQL 時必須能解析 `ColorectalCancerCoreIndicators` 引用的 `TWCRLFCommon` 與 `TWCancerQICommon`（由癌登長表 IG 的套件提供）。include 沒有寫版本，伺服器上請只載入一個版本的癌登長表 IG 套件，見[臨床規則](cql.html#upstream-version)。
- `Measure.library` 沒有指定版本。指標定義與臨床規則函式庫的版本一律相同，部署時應載入同一版。
- 指標 1 與第五點宣告用到值集，執行時需要能取得本指引套件內的值集定義。這些值集的內容都是列舉的 LOINC、SNOMED CT 與自訂代碼，不需要連線到外部術語伺服器展開。原發部位以原始字串比對，不經由值集，見[專門術語](terminologies.html#icd-o-3)。
- 一次評估只能涵蓋單一醫院的資料。指標定義沒有依醫院分組，伺服器存有多家醫院的資料時結果會被加總，見[待確認事項](guidance-ambiguities.html) A-25。
- 量測期間以最初診斷日期的日期比較，不受時區影響。指標 1 的病理報告日期與切除日期一律先轉為臺灣時間（+08:00）再取日期。
