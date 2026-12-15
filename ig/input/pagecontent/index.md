{% include disclaimer.md %}

## 專案介紹

臺灣大腸癌診療核心測量指標實作指引（Taiwan Colorectal Cancer Quality Indicators Implementation Guide，簡稱 TW Colorectal Cancer QI IG，以下稱本指引）採用 HL7® FHIR® standard（Fast Healthcare Interoperability Resources）的實作指引建置方法，在 [FHIR R4.0.1](http://hl7.org/fhir/R4/) 的標準基礎上，繼承臺灣癌症登記長表實作指引（癌登長表 IG），進一步定義計算大腸癌診療核心測量指標所需的資料與規則。癌症登記資料沿用癌登長表 IG 已經定義好的 Resources（類似資料表）與其中的資料項目（即欄位），癌症登記長表沒有的大腸鏡與病理報告資料由本指引補充定義，規則則以 Clinical Quality Language（CQL，臨床品質語言）寫成可以直接執行的臨床規則。

有了本指引，各醫院可以用同一套資料、同一套規則，算出國民健康署「115 年癌症診療核心測量指標」（115/04/20 發布，大腸癌附件於 115/06/18 修訂）大腸癌診療的三項強制申報指標（指標編號 1、2、3）。本指引另外收錄臨床醫師提供的院內判讀規則，包含錯配修復（MMR）、RAS、BRAF、HER2、PD-L1 五項生物標記與多專科團隊討論的判讀方式。

## 專案背景

癌症連續四十餘年居國人死因的首位，政府在「健康台灣」政策下訂定 2030 年癌症標準化死亡率降低三分之一的目標，而依 112 年癌症登記報告，大腸癌是新發生人數第二多的癌症。衛生福利部國民健康署自民國 97 年起辦理癌症診療品質認證，目前全臺有六十餘家醫院通過認證，並公告癌症診療核心測量指標，作為醫院必須申報的 60 項指標，涵蓋包含大腸癌在內的十三種癌症。大腸癌的指標有三項，分別檢視帶有早期癌細胞的息肉在出現高風險的病理發現時是否及時接受治癒性切除、結腸癌手術是否檢查了足夠數量的淋巴結，以及直腸癌病人確診後是否及時開始治療。

這些指標的定義以文件公告，每家醫院要各自讀懂文字、對照癌症登記欄位，再寫成自己的程式，同一句定義可能有不同的解讀，其中一項指標需要的大腸鏡與病理報告資料又不在癌症登記資料裡，常常要靠人工彙整。本指引以臺灣癌症登記長表實作指引為基礎，把大腸癌指標的每一條文字定義寫成明確的規則：哪些個案要收錄、哪些屬於分母、哪些要排除、哪些算進分子，每一個條件都對應到指標原文的某一句話，對照表列在[指標定義與原文對照](guidance-indicators.html)。醫院準備一次資料就能計算不同癌別的指標，各醫院的結果也有了相同的計算基礎。

## 專案範圍

本指引訂定大腸癌診療核心測量指標的計算規則與結果格式。本指引不開發應用系統，也不規範癌症登記資料如何申報。完整的包含與不包含項目見[架構與範圍](guidance-architecture.html#scope)。

納入的國民健康署指標如下。

| 指標 | 名稱 | 資料來源 | 指標定義 |
|------|------|----------|----------|
| 大腸癌指標編號 1 | malignant polyp（T1 cancer）若有 A、B、C、D 之一，於病理報告後 12 週內接受治癒性切除的比率 | 醫院自行申報 | [crc-qi-01](Measure-crc-qi-01.html) |
| 大腸癌指標編號 2 | 病理期別第 I-III 期結腸癌手術病人，淋巴結病理檢查 12 顆以上的比率 | 癌登資料庫 | [crc-qi-02](Measure-crc-qi-02.html) |
| 大腸癌指標編號 3 | 第 II、III 期（臨床期別為主）直腸癌病人，6 週內開始治療的比率 | 癌登資料庫 | [crc-qi-03](Measure-crc-qi-03.html) |
{: .grid .rwd-table}

納入的院內內容如下。來源是臨床醫師提供的院內品質指標與判讀規則，不是國民健康署的核心測量指標。

| 項目 | 內容 | 說明 |
|------|------|------|
| 指標 1 的補充操作型定義 | 條件 A 到 D 在大腸鏡檢報告與病理報告中對應哪些項目，以及可以協助找出可能對象的癌症登記欄位 | [指標定義與原文對照](guidance-indicators.html#qi-01-operational) |
| 生物標記判讀 | 錯配修復（MMR）、RAS、BRAF、HER2、PD-L1 的判讀規則 | [生物標記判讀](guidance-biomarkers.html) |
| 多專科團隊討論 | 病人在該年度是否有大腸直腸癌多專科團隊的討論紀錄 | [多專科團隊討論](guidance-mdt.html) |
{: .grid .rwd-table}

院內內容與國民健康署指標的關係如下：

- 指標 2、3 的資料來源是癌登資料庫。資料只要符合癌登長表 IG，就能直接用來計算，不需要再轉換，本指引沒有另外定義癌症登記欄位的資料格式。
- 指標 1 的資料來源是「醫院自行申報」，需要的大腸鏡與病理報告資料不在癌症登記長表內。這一部分由本指引定義資料格式，醫院要另外提供。
- 生物標記與多專科團隊討論是針對單一病人的判讀結果，沒有分母與分子，不是比率型指標，也不影響三項指標的計算。

### 使用案例 {#use-cases}

1. **醫院自行計算指標**：癌症登記或品質管理人員以院內符合癌登長表 IG 的癌症登記資料，計算指定年度的指標結果，取得各群體的個案數與比率。
2. **提供指標 1 需要的資料**：醫院把大腸鏡檢報告與病理報告中與惡性息肉有關的發現，以本指引定義的資料格式提供，計算醫院自行申報的指標 1。
3. **追蹤未達分子的個案**：取得落在分母但不在分子的個案清單，回頭檢視手術紀錄、病理報告與癌症登記編碼。
4. **驗證指標計算程式**：醫院或廠商以本指引的合成範例與測試個案，核對自己的計算程式是否與指標定義一致。
5. **因應指標修訂**：指標定義修訂時，本指引更新規則與對照表，各醫院不必各自重寫程式。
6. **取得病人的生物標記判讀結果**：以同一套規則讀出病人的 MMR、RAS、BRAF、HER2 判讀結果與 PD-L1 數值，供院內品質管理使用。

### 循序圖 {#sequence-diagram}

下圖說明醫院資訊系統、指標計算服務與品質管理人員之間的資料交換步驟。

<p><img src="sequence-diagram.svg" alt="大腸癌診療核心測量指標的資料交換步驟循序圖" style="display: block; float: none; margin-left: auto; margin-right: auto; width: 100%; max-width: 1000px;"/></p>

1. 醫院資訊系統把癌症登記長表個案送到指標計算服務。
2. 要計算指標 1 的醫院，另外送出惡性息肉的大腸鏡與病理發現、病理報告與治癒性切除紀錄。依收錄資料說明第五點要排除的個案，一併送出外院資料排除宣告。
3. 品質管理人員指定量測期間，要求計算某一項指標。
4. 指標計算服務逐一個案套用臨床規則，判定個案是否收錄，以及是否屬於分母、排除與分子。
5. 指標計算服務回覆指標報告，內容是各群體的個案數與比率。
6. 需要追蹤個案時，品質管理人員要求個案清單。
7. 指標計算服務回覆落在各群體的個案清單。
8. 品質管理人員檢視未達分子的個案。

步驟 1、2 的資料如何寫入，由各系統自行約定，本指引不規範。指標計算服務應具備的功能見[能力聲明](capabilitystatements.html)，各步驟實際使用的查詢與操作見[查詢參數與操作定義](searchparameters-and-operations.html)。醫院也可以不架設服務，直接在自己的電腦上執行臨床規則，做法見[臨床規則](cql.html#testing)。

## 與其他實作指引的關係 {#series}

本指引是臺灣癌症系列 FHIR 實作指引的一份，系列的繼承關係如下圖。

<p><img src="series-architecture.svg" alt="臺灣癌症系列 FHIR 實作指引的繼承關係圖" style="display: block; float: none; margin-left: auto; margin-right: auto; width: 100%; max-width: 820px;"/></p>

| 實作指引 | 與本指引的關係 |
|----------|----------------|
| [臺灣核心實作指引（TW Core IG）](https://twcore.mohw.gov.tw/ig/twcore/0.3.2/index.html) 0.3.2 版 | 整個系列的基礎。本指引使用的資料格式都由它一路繼承而來，指標 1 的病理報告與高風險特徵也直接繼承它的資料格式 |
| [臺灣腫瘤基礎實作指引（TW Oncology Base IG）](https://ig.fhir.tw/oncology-base/) | 繼承 TW Core IG，定義各癌別共用的資料格式、術語與判讀規則。本指引的治癒性切除繼承它的癌症相關處置，生物標記與多專科團隊討論紀錄直接使用它的資料格式與判讀規則 |
| [臺灣癌症登記長表實作指引（TWCR LF IG）](https://ig.fhir.tw/twcrlf/) | 繼承腫瘤基礎 IG，定義癌症登記長表的資料格式與各癌共通的收錄規則。本指引繼承自癌登長表 IG，個案資料直接使用它的資料格式，臨床規則引用它的共用規則 |
| [臺灣乳癌診療核心測量指標實作指引（TW Breast Cancer QI IG）](https://ig.fhir.tw/breast-cancer/) | 與本指引同樣繼承自癌登長表 IG，內容是乳癌的指標 |
| [臺灣肺癌診療核心測量指標實作指引（TW Lung Cancer QI IG）](https://ig.fhir.tw/lung-cancer/) | 與本指引同樣繼承自癌登長表 IG，內容是肺癌的指標 |
| [臺灣胃癌診療核心測量指標實作指引（TW Gastric Cancer QI IG）](https://ig.fhir.tw/gastric-cancer/) | 與本指引同樣繼承自癌登長表 IG，內容是胃癌的指標 |
| 臺灣大腸癌診療核心測量指標實作指引（TW Colorectal Cancer QI IG） | 本指引 |
| 其他癌別的指標實作指引 | 規劃中 |
| 臺灣健保癌症用藥事前審查實作指引（TWPAS IG） | 不在繼承關係內，以邏輯模型的對應表對應到腫瘤基礎 IG |
{: .grid .rwd-table}

本指引定義的內容有：兩個臨床規則函式庫、三個指標定義、指標 1 與外院資料宣告所需的六種資料格式、兩個代碼系統與相關值集、一個說明指標所需資料項目的邏輯模型、一份能力聲明，以及合成範例。本指引相依的各份實作指引與實際版本，列在[相依性與智慧財產權](dependencies.html)頁的相依表。

## 如何閱讀這個實作指引（IG）

本指引的網站架構如下圖，各選單項目說明如下。

<p><img src="index-structure.svg" alt="臺灣大腸癌診療核心測量指標實作指引網站架構圖" style="display: block; float: none; margin-left: auto; margin-right: auto; width: 100%; max-width: 1000px;"/></p>

- **[應用說明](index.html)**：本指引的介紹、背景、範圍、使用案例與資料交換步驟。所有讀者都建議先讀。
- **[視覺化邏輯模型](models.html)**：以一張圖呈現計算指標需要哪些資料項目，以及各項目放在哪一種資料格式的哪個欄位。資訊人員盤點資料時使用。
- **規範說明**：以文字說明規則，每頁一個主題。
    - **[一般性說明](guidance-general.html)**：如何使用本指引、資料怎麼流動、如何執行計算與解讀結果。
    - **[架構與範圍](guidance-architecture.html)**：資料經由哪些路徑進入指標計算、本指引包含與不包含什麼，以及與所繼承實作指引的關係。
    - **[指標定義與原文對照](guidance-indicators.html)**：每項指標在量什麼、分母與分子是誰、用到哪些癌症登記欄位，以及與指標原文的逐條對照。醫師與癌登人員核對定義時使用。
    - **[個案組成與收錄規則](guidance-case-assembly.html)**：一個癌症登記個案由哪些資料組成、各癌共通的收錄規則、同一家醫院重複申報的個案如何處理，以及外院資料如何宣告。
    - **[待確認事項](guidance-ambiguities.html)**：指標原文與院內規則沒有寫清楚的地方、本指引目前的做法。請臨床醫師與主管機關協助確認。
    - **[術語對應與審核](guidance-terminology.html)**：本指引自訂的代碼與 LOINC、SNOMED CT 的候選對應。術語與臨床專家審核時使用。
    - **[生物標記判讀](guidance-biomarkers.html)**：MMR、RAS、BRAF、HER2、PD-L1 的資料如何表示，以及判讀規則。
    - **[多專科團隊討論](guidance-mdt.html)**：多專科團隊討論紀錄的資料如何表示，以及判讀規則。
    - **[規格來源與追溯](guidance-sources.html)**：本指引依據的國民健康署文件，以及每一條規則如何追溯回原文。
- **[規範文件](artifacts.html)**：本指引定義的全部規範內容。
    - **[能力聲明](capabilitystatements.html)**：指標計算服務必須支援與建議支援的資料存取功能。
    - **[查詢參數與操作定義](searchparameters-and-operations.html)**：查詢資料與要求計算指標時使用的參數與操作。
    - **[邏輯模型](logical-models.html)**：以容易理解的名稱列出計算所需的資料項目，並說明各項目對應到哪個資料格式的哪個欄位。
    - **[FHIR Profiles 及 Extensions](profiles-and-extensions.html)**：本指引使用的癌登長表 IG 資料格式，以及本指引為指標 1 定義的資料格式。
    - **[Measure 與 Library](measures-and-libraries.html)**：指標定義與臨床規則函式庫的清單。
    - **[臨床規則](cql.html)**：以 CQL 寫成的指標判定規則，包含規則的結構、欄位對照表，以及規則如何驗證。
    - **[專門術語](terminologies.html)**：本指引使用的代碼系統與值集。
    - **[相依性與智慧財產權](dependencies.html)**：本指引相依的實作指引與智慧財產權聲明。
- **[範例](examples.html)**：合成的癌症登記個案、指標 1 需要的資料與指標結果範例，並說明每個個案落在哪個群體。
- **[下載](downloads.html)**：下載整份實作指引、定義檔與範例檔。
- **[安全性](security.html)**：實作時有關資料存取授權與安全的要求。
- **[版本歷程](history.html)**：各版本的清單與異動說明。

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
<td style="vertical-align: middle;">本指引的原始設計、臨床規則、參考實作、測試與發布流程</td>
</tr>
<tr>
<td style="vertical-align: middle;">貢獻者</td>
<td style="vertical-align: middle;">TW Oncology FHIR IG 工作小組</td>
<td style="vertical-align: middle;">與臺灣癌症系列實作指引對齊的改版</td>
</tr>
</tbody>
</table>
</div>

問題回報與建議請至原始碼儲存庫的 [Issues](https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig/issues)。回報時請不要附上真實病人資料。
