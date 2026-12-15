/*
TWOncoCommon：臺灣腫瘤基礎實作指引（TW Oncology Base IG）的共用判讀規則。

來源是臨床醫師提供的院內品質指標與判讀規則，供癌症系列各指標實作指引共用。
本 library 只讀取 TW Oncology Base IG 的 Profiles（腫瘤標記檢驗、基因變異檢測結果、
多專科團隊討論紀錄、癌症相關處置），不讀取癌症登記長表欄位。收錄條件與治療日期的規則
在 TWCR_LF 的 TWCancerQICommon。

用法：下游以套件代號為命名空間 include，不寫版本：

  include tw.fhir.oncology.base.TWOncoCommon called Onco

大部分函式的第一個參數是資源清單，由呼叫端決定範圍。常見的寫法是先取
"Final Observations"，需要限定某一個原發腫瘤時再套 "About Condition"：

  Onco."MMR Status"(Onco."About Condition"(Onco."Final Observations", 'cond-1'))

回傳 null 表示資料不足以判讀，不代表陰性。各規則的依據與待確認事項見 IG 的
CQL 專章（cql.html）與各指引專章。

版號必須等於 IG 版號（sushi-config.yaml 的 version），每次升版同步修改。IG Publisher 會把
Library 資源的 version 改成 IG 版號，兩者不同時下游 include 會找不到本 library。
tools/check-cql-version.sh 會檢查。
*/
library TWOncoCommon version '0.3.8'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers

context Patient

// ==========================================================================
// 常數
// ==========================================================================

define "LOINC System": 'http://loinc.org'
define "SNOMED CT System": 'http://snomed.info/sct'
define "HGNC System": 'http://www.genenames.org/geneId'
define "Biomarker Code System": 'https://ig.fhir.tw/oncology-base/CodeSystem/oncology-biomarker-code'
define "IHC Score System": 'https://ig.fhir.tw/oncology-base/CodeSystem/ihc-score'
define "Variant Category System": 'https://ig.fhir.tw/oncology-base/CodeSystem/genomic-variant-category'
define "Tumor Board Team System": 'https://ig.fhir.tw/oncology-base/CodeSystem/tumor-board-team'

// 錯配修復（MMR）四個蛋白的免疫組織化學染色檢驗項目。
// 名稱清單的順序固定為 MLH1、MSH2、MSH6、PMS2，代碼由 "MMR Protein Code" 取得。
define "MMR Protein Names": { 'MLH1', 'MSH2', 'MSH6', 'PMS2' }

define function "MMR Protein Code"(ProteinName String) returns String:
  case ProteinName
    when 'MLH1' then '81691-8'
    when 'MSH2' then '81692-6'
    when 'MSH6' then '81693-4'
    when 'PMS2' then '81694-2'
    else null
  end

// ==========================================================================
// 取用
// ==========================================================================

// 病人所有已完成的 Observation。初步報告、已取消與登錄錯誤的不算。
define "Final Observations":
  [Observation] O
    where O.status.value in { 'final', 'amended', 'corrected' }

// CodeableConcept 是否含指定代碼系統的指定代碼。CC 為 null 時回傳 false。
define function "Concept Has"(CC FHIR.CodeableConcept, SystemUrl String, CodeValue String) returns Boolean:
  exists (CC.coding C where C.system.value = SystemUrl and C.code.value = CodeValue)

// CodeableConcept 中指定代碼系統的第一個代碼，沒有時回傳 null。
define function "Code In System"(CC FHIR.CodeableConcept, SystemUrl String) returns String:
  First(CC.coding C where C.system.value = SystemUrl and C.code.value is not null return C.code.value)

// CodeableConcept 的第一個代碼（不限代碼系統），沒有時回傳 null。
define function "First Code"(CC FHIR.CodeableConcept) returns String:
  First(CC.coding C where C.code.value is not null return C.code.value)

// 檢驗項目代碼相符的 Observation。
define function "With Code"(Obs List<FHIR.Observation>, SystemUrl String, CodeValue String) returns List<FHIR.Observation>:
  Obs O where "Concept Has"(O.code, SystemUrl, CodeValue)

// 參照字串最後一段的資源 id，例如 Condition/cond-1 取 cond-1。
define function "Reference Id"(Ref FHIR.Reference) returns String:
  Last(Split(Ref.reference.value, '/'))

