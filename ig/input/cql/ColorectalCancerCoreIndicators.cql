/*
ColorectalCancerCoreIndicators：衛生福利部國民健康署「115 年癌症診療核心測量指標」三、大腸癌診療，
指標編號 1、2、3。

mappings/crc-core-indicator-criteria.csv 的規範性表達。每個 define 的註解帶有該檔的
criterion_id，reference/crc_indicators.py 是同一張表的 Python 參考實作，兩者以同一批合成個案
（tests/fixtures/synthetic-cases.json）驗證。

資料模型（0.2.0 起）：一個癌登個案是一份 TWCR_LF 的 Composition（lf-Composition-profile），
population basis 是 Composition。癌登長表欄位一律經由 TWCR_LF 的共用函式庫讀取原始申報值：
  LF."Field"(個案, 欄位序號)      取欄位原始值（例如 '2.6' 回傳 C187）
  QI."Eligible Cases"(候選個案)   套用「壹、收錄資料說明」的共通收錄規則
本 library 不再自行定義癌登欄位的資源形狀。

計算單位：原文的分子分母是「人數」。註 1 去重後，同一醫院、同一癌別每人只留一筆個案，
所以在同一醫院內計算留下的個案數等於計算人數。

指標 2、3 直接寫在原文指定的癌登欄位上。指標 1 是「醫院自行申報」：條件 A、C 與病理報告日期
不在癌登長表，所以另外讀取臨床事實，而且每一筆事實都必須連到同一個案的原發腫瘤
（lf-PrimaryCancer-profile 的 Condition）：高風險條件以 Observation.focus、病理報告以
Condition.evidence.detail、治癒性切除以 Procedure.reasonReference。
*/

library ColorectalCancerCoreIndicators version '0.2.0-preview.4'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
// 兩個共用函式庫的 include 不寫版本，由本 IG 相依的 TWCR_LF 套件（fhir.twcrlf）決定。
include fhir.twcrlf.TWCRLFCommon called LF
include fhir.twcrlf.TWCancerQICommon called QI

valueset "Malignant Polyp": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-malignant-polyp'
valueset "Malignant Polyp Pathology Report": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-malignant-polyp-pathology-report'
valueset "Colonoscopy High Risk Feature": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-colonoscopy-high-risk-feature'
valueset "Criterion B Met": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-criterion-b-met'
valueset "Criterion C Met": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-criterion-c-met'
valueset "Criterion D Met": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-criterion-d-met'
valueset "Surgical Margin Answer": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-surgical-margin-answer'
valueset "Lymphovascular Invasion Answer": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-lymphovascular-invasion-answer'
valueset "Histologic Grade Answer": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-histologic-grade-answer'
valueset "Outside Data Reason": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-outside-data-reason'
valueset "Curative Resection": 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-curative-resection'

codesystem "LOINC": 'http://loinc.org'

code "Margin Involvement": '85290-5' from "LOINC" display 'Surgical margin tumor involvement [Presence] in Colorectal cancer specimen by Light microscopy'
code "Lymphovascular Invasion": '59544-7' from "LOINC" display 'Lymph-vascular invasion Cancer specimen'
code "Histologic Grade": '33732-9' from "LOINC" display 'Histology grade [Identifier] in Cancer specimen'

parameter "Measurement Period" Interval<DateTime>

context Patient

// ==========================================================================
// 收錄（壹、收錄資料說明）
// ==========================================================================

// 2.6 原發部位的長表原始值（不含小數點，例如 C187）。大小寫不拘，格式不符回傳 null。
define function "Primary Site"(C FHIR.Composition) returns String:
  if LF."Field"(C, '2.6') is null then null
  else if not Matches(Upper(LF."Field"(C, '2.6')), '^C[0-9]{3}$') then null
  else Upper(LF."Field"(C, '2.6'))

