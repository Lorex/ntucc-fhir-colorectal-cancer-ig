{% include disclaimer.md %}

本頁說明指標計算服務（支援本指引的 FHIR 伺服器）應具備的功能，供建置服務的資訊人員與廠商使用。表中的 SHALL 表示必須支援，SHOULD 表示建議支援。

## 伺服器能力聲明

- **[大腸癌診療核心測量指標伺服器能力聲明](CapabilityStatement-crc-qi-server.html)**：計算大腸癌指標的伺服器必須（SHALL）提供本指引的 Measure 與 Library，支援 `Measure/$evaluate-measure` 操作，並能讀取與查詢計算所需、符合臺灣癌症登記長表實作指引（癌登長表 IG）的癌症登記長表資料，以及符合本指引 Profiles 的指標 1 資料與第五點外院資料宣告。

## 指標資源

| Resource 類型 | 支援的 Profiles | 互動 | 操作 |
|---------------|-----------------|------|------|
| `Measure` | Quality Measure IG 的比率型指標與 CQL 指標 Profiles | `read`、`search-type`（SHALL） | `$evaluate-measure`（SHALL） |
| `Library` | CRMI 與 Using CQL 兩份 HL7 實作指引的 Library Profiles | `read`、`search-type`（SHALL） | |
| `MeasureReport` | | `read`、`search-type`（SHOULD） | |
{: .grid .rwd-table}

## 計算所需的癌症登記資料

下列資料全部使用癌登長表 IG 的 Profiles，本指引沒有另外定義。

| Resource 類型 | 支援的癌登長表 IG Profiles | 必須支援的互動 |
|---------------|--------------------------|----------------|
| `Composition` | [lf-Composition-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Composition-profile.html) | `read`、`search-type` |
| `Patient` | [lf-Patient-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Patient-profile.html) | `read`、`search-type` |
| `Organization` | [lf-Organization-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Organization-profile.html) | `read`、`search-type` |
| `Condition` | [lf-Condition-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Condition-profile.html)、[lf-DateOfDiaCondition-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-DateOfDiaCondition-profile.html)、[lf-DateOfFirMicroConfirm-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-DateOfFirMicroConfirm-profile.html)、[lf-PrimaryCancer-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PrimaryCancer-profile.html) | `read`、`search-type` |
| `Observation` | [lf-CliStage-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-CliStage-profile.html)、[lf-PathStage-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-PathStage-profile.html)、[lf-RegLymNodesExa-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-RegLymNodesExa-profile.html) | `read`、`search-type` |
| `Procedure` | [lf-FirCouOfTreatment-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-FirCouOfTreatment-profile.html)、[lf-SurProcOfPriSite-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-SurProcOfPriSite-profile.html) | `read`、`search-type` |
{: .grid .rwd-table}

## 指標 1 與第五點所需的資料

下列資源是本指引定義的 Profiles，只有計算指標 1 或宣告第五點外院資料排除時才需要。

| Resource 類型 | 支援的 Profiles | 必須支援的互動 |
|---------------|-----------------|----------------|
| `Condition` | [crc-malignant-polyp-condition](StructureDefinition-crc-malignant-polyp-condition.html) | `read`、`search-type` |
| `DiagnosticReport` | [crc-malignant-polyp-pathology-report](StructureDefinition-crc-malignant-polyp-pathology-report.html) | `read`、`search-type` |
| `Observation` | [crc-colonoscopy-high-risk-feature](StructureDefinition-crc-colonoscopy-high-risk-feature.html)、[crc-pathology-high-risk-feature](StructureDefinition-crc-pathology-high-risk-feature.html)、[crc-outside-data-exclusion](StructureDefinition-crc-outside-data-exclusion.html) | `read`、`search-type` |
| `Procedure` | [crc-curative-resection-procedure](StructureDefinition-crc-curative-resection-procedure.html) | `read`、`search-type` |
{: .grid .rwd-table}

本指引不規範資料的寫入方式。各資源使用的查詢參數與 `$evaluate-measure` 的用法見[查詢參數與操作定義](searchparameters-and-operations.html)。

不架設 FHIR 伺服器、直接以 CQL 引擎計算的系統不受這份能力聲明約束，做法見[臨床規則](cql.html#other-engines)。