// 以 Observation.focus 限定某一筆原發腫瘤，對應「找該部位的病理報告」。
define function "About Condition"(Obs List<FHIR.Observation>, ConditionId String) returns List<FHIR.Observation>:
  Obs O where exists (O.focus F where "Reference Id"(F) = ConditionId)

// Observation 的日期時間：effective[x]（dateTime、Period 的 start、instant），都沒有時用 issued。
define function "Observation DateTime"(O FHIR.Observation) returns DateTime:
  Coalesce(
    (O.effective as FHIR.dateTime).value,
    (O.effective as FHIR.Period)."start".value,
    (O.effective as FHIR.instant).value,
    O.issued.value)

// 最新一筆：日期時間最晚者，相同時取 id 最大者，沒有日期時間的排在最前面。清單是空的回傳 null。
define function "Latest"(Obs List<FHIR.Observation>) returns FHIR.Observation:
  Last(
    (Obs O return Tuple { obs: O, at: ToString("Observation DateTime"(O)), id: O.id.value }) T
      sort by at, id
  ).obs

// ==========================================================================
// 錯配修復（MMR）：四個蛋白任一為 Loss 即 dMMR，否則 pMMR
// ==========================================================================

// 蛋白表現喪失：結果為 SNOMED CT 2667000 Absent。
define function "Protein Lost"(O FHIR.Observation) returns Boolean:
  "Concept Has"(O.value as FHIR.CodeableConcept, "SNOMED CT System", '2667000')

// 蛋白表現正常：結果為 SNOMED CT 52101004 Present。
define function "Protein Retained"(O FHIR.Observation) returns Boolean:
  "Concept Has"(O.value as FHIR.CodeableConcept, "SNOMED CT System", '52101004')

// 傳入的清單中屬於 MMR 四個蛋白而且有結果（Present 或 Absent）的 Observation。
define function "MMR Results"(Obs List<FHIR.Observation>) returns List<FHIR.Observation>:
  Obs O
    where exists ("MMR Protein Names" N where "Concept Has"(O.code, "LOINC System", "MMR Protein Code"(N)))
      and ("Protein Lost"(O) or "Protein Retained"(O))

// 有結果的蛋白名稱，順序固定為 MLH1、MSH2、MSH6、PMS2。
define function "MMR Proteins Tested"(Obs List<FHIR.Observation>) returns List<String>:
  "MMR Protein Names" N
    where exists ("With Code"("MMR Results"(Obs), "LOINC System", "MMR Protein Code"(N)))
    return N

// 'dMMR'：四個蛋白中任一筆結果為 Absent。
// 'pMMR'：沒有任何一筆 Absent，而且至少有一筆結果。四個蛋白沒有全部檢測時也回傳 pMMR。
// null：四個蛋白都沒有結果。
define function "MMR Status"(Obs List<FHIR.Observation>) returns String:
  case
    when exists (("MMR Results"(Obs)) O where "Protein Lost"(O)) then 'dMMR'
    when exists ("MMR Results"(Obs)) then 'pMMR'
    else null
  end

// ==========================================================================
// HER2（乳癌以外）：0、1+ 陰性，3+ 陽性，2+ 再看 FISH
// ==========================================================================

// 一筆 Observation 的免疫組織化學染色分數：'0'、'1+'、'2+'、'3+'，沒有時回傳 null。
define function "IHC Score"(O FHIR.Observation) returns String:
  "Code In System"(O.value as FHIR.CodeableConcept, "IHC Score System")

// HER2 免疫組織化學染色分數，取有分數的最新一筆。
define function "HER2 IHC Score"(Obs List<FHIR.Observation>) returns String:
  "IHC Score"("Latest"(("With Code"(Obs, "LOINC System", '18474-7')) O where "IHC Score"(O) is not null))

// 一筆 Observation 的陽性或陰性：SNOMED CT 10828004 為 'positive'，260385009 為 'negative'。
define function "Positive Or Negative"(O FHIR.Observation) returns String:
  case
    when "Concept Has"(O.value as FHIR.CodeableConcept, "SNOMED CT System", '10828004') then 'positive'
    when "Concept Has"(O.value as FHIR.CodeableConcept, "SNOMED CT System", '260385009') then 'negative'
    else null
  end

// HER2 螢光原位雜交（FISH）結果，取有結果的最新一筆。
define function "HER2 FISH Result"(Obs List<FHIR.Observation>) returns String:
  "Positive Or Negative"("Latest"(("With Code"(Obs, "LOINC System", '31150-6')) O where "Positive Or Negative"(O) is not null))