// IP-SCOPE：癌別「大腸癌」= C18（排除闌尾 C18.1）、C19.9、C20.9。
// 與值集 crc-colorectal-category 的內容相同，tests/test_specification.py 會比對兩邊。
// 以原始字串比對而不經由術語服務展開值集：公開術語伺服器的 ICD-O-3 沒有部位碼。
define function "Is Colorectal Category"(C FHIR.Composition) returns Boolean:
  "Is Colon Excluding Appendix"(C) or "Is Rectosigmoid Or Rectum"(C)

// IP-UNIT：計算單位是癌登個案，一個個案是一份 TWCR_LF 的 Composition。
// IP-CURRENT：LF."Registry Cases" 只取文件狀態為現行（final、amended）的 Composition，
// 一個個案只有一份現行文件，欄位的修正由更新這份文件表達，不再有同一欄位多筆申報值的取捨。
define "Colorectal Cases":
  LF."Registry Cases" C
    where "Is Colorectal Category"(C)

// IP-DXDATE、IP-DUP、IP-CLASS、IP-CROSS、IP-DEATH：共通收錄規則由 TWCancerQICommon 計算，
// 2.5 可判讀且為 113 年 1 月 1 日起新診斷，1.1 不是空白，註 1 院內重複個案去重，代表個案的 2.5 在
// Measurement Period 內，之後只對留下的代表個案判定個案分類 1、2，
// 排除註 3 跨院治療與治療前已死亡。
// 第五點（外院資料）取決於醫院能否取得資料，癌登欄位沒有記錄，由醫院以
// CRCOutsideDataExclusion 逐個案、逐指標宣告，列為各指標的 denominator exclusion。
define "Initial Population":
  QI."Eligible Cases"("Colorectal Cases")

// ==========================================================================
// 個案的原發腫瘤與第五點宣告
// ==========================================================================

define function "Is About Patient"(Subject FHIR.Reference) returns Boolean:
  LF."Reference Matches"(Subject.reference.value, 'Patient', Patient.id.value)

// 個案的原發腫瘤（lf-PrimaryCancer-profile）。一個個案應恰有一筆，否則回傳 null，
// 指標 1 與第五點宣告就無法歸屬到這個個案。
define function "Primary Tumour"(C FHIR.Composition) returns FHIR.Condition:
  singleton from (
    (LF."Case Conditions"(C, 'lf-PrimaryCancer-profile')) T
      where Count(LF."Case Conditions"(C, 'lf-PrimaryCancer-profile')) = 1
  )

define function "Points To Tumour"(Ref FHIR.Reference, C FHIR.Composition) returns Boolean:
  if "Primary Tumour"(C) is null then false
  else LF."Reference Matches"(Ref.reference.value, 'Condition', "Primary Tumour"(C).id.value)

// IP-OUTSIDE：第五點，醫院以資料宣告（CRCOutsideDataExclusion），每個個案、每項指標一筆。
// 只採用 status 為 final、amended、corrected，subject 為本病人，focus 恰為一筆，
// 而且理由為第五點 1 或 2 者。
define "Outside Data Exclusions":
  [Observation] Exclusion
    where Exclusion.status.value in { 'final', 'amended', 'corrected' }
      and "Is About Patient"(Exclusion.subject)
      and Count(Exclusion.focus) = 1
      and (Exclusion.value as FHIR.CodeableConcept) in "Outside Data Reason"

define function "Is Outside Excluded"(C FHIR.Composition, Indicator String) returns Boolean:
  exists ("Outside Data Exclusions" Exclusion
    where exists (Exclusion.code.coding K
        where K.system.value = 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/CodeSystem/crc-outside-data'
          and K.code.value = Indicator)
      and exists (Exclusion.focus F where "Points To Tumour"(F, C)))

// ==========================================================================
// crc-qi-01  惡性息肉 12 週內治癒性切除（醫院自行申報）
// ==========================================================================

// D1-POLYP：原發腫瘤本身被標示為已確認的惡性息肉（T1）。
define function "Tumour Is Malignant Polyp"(Tumour FHIR.Condition) returns Boolean:
  Tumour.code in "Malignant Polyp"
    and exists (Tumour.verificationStatus.coding V
      where V.system.value = 'http://terminology.hl7.org/CodeSystem/condition-ver-status'
        and V.code.value = 'confirmed')

