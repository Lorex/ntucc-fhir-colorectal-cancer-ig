{% include disclaimer.md %}

本頁列出三項大腸癌指標的定義、每個條件對應的臨床規則、115 年的修訂重點，以及與國民健康署原文的核對結果。臨床醫師與癌登人員可以用本頁核對每一項指標的分母與分子是否符合原文，資訊人員可以用本頁查出每個條件讀取哪些資料。

來源：「115 年癌症診療核心測量指標」貳、三、大腸癌診療，以及「附件2_大腸癌診療公告指標」（115/06/18 修訂）。下面各表的 criterion_id 是每一條規則的編號，可以在原始碼的 `mappings/crc-core-indicator-criteria.csv`、CQL 與 Python 參考實作中找到同一個編號。各表「CQL」欄是臨床規則裡對應的定義名稱。共通收錄規則見[個案組成與收錄規則](guidance-case-assembly.html)。

## 總覽

| 指標 | 指標定義 | 分母 | 分子 | 資料來源 |
|------|---------|------|------|----------|
| 指標 1 | [crc-qi-01](Measure-crc-qi-01.html) | 惡性息肉（T1）且有條件 A、B、C、D 之一 | 病理報告後 12 週內接受治癒性切除 | 醫院自行申報 |
| 指標 2 | [crc-qi-02](Measure-crc-qi-02.html) | 病理期別第 I-III 期結腸癌，申報醫院原發部位手術方式 30 到 90 | 區域淋巴結檢查數目 12 到 90 | 癌登資料庫 |
| 指標 3 | [crc-qi-03](Measure-crc-qi-03.html) | 臨床期別第 II、III 期直腸癌，僅納入 class 1 | 首次療程開始日期減首次顯微鏡檢證實日期不超過 42 天 | 癌登資料庫 |
{: .grid .rwd-table}

## 適用範圍說明（115 年新增） {#scope-note}

附件 2 在三項指標之前新增一段說明：

1. 適用範圍：結腸癌（Colon）的 ICD-O-3 編碼為 C18.0 到 C18.9，**不包含 Appendix C18.1**，也不包含下列特殊組織型態（編碼 988）。
2. 特殊組織型態若為以下類型，各癌症部位特定因子（SSF）欄位應編碼為 988：胃腸道基質瘤 GIST（M-8935 到 8936）、神經內分泌腫瘤 NETs（M-8153、8240 到 8242、8246、8249）、High grade dysplasia（Severe dysplasia）。
3. SSF9 為同步結直腸癌的 SSF 欄位序號，結腸癌的 SSF9 欄位留空，應編碼為 988（不適用）。

## 指標 1：惡性息肉 12 週內治癒性切除 {#qi-01}

這項指標檢視：切除的息肉裡發現早期癌（T1）而且有高風險發現（條件 A 到 D 之一）的病人，是否在病理報告後 12 週內接受治癒性切除。原文的定義如下。

| 項目 | 內容 |
|------|------|
| 指標屬性 | 評估面：過程面。品質面：及時性（IOM）。正向指標。證據等級 1+（SIGN） |
| 指標名稱 | malignant polyp（T1 cancer）若有下列 A、B、C、D 之一，於病理報告後 12 週內接受治癒性切除（curative resection）的比率 |
| 條件 | A. 大腸鏡檢報告指出息肉未完全被切除。B. 手術切除外緣之癌細胞呈陽性。C. 癌細胞已侵犯淋巴或靜脈組織。D. 病理顯示為第 3 級或屬分化不全之癌細胞（112 年修正） |
| 分母 | malignant polyp 病人，病理報告有 A、B、C、D 之一記錄的人數 |
| 分子 | 分母中，於病理報告後 12 週內接受治癒性切除的人數 |
| 資料來源 | 癌症登記資料庫：首次顯微鏡檢證實日期、首次手術日、原發部位最確切手術切除日、分級/分化、原發部位手術邊緣。癌登資料指標分母僅能提供條件 B/D，條件 A/C 無法由現行癌登資料庫取得 |
| 癌登資料選用欄位 | 醫院自行申報 |
| 備註 | malignant polyp 指含 T1 adenocarcinoma 的 polyp，**Tis 不算在內** |
{: .grid .rwd-table}