// 'positive'：3+，或 2+ 而且 FISH positive。
// 'negative'：0、1+，或 2+ 而且 FISH negative。
// 'equivocal'：2+ 而且沒有 FISH 結果。
// null：沒有免疫組織化學染色分數。
define function "HER2 Status"(Obs List<FHIR.Observation>) returns String:
  case "HER2 IHC Score"(Obs)
    when '3+' then 'positive'
    when '0' then 'negative'
    when '1+' then 'negative'
    when '2+' then Coalesce("HER2 FISH Result"(Obs), 'equivocal')
    else null
  end

// ==========================================================================
// 基因變異
// ==========================================================================

// 一筆 Observation 的指定 component（以 LOINC 代碼辨識）。
define function "Component"(O FHIR.Observation, LoincCode String) returns FHIR.Observation.Component:
  First(O.component C where "Concept Has"(C.code, "LOINC System", LoincCode))

// 指定基因的基因變異檢測結果。HgncId 的寫法如 'HGNC:3236'，以字串比對。
define function "Variant Observations"(Obs List<FHIR.Observation>, HgncId String) returns List<FHIR.Observation>:
  ("With Code"(Obs, "LOINC System", '69548-6')) O
    where exists (O.component C
      where "Concept Has"(C.code, "LOINC System", '48018-6')
        and "Concept Has"(C.value as FHIR.CodeableConcept, "HGNC System", HgncId))

// 有沒有這個基因的檢測結果（不論結果是 Present、Absent 或 Indeterminate）。
define function "Gene Tested"(Obs List<FHIR.Observation>, HgncId String) returns Boolean:
  exists ("Variant Observations"(Obs, HgncId))

// 偵測到變異：結果為 LOINC LA9633-4 Present。
define function "Variant Present"(O FHIR.Observation) returns Boolean:
  "Concept Has"(O.value as FHIR.CodeableConcept, "LOINC System", 'LA9633-4')

// 沒有偵測到變異：結果為 LOINC LA9634-2 Absent。
define function "Variant Absent"(O FHIR.Observation) returns Boolean:
  "Concept Has"(O.value as FHIR.CodeableConcept, "LOINC System", 'LA9634-2')

// true：任一筆 Present。false：有檢測而且全部 Absent。null：沒有檢測，或沒有 Present 但有無法判定的結果。
define function "Variant Detected"(Obs List<FHIR.Observation>, HgncId String) returns Boolean:
  case
    when exists (("Variant Observations"(Obs, HgncId)) O where "Variant Present"(O)) then true
    when exists ("Variant Observations"(Obs, HgncId))
      and not exists (("Variant Observations"(Obs, HgncId)) O where not "Variant Absent"(O)) then false
    else null
  end

// 'mutated'：KRAS 或 NRAS 任一偵測到變異。
// 'wild-type'：KRAS 與 NRAS 都有檢測而且都沒有變異。
// null：其他情形，例如只檢測 KRAS 而且沒有變異。
define function "RAS Status"(Obs List<FHIR.Observation>) returns String:
  case
    when "Variant Detected"(Obs, 'HGNC:6407') is true or "Variant Detected"(Obs, 'HGNC:7989') is true then 'mutated'
    when "Variant Detected"(Obs, 'HGNC:6407') is false and "Variant Detected"(Obs, 'HGNC:7989') is false then 'wild-type'
    else null
  end

// 'mutated'：BRAF 偵測到變異。'wild-type'：有檢測而且沒有變異。null：其他情形。
define function "BRAF Status"(Obs List<FHIR.Observation>) returns String:
  case
    when "Variant Detected"(Obs, 'HGNC:1097') is true then 'mutated'
    when "Variant Detected"(Obs, 'HGNC:1097') is false then 'wild-type'
    else null
  end

// 變異類別：'SNV'、'DEL'、'INS'、'FUS'、'AMP'、'SKIP'，沒有時回傳 null。
define function "Variant Category"(O FHIR.Observation) returns String:
  "Code In System"("Component"(O, '83005-9').value as FHIR.CodeableConcept, "Variant Category System")

// 胺基酸變化的 pHGVS 字串。依序取 valueString、valueCodeableConcept 的第一個代碼、text。
define function "Amino Acid Change"(O FHIR.Observation) returns String:
  Coalesce(
    ("Component"(O, '48005-3').value as FHIR.string).value,
    "First Code"("Component"(O, '48005-3').value as FHIR.CodeableConcept),
    ("Component"(O, '48005-3').value as FHIR.CodeableConcept).text.value)