define function "Is Malignant Polyp"(C FHIR.Composition) returns Boolean:
  if "Primary Tumour"(C) is null then false
  else Coalesce("Tumour Is Malignant Polyp"("Primary Tumour"(C)), false)

define function "Is Current Finding Of"(Finding FHIR.Observation, C FHIR.Composition) returns Boolean:
  Finding.status.value in { 'final', 'amended', 'corrected' }
    and "Is About Patient"(Finding.subject)
    and exists (Finding.focus F where "Points To Tumour"(F, C))

// D1-FEATURE：只計入記錄在這個腫瘤上的發現。A：本地代碼加 valueBoolean（大腸鏡檢報告）。
// B、C、D：LOINC 問題加代碼答案（病理報告），答案屬於該條件的「成立」值集才算成立，
// 而且同一題自己的答案清單中不得另有與之矛盾的 coding（其他代碼系統的同義 coding 可以另附）。
define function "Has High Risk Feature"(C FHIR.Composition) returns Boolean:
  exists ([Observation: "Colonoscopy High Risk Feature"] A
    where "Is Current Finding Of"(A, C) and Coalesce((A.value as FHIR.boolean).value, false))
  or exists ([Observation: "Margin Involvement"] B
    where "Is Current Finding Of"(B, C) and (B.value as FHIR.CodeableConcept) in "Criterion B Met"
      and not exists ((((B.value as FHIR.CodeableConcept).coding)) X
        where X in "Surgical Margin Answer" and not (X in "Criterion B Met")))
  or exists ([Observation: "Lymphovascular Invasion"] V
    where "Is Current Finding Of"(V, C) and (V.value as FHIR.CodeableConcept) in "Criterion C Met"
      and not exists ((((V.value as FHIR.CodeableConcept).coding)) X
        where X in "Lymphovascular Invasion Answer" and not (X in "Criterion C Met")))
  or exists ([Observation: "Histologic Grade"] D
    where "Is Current Finding Of"(D, C) and (D.value as FHIR.CodeableConcept) in "Criterion D Met"
      and not exists ((((D.value as FHIR.CodeableConcept).coding)) X
        where X in "Histologic Grade Answer" and not (X in "Criterion D Met")))

// 臨床事件的日期一律取臺灣時間（+08:00）的日期。伺服器可能把時間正規化為 UTC，
// 2025-03-01T00:30+08:00 讀成 2025-02-28T16:30Z 會早一天。只有日期（沒有時間）的值本身就是日曆日。
define function "Taiwan Date"(Value DateTime) returns Date:
  if Value is null then null
  else if hour from Value is null or timezoneoffset from Value is null then date from Value
  else date from (Value + System.Quantity { value: (8.0 - timezoneoffset from Value) * 60.0, unit: 'minute' })

// D1-REPORT：原發腫瘤的診斷所依據的病理報告（Condition.evidence.detail），
// 取最早一份已定稿報告的日期作為 12 週的起算日。
define function "Tumour Pathology Report Date"(Tumour FHIR.Condition) returns Date:
  Min(
    [DiagnosticReport: "Malignant Polyp Pathology Report"] Report
      where Report.status.value in { 'final', 'amended', 'corrected' }
        and "Is About Patient"(Report.subject)
        and Report.issued is not null
        and exists (Tumour.evidence E
          where exists (E.detail D where LF."Reference Matches"(D.reference.value, 'DiagnosticReport', Report.id.value)))
      return "Taiwan Date"(Report.issued.value)
  )

define function "Pathology Report Date"(C FHIR.Composition) returns Date:
  if "Primary Tumour"(C) is null then null
  else "Tumour Pathology Report Date"("Primary Tumour"(C))

define "Denominator 1":
  "Initial Population" C
    where "Is Malignant Polyp"(C)
      and "Has High Risk Feature"(C)
      and "Pathology Report Date"(C) is not null