| criterion_id | 資料如何表示 | CQL |
|--------------|------------------|-----|
| D1-POLYP | 個案的原發腫瘤（[惡性息肉 Profile](StructureDefinition-crc-malignant-polyp-condition.html)，繼承癌登長表 IG 的原發腫瘤 Profile）的 `code` 含 `malignant-polyp-t1`，且 `verificationStatus` 為 confirmed | `Is Malignant Polyp` |
| D1-FEATURE | 至少一筆 **focus 指向該原發腫瘤**的發現：條件 A 為[大腸鏡高風險特徵](StructureDefinition-crc-colonoscopy-high-risk-feature.html)且 `valueBoolean` 為 true。條件 B、C、D 為[病理高風險特徵](StructureDefinition-crc-pathology-high-risk-feature.html)，分別以 LOINC 85290-5 答 LA27251-0（切緣有癌細胞）、59544-7 答 LA13328-2（有淋巴血管侵犯）、33732-9 答 SNOMED CT 1155704001（G3） | `Has High Risk Feature` |
| D1-REPORT | 該原發腫瘤 `Condition.evidence.detail` 所指、已定稿的[病理報告](StructureDefinition-crc-malignant-polyp-pathology-report.html)（報告類型 LOINC 11529-5），取最早的 `issued` 日期 | `Pathology Report Date` |
| N1-RESECT | **reasonReference 指向該原發腫瘤**、狀態為 completed 的[治癒性切除](StructureDefinition-crc-curative-resection-procedure.html)，日期落在病理報告日起 0 到 84 天（含） | `Resected Within 12 Weeks` |
{: .grid .rwd-table}

指標 1 的每一筆資料都必須連到**同一個個案的原發腫瘤**：病人其他腫瘤的高風險條件、報告或手術不會被算進來。個案應恰有一筆原發腫瘤，否則指標 1 的資料無法歸屬到這個個案。指標 1 雖然是醫院自行申報，共通收錄規則（class 1、2，113 年起新診斷等）仍然適用，所以個案仍然要有完整的癌症登記資料。

病理報告日期與切除日期一律先轉為臺灣時間（+08:00）再取日期，伺服器把時間轉成世界協調時間（UTC）儲存時不會讓日期差一天。

### 補充操作型定義 {#qi-01-operational}

國民健康署原文沒有寫明條件 A 到 D 在院內資料中對應哪些欄位。下表整理臨床醫師提供的院內品質指標與判讀規則中，與指標 1 對應的病理報告欄位，以及本指引的表示方式。這份定義是原文的**補充**，不取代原文。

| 條件 | 臨床來源的欄位 | 本指引的表示方式 | 癌登可輔助欄位 | 備註 |
|------|----------------|----------------|----------------|------|
| 惡性息肉（T1） | 病理報告的浸潤深度（Deep of invasion） | 原發腫瘤 `code` 為自訂代碼 `malignant-polyp-t1` | 病理 T（3.10）以 1 開頭 | 浸潤深度只用來協助判定 T1，不是高風險條件。Tis 不算 |
| A 息肉未完全切除 | 大腸鏡檢報告 | [大腸鏡高風險特徵](StructureDefinition-crc-colonoscopy-high-risk-feature.html)：自訂代碼 `criterion-a-polyp-incompletely-excised` 加 `valueBoolean` | 無 | 原文說明癌登資料庫無法取得條件 A |
| B 切除外緣陽性 | 病理報告的深部黏膜下切緣狀態，含蒂部（Deep submucosal margins status, including stalk） | [病理高風險特徵](StructureDefinition-crc-pathology-high-risk-feature.html)：LOINC 85290-5，答案 LA27251-0 | 原發部位手術邊緣（4.1.5）為 1、2、3、4、A、B | |
| C 侵犯淋巴或靜脈 | 病理報告的血管淋巴侵犯（Angiolymphatic invasion） | 病理高風險特徵：LOINC 59544-7，答案 LA13328-2 | 淋巴管或血管侵犯（2.13.2）為 1 | 原文說明癌登資料庫無法取得條件 C，長表欄位能否使用待確認 |
| D 第 3 級或分化不全 | 病理報告的組織學分級（Histological grade） | 病理高風險特徵：LOINC 33732-9，答案 SNOMED CT 1155704001（G3） | 病理分級分化（2.10.2）為 3、C、D | G4（未分化）是否計入待確認，見[待確認事項](guidance-ambiguities.html) A-18 |
| 治癒性切除 | 手術紀錄 | [治癒性切除](StructureDefinition-crc-curative-resection-procedure.html)：自訂代碼 `curative-resection` | 無 | 哪些術式屬於治癒性切除由醫院判定 |
{: .grid .rwd-table}

「癌登可輔助欄位」寫成臨床規則的輔助函式：`Registry Suggests T1`、`Registry Suggests Criterion B`、`Registry Suggests Criterion C`、`Registry Suggests Criterion D`，以及把它們組合起來的 `Registry Candidate Malignant Polyps`（收錄個案中病理 T 以 1 開頭，且 B、C、D 任一成立）。這些函式**不屬於指標的任何群體**，不影響指標 1 的結果，用途是協助醫院從癌症登記資料找出可能符合分母的個案，再回頭補登資料或核對。分母仍然以醫院自行申報的資料為準。

