# NTUCC FHIR Colorectal Cancer Implementation Guide

**臺灣大腸癌診療核心測量指標實作指引（TW Colorectal Cancer QI IG，草稿）**

[![Build](https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig/actions/workflows/build.yml/badge.svg)](https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig/actions/workflows/build.yml)
[![Publish](https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig/actions/workflows/pages.yml/badge.svg)](https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/)
![FHIR R4](https://img.shields.io/badge/FHIR-R4%204.0.1-orange)
![Status](https://img.shields.io/badge/status-draft-lightgrey)
![License](https://img.shields.io/badge/license-CC%20BY%204.0-blue)

📖 **IG 網站：<https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/>**

[中文](#中文) · [English](#english)

---

## 中文

### 這是什麼

衛生福利部國民健康署每年公告「癌症診療核心測量指標」，醫院必須依指標定義申報。本專案把 **115 年版的大腸癌 3 項指標**（含 115/06/18 修訂）轉成**可執行、可驗證**的 FHIR 規格：

- **FHIR Measure** 定義每項指標的分子、分母與排除條件
- **CQL** 把官方文字逐條寫成可執行的邏輯
- **資料模型**繼承[臺灣癌症登記長表實作指引（癌登長表 IG）](https://ig.fhir.tw/twcrlf/)，直接使用它的 Profiles，本專案只定義指標 1 另外需要的臨床事實
- **合成測試個案**涵蓋每條規則的邊界值

目標是讓醫院資訊系統能**用同一份規格自動計算指標**，計算結果可以逐條追溯回國健署原文。

### 三項指標

| Measure | 指標 | 資料來源 |
|---|---|---|
| `crc-qi-01` | malignant polyp（T1）若符合 A–D 任一高風險條件，於病理報告後 **12 週內**接受治癒性切除的比率 | 醫院自行申報（臨床資料） |
| `crc-qi-02` | 病理期別第 I–III 期**結腸癌**手術病人，淋巴結病理檢查 **≥12 顆**的比率 | 癌症登記長表 |
| `crc-qi-03` | 第 II、III 期（臨床期別為主）**直腸癌**病人，**6 週內**開始治療的比率 | 癌症登記長表 |

### 設計重點

```text
國健署 PDF 原文（含頁碼）
   └─► mappings/crc-core-indicator-criteria.csv     每條規則一個 criterion_id
         ├─► ig/input/cql/*.cql                     CQL 實作（註解標 criterion_id）
         ├─► reference/crc_indicators.py            獨立 Python 參考實作
         └─► tests/fixtures/synthetic-cases.json    手寫預期值的合成個案
               └─► Python 參考實作與 CQL（cql-execution）的結果必須一致
```

- **與癌症系列 IG 一致（0.2.0 起）**：相依 TW Core IG、臺灣腫瘤基礎實作指引（腫瘤基礎 IG）與癌登長表 IG。一個癌登個案是一份癌登長表 IG 的 Composition，CQL 引用癌登長表 IG 的共用函式庫 `TWCRLFCommon`（取欄位原始值）與 `TWCancerQICommon`（共通收錄規則），不再自行定義癌登欄位的資源形狀。
- **直接讀癌登欄位**：官方定義寫的就是長表欄位（例如「4.1.4＝30~90」），指標 2、3 以長表原始值比對，算出來的結果才會和官方核算一致。
- **互相驗證**：CQL 與 Python 各自實作同一張規則表，兩者對每個合成個案的結果必須相同（見 IG 的「臨床規則」專章）。在 Java 參考引擎上的交叉驗證自 0.2.0 起暫停，待測試工具移植到新資料模型後恢復。
- **不替官方做決定**：原文沒寫清楚之處列入「[待確認事項](ig/input/pagecontent/guidance-ambiguities.md)」，不自行補規則。
- **臨床醫師提供的院內品質指標與判讀規則**：MMR、RAS、BRAF、HER2、PD-L1 的判讀與多專科團隊討論，放在另一個函式庫 `ColorectalCancerSupplementaryRules`，不屬於國健署指標。

### 快速開始

需要：Node.js 20+、Python 3.11+、Java 17+，產出網頁另需 Ruby + Jekyll。

```bash
# 1. FHIR Shorthand → FHIR 資源
cd ig && npm ci --prefix tools && node tools/node_modules/fsh-sushi/dist/app.js . && cd ..

# 2. 產生合成測試資料
python3 scripts/build_fixtures.py

# 3. Python 參考實作與規格一致性測試
python3 -m venv .venv && .venv/bin/pip install -e ".[test]" && .venv/bin/python -m pytest -q

# 4. CQL 翻譯並執行全部合成個案（ig/tools/cql-test/run.sh 的包裝）
scripts/run_cql.sh

# 5. 產出 HTML IG（輸出在 ig/output/index.html）
scripts/build_ig.sh
```

> 合成範例個案（`ig/input/examples/`）由 `node ig/tools/examples/build-examples.js` 產生，需要本機套件快取裡有癌登長表 IG 套件，產生結果已納入版本控制。
>
> HL7 IG Publisher 不接受路徑中含空格。`scripts/build_ig.sh` 會自動把專案複製到 `/tmp/tw-crc-ig-build` 建置，再把網頁複製回來。

### 驗證狀態

| 檢查 | 結果 |
|---|---|
| SUSHI | 0 errors、0 warnings |
| HL7 IG Publisher 3.0.5 | QA 0 errors、0 broken links（CI 遇到 QA error 或 broken link 即失敗） |
| CQL 翻譯 | 成功 |
| CQL 執行 | 194 個測試個案、1919 項比對全部通過：126 個合成個案與 Python 參考實作一致並重現 3 份摘要 MeasureReport，另有 20 個範例與輔助函式個案、48 個補充判讀規則個案 |
| pytest | 332 passed |

每次 push 都由 GitHub Actions 重跑，推送到 `main` 後會自動建置並發布到 GitHub Pages。

### 專案結構

```text
.
├── ig/                          IG 原始檔
│   ├── sushi-config.yaml        IG 設定（canonical、相依套件、選單）
│   ├── input/fsh/               Profiles、CodeSystems、ValueSets、Measures、Examples
│   ├── input/examples/          合成癌登個案（癌登長表 IG 的文件 Bundle，由 tools/examples 產生）
│   ├── input/cql/               CQL Library
│   ├── input/pagecontent/       IG 頁面（Markdown）
│   ├── local-template/          繼承 fhir2.base.template，只修正一個上游 layout 錯誤
│   └── tools/                   SUSHI、CQL 測試工具（cql-test）與範例產生器（examples）
├── mappings/                    規則表、術語候選對應表（單一來源）
├── reference/                   Python 參考實作
├── scripts/                     測試資料產生、CQL 執行、IG 建置
├── sources/hpa-115/             國健署原始 PDF 與 SHA256SUMS
├── OID_ASSIGNMENT.md            OID 根節點與分配規則（register 在 ig/oids.ini）
├── tests/                       pytest 與合成測試個案
└── .github/workflows/           CI 與 GitHub Pages 發布
```

### 尚待確認

正式使用前，請先閱讀「[待確認事項](ig/input/pagecontent/guidance-ambiguities.md)」。主要包括：

- 同一病人多原發大腸癌如何保留個案（A-15，第一優先確認）
- 特殊組織型態排除是否也適用於直腸癌（A-12）
- 指標 1 惡性息肉、條件 A 與治癒性切除的自訂代碼尚未對應到 SNOMED CT 與 LOINC（A-07）
- 指標未依醫院分層，一次評估只能涵蓋單一醫院的資料（A-25）

### 擴充到其他癌別

國健署指標共 13 癌、60 項，本專案先做大腸癌。乳癌、肺癌、胃癌已由癌症系列的其他 IG 實作，共用腫瘤基礎 IG 與癌登長表 IG。新增癌別時沿用同一模式：規則表加上 criterion → 以癌登長表 IG 共用函式庫讀取癌登欄位 → CQL 與 Python 各自實作 → 補上邊界值合成個案。

### 維護備忘

以下內容是維護本專案的人才需要的資訊，所以放在這裡，不放在 IG 網站。

#### 驗證的層次

| 層次 | 工具 | 檢查內容 |
|------|------|----------|
| FSH | SUSHI | 0 errors、0 warnings |
| CQL 轉譯 | cql-to-elm-cli 3.26.0 | 轉譯成功且無 error |
| CQL 執行 | cql-execution、cql-exec-fhir | 全部合成個案，每個個案的 13 個群體與補充資料定義都與 Python 參考實作的結果逐一比對。另外驗證 IG 的範例個案落在[範例](ig/input/pagecontent/examples.md)頁所寫的群體，以及指標 1 輔助函式 |
| 參考實作 | pytest | Python 參考實作（`reference/crc_indicators.py`、`reference/cohort.py`）通過手寫預期值。產生 CQL 測試資料時，參考實作的結果若與手寫預期值不符，建置即失敗 |
| IG Publisher | HL7 IG Publisher 3.0.5（鎖定版本） | QA 0 errors、0 broken links。Publisher 即使有 QA 錯誤仍會回傳成功，因此 `scripts/check_qa.py` 讀取 `qa.json`，只要有任何 error、broken link，或報告格式缺少預期欄位，就讓建置失敗 |
| 值集展開 | `scripts/check_expansions.py` | 每個值集在網頁上展開的碼數等於定義的碼數，而且 `ig/input/resources/CodeSystem-icd-o-3.json`（腫瘤基礎 IG 的 ICD-O-3 清單副本）與相依套件裡的清單內容相同。不同時要重新複製（拿掉 `text`），並刪掉 `ig/input-cache/txcache/icd-o-3.cache*` 再重建 |
| 識別網址轉址 | `scripts/add_canonical_redirects.py` | 建置後替本指引定義的每個資源產生一個轉址頁，讓資源的識別網址（`…/CodeSystem/<id>` 這種形式）打開時會轉到資源的說明頁，不需要更動網站主機的設定 |
| 手術方式對應表 | `scripts/build_surgery_map.py`、`tests/test_surgery_map.py` | Python 參考實作用的三碼對兩碼對應表（`mappings/twcr-surgery-3to2.csv`）由癌登長表 IG 共用函式庫副本裡的對應表產生，測試會比對兩者是否一致。更新共用函式庫副本後要重新產生 |
| 術語候選 | pytest、`scripts/verify_terminology.py` | CSV 格式、ConceptMap 與審核表由 CSV 產生且一致。`verify_terminology.py` 連線公開術語伺服器確認每個候選代碼存在、為 active、名稱未變（需要網路，不在 CI 中執行） |
| OID | pytest、CI | OID 根節點由 canonical URL 推導，`ig/oids.ini` 涵蓋所有 canonical 資源、無重複、都在根節點之下。CI 建置若分配了未提交的 OID 即失敗 |
| 規格一致性 | pytest | criterion_id 唯一，CSV 指向的定義存在，已實作的 criterion 同時出現在 CQL 與 Python 中，Measure 的群體都對應到定義，來源 PDF 的 SHA-256 吻合 |

#### 年度改版檢查清單

國民健康署公告新年度指標時，除了依修訂對照表修改 CQL 邏輯外，下列各處要一併檢查：

- **收錄起始日**：共通的起始日（2024-01-01）在上游癌登長表 IG 的 `TWCancerQICommon`（`Collection Start Date`），新年度若有變動要與上游一起改。本指引要檢查的有參考實作 `reference/cohort.py` 的 `REGISTRY_START`、三個 Measure 的說明文字、[個案組成與收錄規則](ig/input/pagecontent/guidance-case-assembly.md)、`mappings/crc-core-indicator-criteria.csv` 的 IP-DXDATE，以及合成個案的邊界日期。
- **版本**：`sushi-config.yaml`、CQL 的 `library` 宣告、Measure 與 ConceptMap 的版本、[應用說明](ig/input/pagecontent/index.md)與[版本歷程](ig/input/pagecontent/history.md)，之後重新產生 MeasureReport 範例與測試資料。
- **適用期間**：`Measure.effectivePeriod`，見[待確認事項](ig/input/pagecontent/guidance-ambiguities.md) A-16。
- **年度標示**：IG 的說明與各頁中的「115 年」，以及[指標定義與原文對照](ig/input/pagecontent/guidance-indicators.md)的修訂重點一節。
- **來源**：`sources/hpa-<年度>/` 的新年度 PDF 與 `SHA256SUMS`，以及[規格來源與追溯](ig/input/pagecontent/guidance-sources.md)。
- **範例資料年度**（選擇性）：合成個案的預設量測期間是 2025 年，隨改版調整時各處要一致。

#### 0.1.0 版為什麼沒有使用癌登長表 IG

前一版（0.1.0-preview.2）**不相依、也不繼承** 癌登長表 IG，當時參考的是它較早的版本（套件 `fhir.TWCRLF`），理由是那個版本沒有相依 TW Core、沒有發布到套件登錄、而且部分欄位的代碼化表示無法還原長表原始值。前一版因此自訂了一個欄位 Observation，每個長表欄位一筆，以字串保存原始值。

這些理由在現行的癌登長表 IG 已不成立：

| 前一版的顧慮 | 現行癌登長表 IG 的情形 |
|--------------|---------------------|
| 沒有相依 TW Core，無法在同一條繼承鏈上整合 | 各 Profile 經由腫瘤基礎 IG 繼承系列共用的 TW Core IG |
| IG Publisher 無法以套件名稱取得 | 套件 `fhir.twcrlf` 可由 CI Build 取得 |
| 區域淋巴結檢查數目以代碼申報時無法判斷 12 顆的門檻 | 共用函式庫 `"Field"` 回傳長表原始值，數量與代碼兩種寫法都讀得到 |
| 手術方式的代碼系統只有區間代碼，無法判斷 30 的門檻 | 同上，`"Field"` 回傳原始代碼 |
| 日期的「不詳」值（例如 `99999999`）沒有表示方式 | 特殊日期值以癌登長表 IG 的原始值 Extension 保留，`"Field"` 讀回原始字串，由 `"Registry Date"` 判讀 |

因此本版改為繼承癌登長表 IG，直接使用它的 Profiles。癌登欄位在癌登長表 IG 中的位置只列在 [CQL 的欄位對照表](ig/input/pagecontent/cql.md)，共用函式庫的 API 與原始值的表示規則見 [癌登長表 IG 的 CQL 共用函式庫頁](https://ig.fhir.tw/twcrlf/cql.html)。

#### 0.1.0 版與 0.2.0 版的比對細節

本版把資料模型由「一個欄位一筆 Observation」改為「一個個案一份癌登長表 IG 的 Composition」，CQL 的收錄規則改由上游共用函式庫計算。為了確認改版沒有改變指標的結果，以同一批合成個案在改版前後各執行一次，逐個案比對 13 個群體。

| 項目 | 前一版（0.1.0-preview.2） | 本版（0.2.0-preview.2） |
|------|---------------------------|-------------------------|
| 癌登欄位的表示 | 自訂的欄位 Observation，`valueString` 保存原始值 | 癌登長表 IG 的各欄位的 Profile，`TWCRLFCommon."Field"` 讀回原始值 |
| 計數單位（population basis） | Condition（原發腫瘤） | Composition（癌症登記個案） |
| 共通收錄規則 | 本指引的 CQL 自行實作 | `TWCancerQICommon."Eligible Cases"` |
| 欄位歸屬 | `Observation.focus` 指向原發腫瘤 | Composition 的 `section.entry` |
| 欄位的現行值 | 同一欄位多筆時取 `issued` 最晚者 | 現行 Composition 參照的資源 |
| 指標 1 臨床事實的歸屬 | 連到自訂的原發腫瘤 Condition | 連到癌登長表 IG 的原發腫瘤 Condition |
| 同日同期別的重複個案 | 保留腫瘤 `id` 最小者 | 保留 Composition `id` 最小者 |
| 院內重複個案的比對範圍 | 量測期間內的個案 | 113 年 1 月 1 日以後的全部個案（共用函式庫的行為） |
| 不完整的最初診斷日期（日不詳、月日不詳） | 不收錄 | 整個月或整年落在量測期間內就收錄（共用函式庫的行為） |
| CQL 引擎 | JavaScript 與 Java 兩個引擎交叉驗證 | JavaScript 引擎。Java 引擎的交叉驗證這一版停用，列為後續項目 |

比對結果：

| 項目 | 前一版（0.1.0-preview.2） | 本版（0.2.0-preview.2） |
|------|---------------------------|-------------------------|
| 執行的合成個案 | 120 個 | 119 個 |
| 比對項目（每個個案 13 個群體） | 1560 項，0 項失敗 | 1547 項，0 項失敗 |
| 預期值與前一版完全相同的個案 | | 118 個 |
| 其中轉換時改用新模型對等寫法的個案 | | 14 個，結果不變 |
| 新模型無法表示而不執行的個案 | | 1 個 |
| 結果與前一版不同的個案 | | 1 個 |
| 摘要 MeasureReport，指標 1（收錄、分母、分母排除、分子） | 97、15、1、9 | 97、15、1、9 |
| 摘要 MeasureReport，指標 2 | 97、53、4、44 | 97、53、4、44 |
| 摘要 MeasureReport，指標 3 | 97、12、1、5 | 97、12、1、5 |

兩版的預期值是同一份（依指標原文手寫，參考實作 `reference/` 也以它驗證）。前一版的數字是改版前的 CQL 以舊資料形狀執行的結果，本版的數字是改寫後的 CQL 以癌登長表 IG 的資料形狀執行的結果，兩者使用同一個轉譯器與執行引擎。摘要 MeasureReport 計入 116 個使用預設量測期間的個案，不計入的 4 個是 2 個自帶量測期間的個案與下表「不執行」「結果不同」的 2 個個案，這 4 個個案在前一版也都沒有落在任何群體，所以兩版的數字相同。

上表最後兩列（重複個案的比對範圍、不完整的最初診斷日期）是共用函式庫與前一版不同的地方。合成個案沒有這兩種情形，所以沒有反映在比對結果上，說明見[待確認事項](ig/input/pagecontent/guidance-ambiguities.md)。

少數合成個案測的是舊模型才有的資料形狀（例如同一欄位的多個版本），在新模型沒有對等的寫法。這些個案的轉換方式，以及結果與舊模型不同的個案：

| 個案 | 處理 | 說明 |
|------|------|------|
| `registry-item-two-focus` | 不執行 | 舊模型測一筆欄位 Observation 同時 focus 兩個 Condition。新模型的欄位資源由 Composition.section.entry 歸屬個案，沒有對等的資料形狀 |
| `ws-site-malformed` | 結果不同 | 2.6 原始值「C1.87」。舊模型保留原始字串並判為格式錯誤。新模型的原發部位是 ICD-O-3 代碼，TWCRLFCommon 取值時去掉小數點得到 C187，視為乙狀結腸。符合 profile 的資料不會出現這種代碼。新模型的預期：個案落在 Initial Population、Denominator 2、Numerator 2 |
| `issued-missing-only` | 轉換調整，結果不變 | 欄位版本（issued）。新模型一個個案只有一份現行 Composition，轉換時取舊規則選出的現行值 |
| `issued-missing-loses` | 轉換調整，結果不變 | 欄位版本（issued）。同上 |
| `amended-raises-nodes` | 轉換調整，結果不變 | 欄位版本（final 之後 amended）。同上，修正後的申報值是現行 Composition 的內容 |
| `amended-lowers-nodes` | 轉換調整，結果不變 | 欄位版本（final 之後 corrected）。同上 |
| `entered-in-error-ignored` | 轉換調整，結果不變 | 欄位版本（entered-in-error）。同上 |
| `same-issued-tie-break` | 轉換調整，結果不變 | 欄位版本（issued 相同）。同上 |
| `tumour-entered-in-error` | 轉換調整，結果不變 | 舊模型是 Condition.verificationStatus = entered-in-error，新模型改為 Composition.status = entered-in-error |
| `registry-items-other-subject` | 轉換調整，結果不變 | 舊模型是欄位 Observation 的 subject 為他人，新模型改為 Composition 與欄位資源的 subject 為他人 |
| `reference-versioned` | 轉換調整，結果不變 | 舊模型是欄位 Observation.focus 帶版本，新模型改為 Composition.section.entry 帶版本 |
| `reference-absolute` | 轉換調整，結果不變 | 舊模型是欄位 Observation.focus 為絕對網址，新模型改為 Composition.section.entry 為絕對網址 |
| `foreign-coding` | 轉換調整，結果不變 | 舊模型測欄位 Observation.code 另帶其他系統代碼。新模型的欄位身分由 profile 與 Composition.section 決定，沒有欄位代碼，照一般個案轉換 |
| `vital-trailing-blank` | 轉換調整，結果不變 | 5.4 改由 Patient.deceasedBoolean 承載，沒有前後空白可言，轉換為 true（死亡） |
| `ws-vital-internal` | 轉換調整，結果不變 | 5.4 改由 Patient.deceasedBoolean 承載，無法表示「0 0」，轉換為不填 |
| `vital-boolean-true` | 轉換調整，結果不變 | 5.4 改由 Patient.deceasedBoolean 承載，長表以外的字串「true」無法表示，轉換為不填 |

這張表的來源是 `tests/fixtures/cql/model-notes.json`，手寫維護，測試與 MeasureReport 範例的產生腳本都讀它。

#### 驗證過程中找到的問題

以下問題都是由測試或獨立驗證找到，並已修正，記錄下來供移植計算邏輯的實作者參考：

- **計算單位與欄位歸屬**：早期的 CQL 以病人為單位，同一病人兩個原發腫瘤時結果不確定。現在以個案（Composition）為單位，欄位由 `section.entry` 歸屬。
- **原始值正規化不一致**：CQL 與 Python 對空白、全形數字的處理曾經不同，一輪獨立驗證以一批對抗性個案找出 17 個不一致。現已統一為只去除前後半形空白，只接受半形數字。
- **JavaScript 引擎的陷阱**：`Version`、`Code` 是 CQL 保留字。以 FHIR `id` 元素排序比的是物件而非字串。`Coalesce` 的參數若是 List 會被展開成元素。未提供、無預設值的參數不是 null。
- **不存在的日期**：JavaScript 引擎不會拒絕 `Date(2025, 2, 31)`，`20250231` 因此會被算成有效日期並計入指標 3 的分子。現在的 `"Registry Date"` 會先明確檢查該月的天數。
- **測試資料產生器的錯誤**：變數重複命名讓惡性息肉代碼寫到別的資源上。Python 參考實作讀的是抽象事實，所以只有讀 FHIR 資料的 CQL 抓得到。這正是讓 CQL 的結果直接對照參考實作的原因。

#### 上游改版時

`ig/tools/cql-test/vendor/` 下是癌登長表 IG 與腫瘤基礎 IG 共用函式庫原始檔的副本，內容一字不改，只供測試時轉譯使用。上游改版時要重新複製，並以 `node ig/tools/examples/build-examples.js` 重新產生範例，再重跑全部測試。

IG 網站的循序圖與網站架構圖由 `python3 ig/tools/diagrams/build-diagrams.py` 產生，選單或步驟有變動時改腳本再重新產生。系列繼承關係圖是整個癌症系列共用的圖，由系列統一產生後複製進來。

---

## English

### Overview

A FHIR R4 implementation guide that turns the three **colorectal cancer core quality indicators** published by Taiwan's Health Promotion Administration (*2026 Cancer Care Core Measures*, revised 2026-06-18) into executable, testable artifacts:

| Measure | Indicator | Data source |
|---|---|---|
| `crc-qi-01` | Malignant (T1) polyp with any of high-risk features A–D: curative resection within 12 weeks of the pathology report | Hospital-reported clinical facts |
| `crc-qi-02` | Stage I–III colon cancer resection: ≥12 lymph nodes examined | Taiwan Cancer Registry long form |
| `crc-qi-03` | Clinical stage II–III rectal cancer (class 1): treatment started within 42 days of microscopic confirmation | Taiwan Cancer Registry long form |

Each rule in the official text has a `criterion_id` in `mappings/crc-core-indicator-criteria.csv`. The rules are implemented twice, independently, in **CQL** and in a **Python reference implementation**, and both must agree on the same hand-specified synthetic cases. Ambiguities in the source text are listed rather than silently resolved.

Since 0.2.0 the guide is aligned with the Taiwan oncology IG series: it depends on **TW Core IG**, **Taiwan Oncology Base IG (TW Oncology Base IG)** and the **Taiwan Cancer Registry Long Form IG (TWCR LF IG)**. A registry case is a TWCR LF IG Composition, and the CQL reads registry fields and applies the common inclusion rules through the TWCR LF IG shared libraries (`TWCRLFCommon`, `TWCancerQICommon`). This guide only defines the hospital-reported clinical facts indicator 1 needs and the outside-data exclusion declaration. A second library, `ColorectalCancerSupplementaryRules`, carries clinician-provided interpretation rules (MMR, RAS, BRAF, HER2, PD-L1, tumour board discussion) that are not HPA indicators. The cross-check on the Java reference engine is paused until its harness is ported to the new data model. See *Quick start* above for build commands; the IG pages are in Traditional Chinese.

---

## 來源 · Sources

- 衛生福利部國民健康署，〈公告修訂「115年癌症診療核心測量指標」〉，115/04/20 發布、115/06/25 更新：<https://www.hpa.gov.tw/Pages/Detail.aspx?nodeid=129&pid=20013>
- 原始 PDF 與 SHA-256 保存在 [`sources/hpa-115/`](sources/hpa-115/)，用於逐條追溯，檔案內容未經修改。

## 聲明 · Disclaimer

本專案為**非官方草稿**，不是衛生福利部、國民健康署、國家衛生研究院、HL7 International 或 HL7 Taiwan 的出版品，也未經上述機構認可。指標的正式定義以國民健康署公告為準。本專案不得取代官方申報規格、癌症登記長表摘錄手冊或臨床判斷。所有範例與測試資料皆為完全合成，不含任何真實病人資料。

*This is an unofficial draft. It is not endorsed by Taiwan's Ministry of Health and Welfare, the Health Promotion Administration, or HL7. All example and test data are fully synthetic.*

## 授權 · License

原創內容依 [CC BY 4.0](LICENSE) 授權。所引用的第三方文件與規格，權利仍屬各該權利人所有。