define function "Procedure Start Date"(Performed Choice<FHIR.dateTime, FHIR.Period, FHIR.string, FHIR.Age, FHIR.Range>) returns Date:
  case
    when Performed is FHIR.dateTime then "Taiwan Date"(FHIRHelpers.ToDateTime(Performed as FHIR.dateTime))
    when Performed is FHIR.Period then "Taiwan Date"(start of FHIRHelpers.ToInterval(Performed as FHIR.Period))
    else null
  end

// N1-RESECT：病理報告後 12 週（84 天）內，對這個腫瘤完成的治癒性切除。
define function "Resected Within 12 Weeks"(C FHIR.Composition) returns Boolean:
  exists ([Procedure: "Curative Resection"] Resection
    let ResectionDate: "Procedure Start Date"(Resection.performed),
        ReportDate: "Pathology Report Date"(C)
    where Resection.status.value = 'completed'
      and "Is About Patient"(Resection.subject)
      and exists (Resection.reasonReference R where "Points To Tumour"(R, C))
      and ResectionDate is not null
      and ResectionDate in Interval[ReportDate, ReportDate + 84 days])

define "Numerator 1":
  "Denominator 1" C where "Resected Within 12 Weeks"(C)

// IP-OUTSIDE 作為 denominator exclusion，MeasureReport 因此看得到醫院依第五點排除了幾個個案。
// "Outside Data Excluded n" 同時是各 Measure 的 supplemental data。
define "Outside Data Excluded 1":
  "Denominator 1" C where "Is Outside Excluded"(C, 'excluded-qi01')

define "Denominator 1 Exclusion":
  "Outside Data Excluded 1"

// --------------------------------------------------------------------------
// 指標 1 的輔助函式：從癌登長表欄位找出「可能」符合分母的個案。
// 原文的癌登資料選用欄位寫「醫院自行申報」，並註明癌登資料只能提供條件 B、D，
// 所以這幾個函式不屬於任何 Measure 群體，只協助醫院對帳與補登臨床事實。
// 對應關係取自臨床醫師提供的院內品質指標與判讀規則，代碼的解讀見「待確認事項」頁。
// --------------------------------------------------------------------------

// 病理 T 3.10 以 1 開頭（T1、T1a 等）。Tis 不算。
define function "Registry Suggests T1"(C FHIR.Composition) returns Boolean:
  Coalesce(StartsWith(LF."Field"(C, '3.10'), '1'), false)

// 條件 B：原發部位手術邊緣 4.1.5 記載有殘存的侵襲性癌細胞（1、2、3、4、A、B）。
define function "Registry Suggests Criterion B"(C FHIR.Composition) returns Boolean:
  Coalesce(Upper(LF."Field"(C, '4.1.5')) in { '1', '2', '3', '4', 'A', 'B' }, false)

// 條件 C：淋巴管或血管侵犯 2.13.2 = 1。原文說條件 C 無法由現行癌登資料庫取得，待確認。
define function "Registry Suggests Criterion C"(C FHIR.Composition) returns Boolean:
  Coalesce(LF."Field"(C, '2.13.2') = '1', false)

// 條件 D：病理分級分化 2.10.2 為第 3 級（3）、分化不良（C）或未分化（D）。
define function "Registry Suggests Criterion D"(RegistryCase FHIR.Composition) returns Boolean:
  Coalesce(Upper(LF."Field"(RegistryCase, '2.10.2')) in { '3', 'C', 'D' }, false)

define "Registry Candidate Malignant Polyps":
  "Initial Population" C
    where "Registry Suggests T1"(C)
      and ("Registry Suggests Criterion B"(C)
        or "Registry Suggests Criterion C"(C)
        or "Registry Suggests Criterion D"(C))

// ==========================================================================
// crc-qi-02  第 I–III 期結腸癌手術病人淋巴結檢查 ≥12 顆
// ==========================================================================

// D2-SITE（大腸癌附件 1：排除 Appendix C18.1）。與值集 crc-colon-excluding-appendix 相同。
define function "Is Colon Excluding Appendix"(C FHIR.Composition) returns Boolean:
  Coalesce(StartsWith("Primary Site"(C), 'C18') and "Primary Site"(C) != 'C181', false)