## 指標 2：第 I-III 期結腸癌淋巴結檢查 12 顆以上 {#qi-02}

這項指標檢視結腸癌手術是否檢查了足夠數量的淋巴結：病理期別第 I 到 III 期、接受切除手術的結腸癌病人中，淋巴結病理檢查達 12 顆以上的比率。原文的定義如下。

| 項目 | 內容 |
|------|------|
| 指標屬性 | 評估面：過程面。品質面：有效性（IOM）。正向指標。證據等級 2+（SIGN） |
| 指標名稱 | 病理期別第 I-III 期結腸癌（Colon Ca）手術病人，淋巴結病理檢查 12 顆以上的比率 |
| 分母 | 第 I-III 期結腸癌手術的人數。排除 Polyp 或 wide excision 之病人 |
| 分子 | 分母中，淋巴結病理檢查 12 顆以上的人數 |
| 資料來源 | 癌登資料庫 |
{: .grid .rwd-table}

| criterion_id | 癌登欄位條件 | CQL |
|--------------|--------------|-----|
| D2-SITE | 部位＝Colon (C18)，但排除 Appendix (C18.1) | `Is Colon Excluding Appendix` |
| D2-SURG | 申報醫院原發部位手術方式(4.1.4)＝30~90 | `Has Resection Surgery 30 To 90` |
| D2-PSTAGE | 病理期別組合(3.13)＝I~III 期 | `Is Pathological Stage I To III` |
| X2-POLYP | 排除 Polyp 或 wide excision（4.1.4 < 30） | 與 D2-SURG 互斥，由 D2-SURG 實現 |
| X2-HIST | 特殊組織型態（GIST、NETs、high grade dysplasia）不屬結腸癌適用範圍 | `Denominator 2 Exclusion`：組織型態為 8935、8936、8153、8240、8241、8242、8246、8249，或性態碼為 2 |
| N2-LN12 | 區域淋巴結檢查數目(2.14)＝12~90 | `Numerator 2` |
{: .grid .rwd-table}