// ==========================================================================
// 只取值：PD-L1 CPS、CLDN18
// ==========================================================================

// PD-L1 綜合陽性分數（CPS），取有數值的最新一筆，保留 comparator。沒有時回傳 null。
define function "PD-L1 CPS"(Obs List<FHIR.Observation>) returns FHIR.Quantity:
  "Latest"(("With Code"(Obs, "Biomarker Code System", 'PDL1-CPS')) O where (O.value as FHIR.Quantity).value.value is not null).value as FHIR.Quantity

// CLDN18 中到強染色腫瘤細胞的百分比，取有數值的最新一筆。沒有時回傳 null。
define function "CLDN18 Percent"(Obs List<FHIR.Observation>) returns Decimal:
  ("Latest"(("With Code"(Obs, "Biomarker Code System", 'CLDN18-PCT')) O where (O.value as FHIR.Quantity).value.value is not null).value as FHIR.Quantity).value.value

// ==========================================================================
// 多專科團隊討論
// ==========================================================================

// 病人所有已完成的多專科團隊討論紀錄（type 含 LOINC 85231-9）。
define "Tumor Board Notes":
  [Composition] C
    where C.status.value in { 'final', 'amended' }
      and "Concept Has"(C.type, "LOINC System", '85231-9')

// 團隊討論日期：event.period.start，沒有時用 Composition.date。
define function "Discussion Date"(Note FHIR.Composition) returns Date:
  date from Coalesce(
    First(Note.event E where E.period."start".value is not null return E.period."start".value),
    Note.date.value)

// 指定團隊別的紀錄。TeamCode 是多專科團隊別代碼系統的代碼，例如 'GAS'。
define function "Notes Of Team"(Notes List<FHIR.Composition>, TeamCode String) returns List<FHIR.Composition>:
  Notes N
    where exists (N.event E where exists (E.code CC where "Concept Has"(CC, "Tumor Board Team System", TeamCode)))

// 團隊別相符，而且討論日期的年度等於 CalendarYear。
define function "Has Team Discussion In Year"(Notes List<FHIR.Composition>, TeamCode String, CalendarYear Integer) returns Boolean:
  exists (("Notes Of Team"(Notes, TeamCode)) N where year from "Discussion Date"(N) = CalendarYear)

// 紀錄有沒有指定代碼的段落。分期 21908-9，治療計畫 18776-5，討論內容 51848-0。
define function "Has Section"(Note FHIR.Composition, LoincCode String) returns Boolean:
  exists (Note.section S where "Concept Has"(S.code, "LOINC System", LoincCode))

// '0'：沒有紀錄。
// '1'：有紀錄，而且任一筆的分期、治療計畫、討論內容三段都有。
// '2'：有紀錄，沒有任何一筆三段齊全，而且任一筆只有分期與治療計畫。
// null：有紀錄但不屬於上述組合。
define function "Discussion Completeness"(Notes List<FHIR.Composition>) returns String:
  case
    when not exists (Notes) then '0'
    when exists (Notes N where "Has Section"(N, '21908-9') and "Has Section"(N, '18776-5') and "Has Section"(N, '51848-0')) then '1'
    when exists (Notes N where "Has Section"(N, '21908-9') and "Has Section"(N, '18776-5') and not "Has Section"(N, '51848-0')) then '2'
    else null
  end

// ==========================================================================
// 追蹤檢查
// ==========================================================================

// 病人所有已完成的 Procedure。
define "Completed Procedures":
  [Procedure] P
    where P.status.value = 'completed'

// 處置日期：performedDateTime，或 performedPeriod 的 start。
define function "Performed Date"(P FHIR.Procedure) returns Date:
  date from Coalesce(
    (P.performed as FHIR.dateTime).value,
    (P.performed as FHIR.Period)."start".value)

// 傳入的處置中，是否有任一筆的處置日期落在 FromDate 到 ToDate 之間（含起訖兩日）。
// 傳入的 Procs 由呼叫端先以各癌別實作指引的值集篩好。
define function "Any Performed Between"(Procs List<FHIR.Procedure>, FromDate Date, ToDate Date) returns Boolean:
  exists (Procs P where "Performed Date"(P) between FromDate and ToDate)
