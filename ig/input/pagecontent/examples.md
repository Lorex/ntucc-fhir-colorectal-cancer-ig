{% include disclaimer.md %}

本頁列出本指引的範例。所有範例與測試資料都是**完全合成**的資料，病人、身分識別碼、病歷號與日期都是虛構的，不代表任何真實個案，也不代表任何醫院的實際表現，不可用於臨床或申報。

## 癌症登記個案 {#cases}

六個合成的大腸癌癌症登記長表個案，每個個案是一份完整的 TWCR_LF 文件 Bundle（`meta.profile` 為 TWCR_LF 的 [lf-Bundle-profile](https://ig.fhir.tw/twcrlf/StructureDefinition-lf-Bundle-profile.html)），Bundle 內的每個資源都宣告 TWCR_LF 的 Profile。本指引沒有另外定義癌症登記個案的 Profile。

| 範例 | 原發部位 | 期別 | 重點欄位 | 個案分類 | 指標 2 | 指標 3 |
|------|----------|------|----------|----------|--------|--------|
| [個案 A](Bundle-crc-case-colon-iii-15-nodes.html) | 乙狀結腸 | 病理 3B | 手術方式 30，淋巴結 15 顆 | 1 | 分母、分子 | 不在分母 |
| [個案 B](Bundle-crc-case-colon-ii-8-nodes.html) | 升結腸 | 病理 2A | 手術方式 40，淋巴結 8 顆 | 1 | 分母，未達分子 | 不在分母 |
| [個案 C](Bundle-crc-case-rectum-ii-28-days.html) | 直腸 | 臨床 2A | 確診後第 28 天開始治療 | 1 | 不在分母 | 分母、分子 |
| [個案 D](Bundle-crc-case-rectum-iii-60-days.html) | 直腸 | 臨床 3B | 確診後第 60 天開始治療 | 1 | 不在分母 | 分母，未達分子 |
| [個案 E](Bundle-crc-case-polyp-t1.html) | 乙狀結腸 | 病理 T1 | 大腸鏡息肉切除（手術方式 27），切緣有殘存癌細胞 | 1 | 不在分母 | 不在分母 |
| [個案 F](Bundle-crc-case-class-3.html) | 乙狀結腸 | 病理 2A | 他院診斷與治療後因復發到申報醫院就診 | 3 | 不收錄 | 不收錄 |
{: .grid .rwd-table}

各個案示範的情形：

- **個案 A、C**：符合所有分母條件，也符合分子條件。
- **個案 B**：符合指標 2 的分母條件，但淋巴結檢查不到 12 顆，留在分母而不在分子。
- **個案 D**：符合指標 3 的分母條件，但超過 42 天才開始治療，留在分母而不在分子。
- **個案 E**：通過共通收錄規則。手術方式小於 30，不在指標 2 的分母。癌登欄位顯示它可能是指標 1 的對象（病理 T 為 1，手術邊緣有殘存的侵襲性癌細胞），會被輔助函式 `Registry Candidate Malignant Polyps` 找出來。它是否進入指標 1 的分母，取決於醫院另外提供的臨床事實，見下一節。
- **個案 F**：個案分類為 3，不是 class 1 或 2，共通收錄規則就不收錄，不屬於任何群體。

關於這些範例：

- 範例由 `ig/tools/examples/build-examples.js` 產生，以 TWCR_LF Package 裡的完整範例為底稿，把病人、醫院、摘錄者與指標用到的欄位改寫成各個案的合成值。與指標無關的欄位沿用底稿的值，沒有臨床意義。
- 申報醫院的醫事機構代碼使用 `0401020013`（國立臺灣大學醫學院附設醫院癌醫中心分院），因為 TWCR_LF 的 Profile 要求代碼必須在 TW Core IG 的醫事機構代碼值集內。範例個案為合成資料，與該機構的實際病人無關。
- 各個案落在哪個群體，由 `ig/tools/cql-test/tests/examples.test.js` 實際執行 CQL 驗證，預期結果依指標原文手寫。

## 指標 1 的臨床事實 {#polyp}

指標 1 是醫院自行申報的指標，需要的事實不在癌症登記長表內。下列範例示範這些事實如何連到個案 E 的原發腫瘤：惡性息肉，大腸鏡未完全切除（條件 A）且切緣陽性（條件 B），病理報告後第 84 天完成治癒性切除，符合指標 1 的分母與分子條件。

| 資源 | 範例 | Profile |
|------|------|---------|
| 病人 | [crc-patient-polyp](Patient-crc-patient-polyp.html) | TWCR_LF lf-Patient-profile |
| 原發腫瘤（惡性息肉） | [crc-malignant-polyp](Condition-crc-malignant-polyp.html) | TWCR_LF lf-PrimaryCancer-profile 與本指引的[惡性息肉](StructureDefinition-crc-malignant-polyp-condition.html) |
| 條件 A | [crc-polyp-feature-a](Observation-crc-polyp-feature-a.html) | [大腸鏡高風險特徵](StructureDefinition-crc-colonoscopy-high-risk-feature.html) |
| 條件 B | [crc-polyp-feature-b](Observation-crc-polyp-feature-b.html) | [病理高風險特徵](StructureDefinition-crc-pathology-high-risk-feature.html) |
| 病理報告 | [crc-polyp-pathology-report](DiagnosticReport-crc-polyp-pathology-report.html) | [惡性息肉病理報告](StructureDefinition-crc-malignant-polyp-pathology-report.html) |
| 治癒性切除 | [crc-curative-resection](Procedure-crc-curative-resection.html) | [治癒性切除](StructureDefinition-crc-curative-resection-procedure.html) |
{: .grid .rwd-table}

## 第五點外院資料排除宣告 {#outside-data}

| 範例 | 說明 |
|------|------|
| [crc-outside-data-colon-qi02](Observation-crc-outside-data-colon-qi02.html) | 醫院宣告個案 E 的惡性息肉依第五點自指標 1 排除（代碼 `excluded-qi01`），理由是後續切除在外院完成且紀錄無法取得。`focus` 指向原發腫瘤 [crc-malignant-polyp](Condition-crc-malignant-polyp.html) |
{: .grid .rwd-table}

## 生物標記 {#biomarkers}

生物標記的判讀規則見[生物標記判讀規則](guidance-biomarkers.html)，資料以 TW Oncology Core 的腫瘤標記 Observation 與基因變異 Observation 表示。

MMR 有兩組範例，各是一位合成病人的四個錯配修復蛋白，每個蛋白一筆 Observation。dMMR 組的病人是個案 E（[crc-patient-polyp](Patient-crc-patient-polyp.html)），pMMR 組的病人是個案 A（[crc-patient-colon](Patient-crc-patient-colon.html)）。

| 組別 | MLH1 | PMS2 | MSH2 | MSH6 | 判讀 |
|------|------|------|------|------|------|
| dMMR 組 | [crc-mmr-dmmr-mlh1](Observation-crc-mmr-dmmr-mlh1.html) | [crc-mmr-dmmr-pms2](Observation-crc-mmr-dmmr-pms2.html) | [crc-mmr-dmmr-msh2](Observation-crc-mmr-dmmr-msh2.html) | [crc-mmr-dmmr-msh6](Observation-crc-mmr-dmmr-msh6.html) | MLH1 與 PMS2 表現缺失，判讀為 `dMMR` |
| pMMR 組 | [crc-mmr-pmmr-mlh1](Observation-crc-mmr-pmmr-mlh1.html) | [crc-mmr-pmmr-pms2](Observation-crc-mmr-pmmr-pms2.html) | [crc-mmr-pmmr-msh2](Observation-crc-mmr-pmmr-msh2.html) | [crc-mmr-pmmr-msh6](Observation-crc-mmr-pmmr-msh6.html) | 四個蛋白都表現正常，判讀為 `pMMR` |
{: .grid .rwd-table}

其他生物標記的範例，病人都是個案 E：

| 生物標記 | 範例 | 內容 | 判讀結果 |
|----------|------|------|----------|
| RAS | [crc-kras-mutated](Observation-crc-kras-mutated.html)、[crc-nras-wild-type](Observation-crc-nras-wild-type.html) | KRAS 偵測到變異，NRAS 沒有偵測到變異 | `RAS Status` 為 `mutated` |
| BRAF | [crc-braf-wild-type](Observation-crc-braf-wild-type.html) | BRAF 沒有偵測到變異 | `BRAF Status` 為 `wild-type` |
| HER2 | [crc-her2-ihc-2plus](Observation-crc-her2-ihc-2plus.html)、[crc-her2-fish-negative](Observation-crc-her2-fish-negative.html) | IHC 2+，FISH 為 Negative | `HER2 Status` 為 `negative` |
| PD-L1 | [crc-pdl1-cps-15](Observation-crc-pdl1-cps-15.html) | CPS 15 | `PD-L1 CPS Value` 為 15 |
{: .grid .rwd-table}

## 多專科團隊會議 {#mdt}

| 範例 | 說明 |
|------|------|
| [crc-mdt-note](Composition-crc-mdt-note.html) | 個案 E 的病人的大腸直腸癌團隊討論紀錄，以 TW Oncology Core 的多專科團隊討論紀錄表示。判定規則見[多專科團隊會議](guidance-mdt.html) |
{: .grid .rwd-table}

## 指標結果 {#measure-reports}

以全部合成測試個案計算的摘要（`type` 為 `summary`）MeasureReport，量測期間為 2025-01-01 到 2025-12-31，示範輸出格式。CQL 執行測試必須重現其各群體的個案數與 `measureScore`（分子除以分母減分母排除）。這些數字只反映合成資料，不代表任何醫院的實際表現。

| 指標 | 摘要報告 |
|------|----------|
| crc-qi-01 | [synthetic-summary-crc-qi-01](MeasureReport-synthetic-summary-crc-qi-01.html) |
| crc-qi-02 | [synthetic-summary-crc-qi-02](MeasureReport-synthetic-summary-crc-qi-02.html) |
| crc-qi-03 | [synthetic-summary-crc-qi-03](MeasureReport-synthetic-summary-crc-qi-03.html) |
{: .grid .rwd-table}

## 測試個案

除了本頁的範例，原始碼的 `tests/fixtures/synthetic-cases.json` 收錄涵蓋每條規則邊界值的合成個案，例如：

- 淋巴結 11、12、90、95 顆
- 手術方式 27、30、90、99
- 第 42 天與第 43 天開始治療
- 病理報告後第 0、84、85 天切除，以及報告前一天切除
- 闌尾 C18.1、帶小數點的部位碼、GIST 與 NET、跨院治療、個案分類 0、2、3
- 不存在的日期（20250231）
- 院內重複個案與治療前已死亡的各種情形

每個個案的預期值都依原文手寫，不從任何一份實作的輸出複製。測試時這些個案會轉成本版的資料形狀（一個個案一份 TWCR_LF Composition），見 [CQL](cql.html#test-coverage)。測試個案只包含指標會讀取的資源，不是完整的 TWCR_LF 文件，所以不放在本頁。
