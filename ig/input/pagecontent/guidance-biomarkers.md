{% include disclaimer.md %}

本頁說明大腸癌常用生物標記的判讀規則與資料的表示方式，包含錯配修復（MMR）、RAS、BRAF、第二型人類表皮生長因子受體（HER2）與程式性細胞死亡配體 1（PD-L1）。臨床醫師可以用本頁核對判讀規則，資訊人員可以用本頁了解檢驗結果要怎麼提供。這些規則來自臨床醫師提供的院內品質指標與判讀規則，**不是**國民健康署「癌症診療核心測量指標」的內容，也不屬於本指引三項指標的任何群體。

規則寫在臨床規則函式庫 [ColorectalCancerSupplementaryRules](Library-ColorectalCancerSupplementaryRules.html)，判讀規則由臺灣腫瘤基礎實作指引（腫瘤基礎 IG）的共用函式庫 `TWOncoCommon` 提供，本指引的函式庫只決定取用範圍。函式庫的說明與測試見[臨床規則](cql.html#supplementary)。

## 總覽

| 生物標記 | 臨床規則的定義 | 回傳值 | 資料的表示方式（腫瘤基礎 IG 的 Profile 與代碼） |
|----------|----------|--------|-------------------------------------------|
| MMR | `MMR Status` | `dMMR`、`pMMR`、null | [腫瘤標記 Observation](https://ig.fhir.tw/oncology-base/StructureDefinition-Observation-tumor-marker-twonco.html)，四個蛋白各一筆 |
| RAS | `RAS Status` | `mutated`、`wild-type`、null | [基因變異 Observation](https://ig.fhir.tw/oncology-base/StructureDefinition-Observation-genomic-variant-twonco.html)，KRAS 與 NRAS 各一筆 |
| BRAF | `BRAF Status` | `mutated`、`wild-type`、null | 基因變異 Observation |
| HER2 | `HER2 Status` | `positive`、`negative`、`equivocal`、null | 腫瘤標記 Observation，IHC 分數取自腫瘤基礎 IG 的 `ihc-score` 代碼系統 |
| PD-L1 | `PD-L1 CPS`、`PD-L1 CPS Value` | Quantity、數值 | 腫瘤標記 Observation，代碼為腫瘤基礎 IG `oncology-biomarker-code` 代碼系統的 `PDL1-CPS` |
{: .grid .rwd-table}

共通的規則：

- 只取病人**已完成**的檢驗結果。初步報告、已取消與登錄錯誤的結果不算。
- 回傳 null 表示資料不足以判讀，**不代表陰性**，也不代表沒有做檢驗。
- 判讀以**病人**為單位，沒有限定到某一個原發腫瘤，見[範圍的限制](#per-patient)。

## MMR（錯配修復） {#mmr}

以免疫組織化學染色（IHC）檢測四個錯配修復蛋白：

| 蛋白 | `Observation.code`（LOINC） |
|------|-----------------------------|
| MLH1 | 81691-8 |
| MSH2 | 81692-6 |
| MSH6 | 81693-4 |
| PMS2 | 81694-2 |
{: .grid .rwd-table}

每個蛋白一筆 Observation，值為 SNOMED CT `52101004`（Present，表現正常）或 `2667000`（Absent，表現缺失）。報告寫 Loss 時記為 Absent。

`MMR Status` 的判讀：

| 回傳值 | 條件 |
|--------|------|
| `dMMR` | 四個蛋白中**任一**筆結果為 Absent |
| `pMMR` | 至少有一筆結果，而且沒有任何一筆 Absent |
| null | 四個蛋白都沒有結果 |
{: .grid .rwd-table}

四個蛋白沒有全部檢測、且已檢測的都沒有缺失時，目前回傳 `pMMR`，這一點待確認，見[待確認事項](guidance-ambiguities.html#physician-questions) Q15。

## RAS {#ras}

檢測 KRAS（HGNC:6407）與 NRAS（HGNC:7989）。`RAS Status` 的判讀：

| 回傳值 | 條件 |
|--------|------|
| `mutated` | KRAS 或 NRAS **任一**偵測到變異 |
| `wild-type` | KRAS 與 NRAS **都有檢測**，而且都沒有偵測到變異 |
| null | 其他情形，例如只檢測 KRAS 而且沒有變異，或結果無法判定 |
{: .grid .rwd-table}

只檢測 KRAS 且沒有變異時回傳 null，這一點待確認（Q15）。

表示方式：腫瘤基礎 IG 的基因變異 Observation，一個基因一筆。

| 項目 | 資料位置 | 內容 |
|------|-----------|------|
| 檢驗項目 | `Observation.code` | LOINC 69548-6（Genetic variant assessment） |
| 基因 | `Observation.component`，代碼為 LOINC 48018-6（Gene studied） | HGNC 代碼，例如 KRAS 為 `HGNC:6407` |
| 結果 | `Observation.valueCodeableConcept` | LOINC 答案 LA9633-4（Present）、LA9634-2（Absent）或 LA11884-6（Indeterminate） |
{: .grid .rwd-table}

## BRAF {#braf}

檢測 BRAF（HGNC:1097）。`BRAF Status` 的判讀：

| 回傳值 | 條件 |
|--------|------|
| `mutated` | BRAF 偵測到變異 |
| `wild-type` | 有檢測，而且沒有偵測到變異 |
| null | 其他情形，例如沒有檢測或結果無法判定 |
{: .grid .rwd-table}

表示方式與 RAS 相同。

## HER2 {#her2}

`HER2 Status` 先看免疫組織化學染色（IHC，LOINC 18474-7）的分數，分數為 2+ 時再看螢光原位雜交（FISH，LOINC 31150-6）的結果：

| 回傳值 | 條件 |
|--------|------|
| `positive` | IHC 3+，或 IHC 2+ 而且 FISH 為 Positive |
| `negative` | IHC 0 或 1+，或 IHC 2+ 而且 FISH 為 Negative |
| `equivocal` | IHC 2+ 而且沒有 FISH 結果 |
| null | 沒有 IHC 分數 |
{: .grid .rwd-table}

- IHC 分數以腫瘤基礎 IG 的 `ihc-score` 代碼系統表示，代碼為 `0`、`1+`、`2+`、`3+`。
- FISH 的結果為 SNOMED CT `10828004`（Positive）或 `260385009`（Negative）。
- IHC 與 FISH 各自有多筆結果時，取日期最晚的一筆。這一點待確認（Q14）。

## PD-L1 {#pd-l1}

- `PD-L1 CPS` 取綜合陽性分數（Combined Positive Score，CPS）有數值的最新一筆，回傳 Quantity，保留 comparator。`PD-L1 CPS Value` 是它的數值部分。報告為「小於 1」這類結果時，要一併看 `PD-L1 CPS` 的 comparator。
- 只取值，不判讀。本指引不設判定門檻，也不記錄抗體株，待確認（Q10）。
- 表示方式：`Observation.code` 為腫瘤基礎 IG `oncology-biomarker-code` 代碼系統的 `PDL1-CPS`，數值放在 `valueQuantity`。CPS 沒有合適的國際標準代碼，所以使用腫瘤基礎 IG 的自訂代碼。

## 範圍的限制 {#per-patient}

判讀以病人為單位：函式庫取病人所有已完成的檢驗結果，**沒有限定到某一個原發腫瘤**。同一位病人有兩個原發腫瘤而且各自做過檢驗時，兩個腫瘤的結果會混在一起判讀。需要區分時，要改用 `TWOncoCommon` 的 `About Condition` 函式，以 `Observation.focus` 限定腫瘤。這個限制也列在[待確認事項](guidance-ambiguities.html#per-patient)。

## 範例

下列範例都是合成資料。

| 生物標記 | 範例 | 判讀結果 |
|----------|------|----------|
| MMR | dMMR 與 pMMR 各一組，見[範例](examples.html#biomarkers) | `dMMR`、`pMMR` |
| RAS | [crc-kras-mutated](Observation-crc-kras-mutated.html)、[crc-nras-wild-type](Observation-crc-nras-wild-type.html) | `mutated` |
| BRAF | [crc-braf-wild-type](Observation-crc-braf-wild-type.html) | `wild-type` |
| HER2 | [crc-her2-ihc-2plus](Observation-crc-her2-ihc-2plus.html)、[crc-her2-fish-negative](Observation-crc-her2-fish-negative.html) | `negative` |
| PD-L1 | [crc-pdl1-cps-15](Observation-crc-pdl1-cps-15.html) | CPS 15 |
{: .grid .rwd-table}

## 與核心指標的關係

這些規則不影響指標 1、2、3 的計算，也沒有對應的指標定義（Measure）。它們與國民健康署核心指標分開管理：核心指標的定義以國民健康署公告為準，本頁的規則是院內品質管理的補充，各定義可供院內統計使用。
