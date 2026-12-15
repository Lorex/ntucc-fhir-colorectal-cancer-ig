{% include disclaimer.md %}

本頁列出本指引定義的 Measure 與 Library。指標的定義與原文對照見[指標定義與原文對照](guidance-indicators.html)，CQL 的說明見 [CQL](cql.html)。

## Measure

| Measure | 指標 | 資料來源 | 群體 |
|---------|------|----------|------|
| [大腸癌指標 1（crc-qi-01）](Measure-crc-qi-01.html) | 惡性息肉（T1）有 A、B、C、D 之一，於病理報告後 12 週內接受治癒性切除的比率 | 醫院自行申報 | 收錄個案、分母、分母排除、分子 |
| [大腸癌指標 2（crc-qi-02）](Measure-crc-qi-02.html) | 病理期別第 I-III 期結腸癌手術病人，淋巴結病理檢查 12 顆以上的比率 | 癌登資料庫 | 收錄個案、分母、分母排除、分子 |
| [大腸癌指標 3（crc-qi-03）](Measure-crc-qi-03.html) | 第 II、III 期（臨床期別為主）直腸癌病人，6 週內開始治療的比率 | 癌登資料庫 | 收錄個案、分母、分母排除、分子 |
{: .grid .rwd-table}

三個 Measure 的共同設定：

| 項目 | 值 | 說明 |
|------|----|------|
| `scoring` | `proportion` | 指標值是分子除以（分母減分母排除） |
| `type` | `process` | 原文的評估面是過程面 |
| `improvementNotation` | `increase` | 原文的指標屬性是正向指標 |
| population basis | `Composition` | 群體的計數單位是癌症登記個案，不是病人。前一版是 `Condition`（原發腫瘤） |
| `library` | `https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerCoreIndicators` | 群體條件所在的 CQL 函式庫 |
| `effectivePeriod` | 起日 2026-04-20 | 115 年指標定義的生效期間，不是資料年度。資料年度由量測期間指定 |
| 遵循的 Profile | [CQM Proportion Measure](http://hl7.org/fhir/uv/cqm/2.0.0/StructureDefinition-cqm-proportionmeasure.html)、CQM CQL Measure | HL7 Quality Measure IG 的 Measure Profiles |
{: .grid .rwd-table}

各群體對應的 CQL 定義：

| Measure | 收錄個案 | 分母 | 分母排除 | 分子 | 補充資料（supplemental data） |
|---------|----------|------|----------|------|------------------------------|
| crc-qi-01 | `Initial Population` | `Denominator 1` | `Denominator 1 Exclusion` | `Numerator 1` | `Outside Data Excluded 1` |
| crc-qi-02 | `Initial Population` | `Denominator 2` | `Denominator 2 Exclusion` | `Numerator 2` | `Outside Data Excluded 2` |
| crc-qi-03 | `Initial Population` | `Denominator 3` | `Denominator 3 Exclusion` | `Numerator 3` | `Outside Data Excluded 3` |
{: .grid .rwd-table}

分母排除的內容：

- 三項指標都包含醫院依收錄資料說明第五點宣告的外院資料排除。
- 指標 2 另外包含不屬於結腸癌適用範圍的特殊組織型態（GIST、NETs、high grade dysplasia）。

補充資料 `Outside Data Excluded n` 單獨列出第五點排除的個案，供稽核使用。指標 2 特殊組織型態的個案數等於 `Denominator 2 Exclusion` 減 `Outside Data Excluded 2`。群體的解讀見[一般指引](guidance-general.html#results)。

## Library

| Library | 類型 | 內容 |
|---------|------|------|
| [大腸癌診療核心測量指標 CQL 函式庫（ColorectalCancerCoreIndicators）](Library-ColorectalCancerCoreIndicators.html) | 邏輯函式庫（logic-library） | 三項指標的收錄個案、分母、分母排除與分子的 CQL 定義，原始檔是 `ig/input/cql/ColorectalCancerCoreIndicators.cql` |
| [ColorectalCancerSupplementaryRules](Library-ColorectalCancerSupplementaryRules.html) | 邏輯函式庫（logic-library） | 生物標記與多專科團隊會議的補充判讀規則，沒有對應的 Measure，見[補充判讀規則函式庫](#supplementary) |
{: .grid .rwd-table}

`ColorectalCancerCoreIndicators` 引用的上游函式庫由 TWCR_LF 發布，不在本指引內：

| Library | Canonical URL | 版本 | 用途 |
|---------|---------------|------|------|
| TWCRLFCommon | `https://ig.fhir.tw/twcrlf/Library/TWCRLFCommon` | 隨相依的 TWCR_LF Package | 從 TWCR_LF 的資源讀回癌症登記長表欄位的原始值 |
| TWCancerQICommon | `https://ig.fhir.tw/twcrlf/Library/TWCancerQICommon` | 隨相依的 TWCR_LF Package | 各癌共通的收錄規則 |
{: .grid .rwd-table}

### 補充判讀規則函式庫 {#supplementary}

| Library | Canonical URL | 版本 | 用途 |
|---------|---------------|------|------|
| [ColorectalCancerSupplementaryRules](Library-ColorectalCancerSupplementaryRules.html) | `https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerSupplementaryRules` | 0.2.0-preview.1 | MMR、RAS、BRAF、HER2、PD-L1 的判讀與多專科團隊會議討論 |
{: .grid .rwd-table}

這個函式庫收錄臨床醫師提供的院內品質指標與判讀規則中，國民健康署核心指標以外的部分。它**沒有對應的 Measure**，每個定義是病人層級的判讀結果，可供院內統計使用。判讀邏輯來自 TW Oncology Core 的共用函式庫 `TWOncoCommon`（由 TW Oncology Core 發布，不在本指引內，版本隨相依的 TW Oncology Core Package）。規則內容見[生物標記判讀規則](guidance-biomarkers.html)與[多專科團隊會議](guidance-mdt.html)，函式庫的說明與測試見 [CQL](cql.html#supplementary)。

## 版本

Measure 與 Library 的版本與本指引的版本一致，目前是 0.2.0-preview.1，兩者一律同步。上游函式庫的 include 不寫版本，理由與注意事項見 [CQL](cql.html#upstream-version)。指標定義依據國民健康署 115 年版。