**提醒：三碼的手術方式代碼。** 台灣癌症登記長表摘錄手冊民國 114 年版把原發部位手術方式改為三碼，指標文件的條件仍是兩碼的 30~90。以三碼登錄的個案，臨床規則會先依癌登長表 IG 的代碼對應表把三碼轉成兩碼，再判定 D2-SURG，以兩碼登錄的個案結果不變。這份對應表是本系列比對摘錄手冊兩個版本整理的，尚未經主管機關確認，見[待確認事項](guidance-ambiguities.html#surgery-three-digit) A-27。

MeasureReport 的分母個案數包含分母排除，與國民健康署「分母」比較時請用分母減分母排除（`measureScore` 已依此計算）。特殊組織型態的個案數等於 `Denominator 2 Exclusion` 減 `Outside Data Excluded 2`，見[待確認事項](guidance-ambiguities.html) A-11。

## 指標 3：第 II、III 期直腸癌 6 週內開始治療 {#qi-03}

這項指標檢視直腸癌病人確診後是否及時開始治療：臨床期別第 II、III 期的直腸癌病人中，首次顯微鏡檢證實後 6 週（42 天）內開始首次療程的比率。原文的名稱寫「手術或放療或 CCRT」，CCRT 是同步化學放射治療。原文的定義如下。

| 項目 | 內容 |
|------|------|
| 指標屬性 | 評估面：過程面。品質面：及時性（IOM）。正向指標。證據等級 2+（SIGN） |
| 指標名稱 | 第 II、III 期（臨床期別為主）直腸癌（Rectum Ca）病人，6 週內開始治療（手術或放療或 CCRT）的比率 |
| 分母 | 第 II、III 期（臨床期別為主）直腸癌的人數（僅納入 class 1） |
| 分子 | 分母中，6 週內開始治療的人數 |
| 資料來源 | 癌症登記資料庫：臨床期別組合、最初診斷日期、首次顯微鏡檢證實日期、首次手術日、原發部最確切手術切除日、申報醫院化學治療開始日期、放射治療開始日期 |
| 備註 | 限制診斷與治療同一醫院病人。參考 RAND 2000、SSAT 2000 |
{: .grid .rwd-table}

| criterion_id | 癌登欄位條件 | CQL |
|--------------|--------------|-----|
| D3-SITE | 部位 C19-20（Rectosigmoid junction & Rectum） | `Is Rectosigmoid Or Rectum` |
| D3-CLASS | 僅納入 class＝1 | `Denominator 3` |
| D3-CSTAGE | 臨床期別組合(3.7)＝2、3 | `Is Clinical Stage II To III` |
| N3-42D | 首次療程開始日期(4.1) 減首次顯微鏡檢證實日期(2.12) ≦ 42 天 | `Days From Confirmation To First Course`、`Numerator 3` |
{: .grid .rwd-table}

指標 3 僅納入 class 1，比共通收錄規則的 class 1、2 更窄。

## 三項指標共通：第五點外院資料

醫院以[外院資料排除宣告](StructureDefinition-crc-outside-data-exclusion.html)宣告的個案，列為該指標的分母排除（`Denominator 1 Exclusion`、`Denominator 2 Exclusion`、`Denominator 3 Exclusion`，指標 2 與特殊組織型態合併），並以補充資料 `Outside Data Excluded 1`、`Outside Data Excluded 2`、`Outside Data Excluded 3` 列出，規則見[個案組成與收錄規則](guidance-case-assembly.html#outside-data)。

## 期別

說明檔第七點：涉及手術處置、病理報告資訊的指標，除非個別指標另有規定，否則期別指病理分期。指標 2 用病理期別組合，指標 3 明文寫「臨床期別為主」，因此用臨床期別組合。

## 值的判讀 {#values}

- **期別**：以期別組合值的**第一碼**判斷（`1`、`1A` 屬於 I 期，`3C` 屬於 III 期）。`0`、`888`、`999` 不屬 I 到 III 期。
- **部位**：以長表原始值比對，不含小數點（`C187`）。FHIR 資料中的 ICD-O-3 部位碼是 `C18.7`，共用函式庫讀回時會去掉小數點。
- **日期**：只接受實際存在的 `YYYYMMDD`。`00000000`、`99999999`、月或日不詳、或不存在的日期（例如 `20250231`）一律視為無日期，不計入分子。
- **數值欄位**（區域淋巴結檢查數目、手術方式）：只接受純數字，值域以閉區間比較。手術方式必須是兩碼的數字，三碼代碼先轉成兩碼再比較（見上方指標 2 的提醒）。

欄位序號與 Profile 元素的對照見[臨床規則的欄位對照表](cql.html#fields)。

## 115 年修訂重點 {#revision-115}

來源：「115年癌症診療核心測量指標 修訂對照表」（115/04/20）與「附件1_大腸癌公告指標修訂對照表」（115/06/18 修訂）。

### 大腸癌

| 編號 | 修訂 | 出處 | 對本指引的影響 |
|------|------|------|----------------|
| 說明（新增） | 新增結腸癌適用範圍：C18.0 到 C18.9，不含 Appendix C18.1。GIST、NETs、high grade dysplasia 的 SSF 欄位編碼 988。結腸癌 SSF9 編碼 988 | 附件 1 | D2-SITE 排除 C18.1，新增 X2-HIST |
| 2 | 分母條件「部位＝Colon (C18)」改為「部位＝Colon (C18)，但排除 Appendix (C18.1)」 | 附件 1 | D2-SITE |
| 1 | 資料來源文字改為「癌登資料指標分母僅能提供條件 B/D」，參考文獻拼字修正（neoplastic） | 修訂對照表 | 文字，不影響計算 |
| 3 | 分子「≦42」補上單位「天」 | 修訂對照表 | 文字，不影響計算 |
{: .grid .rwd-table}

### 全體共通

- 封面由「強制申報之 59 項指標」改為「60 項指標」。
- 說明檔第五點刪除案例 2。對大腸癌沒有影響。

## 與國健署 115 年原文核對結果 {#hpa-check}

本指引把三項指標與共通收錄規則的每一條，與國民健康署公告的原文逐條核對。核對的對象是公告頁的主文件「115年癌症診療核心測量指標.pdf」（第 i、ii 頁與第 8 到 10 頁）、「修訂對照表」，以及大腸癌附件 1、附件 2。

### 與原文一致的項目

| 項目 | 原文 | 本指引 |
|------|------|--------|
| 收錄對象 | 自 113 年 1 月 1 日起新診斷個案 | 最初診斷日期不早於 2024-01-01 |
| 個案分類 | 選取 class 1、2 | 個案分類為 1 或 2 |
| 跨院治療（註 3） | class 2、診斷狀態 2、治療狀態分類 3 | 三者同時成立才排除 |
| 院內重複個案（註 1） | 醫院代碼加癌別加身分證號，選診斷早者，同一天選期別嚴重者 | 相同，身分證號由 Patient 代表 |
| 指標 2 分母 | 部位＝Colon (C18) 但排除 Appendix (C18.1)，4.1.4＝30~90，3.13＝I~III 期 | 相同（依附件 2） |
| 指標 2 分母排除 | 4.1.4 < 30 | 由 4.1.4＝30~90 實現 |
| 指標 2 分子 | 2.14＝12~90 | 相同 |
| 指標 3 分母 | 部位 C19-20，僅納入 class＝1，3.7＝2、3 | 相同 |
| 指標 3 分子 | 4.1 減 2.12 ≦ 42 天 | 相同 |
| 指標 1 的時間 | 病理報告後 12 週內 | 病理報告日起 0 到 84 天 |
| 指標 1 的 Tis | Tis 不算在內 | 只有標示為 `malignant-polyp-t1` 的原發腫瘤才計入 |
{: .grid .rwd-table}

### 核對時發現、需要留意的地方

1. **主文件與附件 2 不一致**：公告頁的主文件 PDF 中，指標 2 的分母仍寫「部位＝Colon (C18)」，沒有排除闌尾，也沒有適用範圍說明。排除 Appendix C18.1 與特殊組織型態只出現在 115/06/18 修訂的附件 1、附件 2。本指引依附件 2。只拿主文件核對的讀者會以為本指引多了條件。
2. **特殊組織型態的判定欄位是本指引的決定**：附件 2 只寫「不包含下列特殊組織型態（編碼 988）」並列出 GIST、NETs 的形態碼與 High grade dysplasia，沒有寫用哪個長表欄位判定。本指引以組織型態判定 GIST 與 NETs，以性態碼 2 判定 high grade dysplasia，並把這些個案列為分母排除（A-11）。性態碼 2 涵蓋所有原位癌，範圍可能比 high grade dysplasia 寬，列為待確認事項。
3. **適用範圍說明只寫結腸癌**：本指引沒有把特殊組織型態排除套用到指標 3（A-12），但把排除闌尾套用到共通收錄的癌別判定（闌尾個案不算大腸癌癌別，C-03）。兩者都是本指引的決定。
4. **指標 1 的資料來源欄列了癌登欄位**：主文件與附件 2 的資料來源欄列出首次顯微鏡檢證實日期、首次手術日、原發部位最確切手術切除日、分級/分化、原發部位手術邊緣，但選用欄位寫「醫院自行申報」，並註明癌登只能提供條件 B、D。本指引的分母與分子都讀醫院自行申報的臨床資料，癌登欄位只作輔助函式。原文列出的「首次手術日」與「原發部位最確切手術切除日」本指引沒有使用，分子以醫院申報的治癒性切除日期計算。
5. **指標 1 參考文獻是 6 週**：原文引用的 RAND 是 6 週內，指標名稱與分子是 12 週。本指引依指標名稱（A-04）。
6. **指標 1 條件 C 的用語**：原文是「侵犯淋巴或靜脈組織」，本指引以 LOINC 的淋巴血管侵犯（lymph-vascular invasion）表示，是否涵蓋大靜脈侵犯待術語審核。
7. **指標 3 的名稱與選用欄位不同**：名稱寫「手術或放療或 CCRT」，選用欄位用首次療程開始日期，涵蓋所有療法。本指引依選用欄位（A-14）。原文沒有寫天數的下限，本指引不設下限（A-13）。
8. **指標 3 的部位寫 C19-20**：本指引以長表原發部位的實際代碼 C19.9、C20.9 比對。
9. **「治療前已死亡」沒有指定欄位**：判定規則是系列共用的決定，見[個案組成與收錄規則](guidance-case-assembly.html#death-before-treatment)。
10. **院內重複個案的比對範圍**：原文沒有寫是否包含更早年度的個案。臨床規則依癌登長表 IG 的共用函式庫，比對 113 年 1 月 1 日以後的全部個案，與系列其他癌別一致。Python 參考實作仍只比較量測期間內的個案，見[待確認事項](guidance-ambiguities.html#series-differences)。
11. **第五點外院資料**：原文只說明原則，沒有規定申報格式。以資料宣告並列為分母排除是本指引的做法（A-24）。
12. **第三點 class 2 的定義**：原文 class 2 的條件是「於申報醫院接受全部的首次療程」或「治療計畫是不予治療或是再密切觀察」，註 3 另外排除 class 2 中於他院接受部分首次療程的個案。本指引依欄位值判定，不另外解讀 class 的文字定義。

本指引採用的每一項解讀都列在[待確認事項](guidance-ambiguities.html)，正式使用前需向主管機關或指標制定單位確認。