// D2-SURG、X2-POLYP
// 指標文件的手術方式條件以兩碼撰寫。摘錄手冊民國 114 年版改為三碼之後，三碼代碼先由癌登長表 IG
// 的共用函式依原發部位轉成兩碼再比對（對應表見癌登長表 IG 的 ConceptMap
// lf-SurProcOfPriSite-3to2-conceptmap）。兩碼申報的個案結果不變。這份對應是本系列比對摘錄手冊
// 兩版附錄 B 整理的，尚未經主管機關確認，見「待確認事項」A-27。
define function "Has Resection Surgery 30 To 90"(C FHIR.Composition) returns Boolean:
  LF."Surgery Code Between"(C, '4.1.4', 30, 90)

// 期別組合以阿拉伯數字開頭（1A、2B、3C、4）。0、0A（原位癌）、888、999 不是 1 到 3 開頭。
define function "Stage Leading Digit"(Raw String) returns String:
  if Raw is null then null
  else if Length(Raw) = 0 then null
  else Substring(Raw, 0, 1)

// D2-PSTAGE
define function "Is Pathological Stage I To III"(C FHIR.Composition) returns Boolean:
  Coalesce("Stage Leading Digit"(LF."Field"(C, '3.13')) in { '1', '2', '3' }, false)

define "Denominator 2":
  "Initial Population" C
    where "Is Colon Excluding Appendix"(C)
      and "Has Resection Surgery 30 To 90"(C)
      and "Is Pathological Stage I To III"(C)

// X2-HIST：GIST、NETs 與 high grade dysplasia 不在結腸癌適用範圍。
// 2.8 是不含性態碼的四碼組織型態，不是完整的 ICD-O-3 代碼，所以這份清單留在 CQL，
// 不做成值集。tests/test_specification.py 會比對它與參考實作。
define "Special Histology":
  { '8935', '8936', '8153', '8240', '8241', '8242', '8246', '8249' }

define "Outside Data Excluded 2":
  "Denominator 2" C where "Is Outside Excluded"(C, 'excluded-qi02')

define "Denominator 2 Exclusion":
  "Denominator 2" C
    where Coalesce(LF."Field"(C, '2.8') in "Special Histology", false)
      or Coalesce(LF."Field"(C, '2.9') = '2', false)
      or "Is Outside Excluded"(C, 'excluded-qi02')

// N2-LN12
define "Numerator 2":
  "Denominator 2" C
    where Coalesce(LF."Registry Integer"(LF."Field"(C, '2.14')) between 12 and 90, false)

// ==========================================================================
// crc-qi-03  第 II、III 期直腸癌 6 週內開始治療
// ==========================================================================

// D3-SITE。與值集 crc-rectosigmoid-rectum 相同。
define function "Is Rectosigmoid Or Rectum"(C FHIR.Composition) returns Boolean:
  Coalesce("Primary Site"(C) in { 'C199', 'C209' }, false)

// D3-CSTAGE
define function "Is Clinical Stage II To III"(C FHIR.Composition) returns Boolean:
  Coalesce("Stage Leading Digit"(LF."Field"(C, '3.7')) in { '2', '3' }, false)

// D3-CLASS：只納入 class 1，比共通收錄的 class 1、2 更窄。
define "Denominator 3":
  "Initial Population" C
    where "Is Rectosigmoid Or Rectum"(C)
      and Coalesce(LF."Field"(C, '2.3') = '1', false)
      and "Is Clinical Stage II To III"(C)

// N3-42D：原文沒有寫下限，所以不設下限。
define function "Days From Confirmation To First Course"(C FHIR.Composition) returns Integer:
  days between LF."Registry Date"(LF."Field"(C, '2.12')) and LF."Registry Date"(LF."Field"(C, '4.1'))

define "Numerator 3":
  "Denominator 3" C
    where Coalesce("Days From Confirmation To First Course"(C) <= 42, false)

define "Outside Data Excluded 3":
  "Denominator 3" C where "Is Outside Excluded"(C, 'excluded-qi03')

define "Denominator 3 Exclusion":
  "Outside Data Excluded 3"
