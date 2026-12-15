/*
TWCRLFCommon：從台灣癌症登記長表 FHIR IG（TWCR_LF）的資源讀回長表原始申報值。

用途：國健署「癌症診療核心測量指標」直接以長表欄位的原始值定義條件（例如
「申報醫院原發部位手術方式(4.1.4) = 20~90」）。本 library 把「欄位序號 → profile →
元素路徑 → 原始值」的對應集中在一處，指標 library 只需要呼叫 "Field"。

資料形狀：一個長表個案 = 一份 lf-Composition-profile 的 Composition，各欄位資源由
Composition.section.entry 參照（1.1 由 Composition.author、5.3 與 5.4 由
Composition.subject 的 Patient 取得）。欄位資源以 meta.profile 辨識。

擴充方式：新增欄位時，在 "Supported Fields" 加上欄位序號，並在 "Field Raw" 的 case
加一行 when，選用下方既有的取值函式即可。

原始值的判讀規則見 IG 的 CQL 專章（cql.html）。
*/
library TWCRLFCommon version '0.8.0'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers

context Patient

// ==========================================================================
// 常數
// ==========================================================================

define "Profile Base": 'https://ig.fhir.tw/twcrlf/StructureDefinition/'
define "CodeSystem Base": 'https://ig.fhir.tw/twcrlf/CodeSystem/'
define "Raw Value Extension Url": 'https://ig.fhir.tw/twcrlf/StructureDefinition/lf-RegistryRawValue-extension'
define "Data Absent Reason Url": 'http://hl7.org/fhir/StructureDefinition/data-absent-reason'
// 腫瘤基礎 IG 的共同欄位：原發部位、組織型態與性態用 ICD-O-3，側性用 SNOMED CT。
define "ICD-O-3 System": 'http://terminology.hl7.org/CodeSystem/icd-o-3'
define "SNOMED CT System": 'http://snomed.info/sct'
define "Morphology Extension Url": 'https://ig.fhir.tw/oncology-base/StructureDefinition/histology-morphology-behavior'
define "Laterality Extension Url": 'https://ig.fhir.tw/oncology-base/StructureDefinition/laterality'
define "Hospital Identifier System": 'https://twcore.mohw.gov.tw/ig/twcore/CodeSystem/organization-identifier-tw'

// "Field" 支援的欄位序號，寫法同 115 年指標文件。
define "Supported Fields":
  { '1.1',
    '2.2', '2.3', '2.3.1', '2.3.2', '2.5', '2.6', '2.7', '2.8', '2.9', '2.10.1', '2.10.2', '2.11', '2.12',
    '2.13', '2.13.1', '2.13.2', '2.14', '2.15',
    '3.1', '3.2', '3.3', '3.4', '3.5', '3.6', '3.7', '3.8', '3.10', '3.11', '3.12', '3.13', '3.14',
    '3.17', '3.19', '3.21',
    '4.1', '4.1.1', '4.1.2', '4.1.3', '4.1.4', '4.1.4.1', '4.1.5', '4.1.5.1', '4.1.6', '4.1.7', '4.1.8',
    '4.1.9', '4.1.10',
    '4.2.1.1', '4.2.1.2', '4.2.1.3', '4.2.1.4', '4.2.1.5', '4.2.1.6', '4.2.1.8',
    '4.2.2.1', '4.2.2.2.1', '4.2.2.2.2', '4.2.2.2.3', '4.2.2.3.1', '4.2.2.3.2', '4.2.2.3.3',
    '4.2.3.1', '4.2.3.3.1', '4.2.3.3.2', '4.2.3.3.3',
    '4.3.1', '4.3.2', '4.3.3', '4.3.4', '4.3.5', '4.3.6', '4.3.7', '4.3.8', '4.3.9', '4.3.10', '4.3.11',
    '4.3.12', '4.3.13', '4.3.14', '4.3.15', '4.4', '4.5.1', '4.5.2',
    '5.2', '5.3', '5.4',
    'SSF1', 'SSF2', 'SSF3', 'SSF4', 'SSF5', 'SSF6', 'SSF7', 'SSF8', 'SSF9', 'SSF10' }

// ==========================================================================
// 個案
// ==========================================================================

// 本病人所有有效的長表個案。
define "Registry Cases":
  [Composition] C
    where C.status.value in { 'final', 'amended' }
      and exists (C.type.coding T where T.system.value = 'http://loinc.org' and T.code.value = '72134-0')
      and "Reference Matches"(C.subject.reference.value, 'Patient', Patient.id.value)

define "Patient Conditions": [Condition]
define "Patient Observations": [Observation]
define "Patient Procedures": [Procedure]
define "Known Organizations": [Organization]

// ==========================================================================
// 參照與 profile 判斷
// ==========================================================================

define function "Unversioned"(Ref String) returns String:
  ReplaceMatches(Ref, '/_history/[^/]*$', '')

// 相對參照（Condition/id）、絕對網址（…/Condition/id）、可帶 /_history/n，
// 以及 id 本身就是 UUID 時的 urn:uuid:id。
define function "Reference Matches"(Ref String, ResourceType String, ResourceId String) returns Boolean:
  if Ref is null then false
  else if ResourceId is null then false
  else "Unversioned"(Ref) = ResourceType + '/' + ResourceId
    or EndsWith("Unversioned"(Ref), '/' + ResourceType + '/' + ResourceId)
    or Ref = 'urn:uuid:' + ResourceId

define function "Is Entry"(C FHIR.Composition, ResourceType String, ResourceId String) returns Boolean:
  exists (C.section S
    where exists (S.entry E where "Reference Matches"(E.reference.value, ResourceType, ResourceId)))

// meta.profile 可帶版本（canonical|version）。
define function "Has Profile"(M FHIR.Meta, ProfileId String) returns Boolean:
  if M is null then false
  else exists (M.profile P
    where P.value = "Profile Base" + ProfileId
      or StartsWith(P.value, "Profile Base" + ProfileId + '|'))

define function "Case Conditions"(C FHIR.Composition, ProfileId String) returns List<FHIR.Condition>:
  "Patient Conditions" R
    where "Has Profile"(R.meta, ProfileId) and "Is Entry"(C, 'Condition', R.id.value)

define function "Case Observations"(C FHIR.Composition, ProfileId String) returns List<FHIR.Observation>:
  "Patient Observations" R
    where "Has Profile"(R.meta, ProfileId) and "Is Entry"(C, 'Observation', R.id.value)

define function "Case Procedures"(C FHIR.Composition, ProfileId String) returns List<FHIR.Procedure>:
  "Patient Procedures" R
    where "Has Profile"(R.meta, ProfileId) and "Is Entry"(C, 'Procedure', R.id.value)

// ==========================================================================
// 字串工具
// ==========================================================================

// 去除前後的半形空白與 tab。只由空白字元組成的值視為沒有值。
define function "Trimmed"(Raw String) returns String:
  if Raw is null then null
  else if Matches(Raw, '^[ \\t\\n\\r\\u000B\\f\\u001C-\\u001F\\u1680\\u2000-\\u2006\\u2008-\\u200A\\u2028\\u2029\\u205F\\u3000]*$') then null
  else ReplaceMatches(ReplaceMatches(Raw, '^[ \\t]+', ''), '[ \\t]+$', '')

// 同一欄位在同一個案只應有一個值。多筆資源的值互相矛盾時回傳 null，不任意挑一筆。
define function "Sole"(Values List<String>) returns String:
  if Count(distinct (Values V where V is not null)) = 1
    then First(Values V where V is not null)
  else null

define function "Zero Padded"(N Integer, Width Integer) returns String:
  if N is null then null
  else if N < 0 then null
  else if Length(ToString(N)) >= Width then ToString(N)
  else Substring('0000000000', 0, Width - Length(ToString(N))) + ToString(N)

// 數值乘上 Factor 後必須是非負整數，補零成 Width 碼。不是整數時回傳 null，不四捨五入。
define function "Number Raw"(N Decimal, Factor Decimal, Width Integer) returns String:
  if N is null then null
  else if N < 0.0 then null
  else if Abs(N * Factor - Round(N * Factor)) > 0.00001 then null
  else "Zero Padded"(Truncate(Round(N * Factor)), Width)

// ==========================================================================
// 取值：代碼
// ==========================================================================

// 代碼的原始值：優先取 TWCR_LF 代碼系統的 coding，其次是唯一的 coding，最後是 text
// （SSF 與其他分期系統的 profile 允許只填 text）。
define function "Concept Raw"(CC FHIR.CodeableConcept) returns String:
  if CC is null then null
  else Coalesce(
    First(CC.coding K where StartsWith(K.system.value, "CodeSystem Base") return K.code.value),
    if Count(CC.coding) = 1 then First(CC.coding).code.value else null,
    CC.text.value
  )

// 放射治療相關的位元加總欄位（例如 4.2.1.1：1 = T、2 = N，T 加 N 申報為 3）。
// 代碼系統只定義單一位元，組合值以多個 coding 表示，原始值為各代碼的總和。
define function "Bit Sum Raw"(CC FHIR.CodeableConcept) returns String:
  if CC is null then null
  else if Count(CC.coding K where StartsWith(K.system.value, "CodeSystem Base")) > 1
    then ToString(Sum(CC.coding K where StartsWith(K.system.value, "CodeSystem Base") return all ToInteger(K.code.value)))
  else "Concept Raw"(CC)

define function "Extension Concept"(Extensions List<FHIR.Extension>, ExtensionId String) returns FHIR.CodeableConcept:
  First(Extensions E
    where E.url.value = "Profile Base" + ExtensionId
    return E.value as FHIR.CodeableConcept)

// Quantity 或 CodeableConcept 的 Extension（放射劑量、治療次數）。
define function "Extension Value Raw"(Extensions List<FHIR.Extension>, ExtensionId String, Width Integer) returns String:
  First(Extensions E
    where E.url.value = "Profile Base" + ExtensionId
    return
      if E.value is FHIR.Quantity then "Number Raw"((E.value as FHIR.Quantity).value.value, 1.0, Width)
      else "Concept Raw"(E.value as FHIR.CodeableConcept))

define function "Nested Extensions"(Extensions List<FHIR.Extension>, OuterId String) returns List<FHIR.Extension>:
  flatten (Extensions E where E.url.value = "Profile Base" + OuterId return E.extension)

// ==========================================================================
// 取值：日期
// ==========================================================================

// 長表日期為 CCYYMMDD。讀取順序：
//   1. 元素上的 lf-RegistryRawValue-extension（原始字串，最優先）
//   2. 日期值：YYYY-MM-DD → CCYYMMDD，YYYY-MM → CCYYMM99，YYYY → CCYY9999
//   3. data-absent-reason：unknown → 99999999，not-applicable → 00000000，not-performed → 88888888
define function "Date Raw"(D FHIR.dateTime) returns String:
  if D is null then null
  else Coalesce(
    First(D.extension E where E.url.value = "Raw Value Extension Url" return (E.value as FHIR.string).value),
    "Date Value Raw"(D.value),
    "Absent Reason Raw"(First(D.extension E where E.url.value = "Data Absent Reason Url" return (E.value as FHIR.code).value))
  )

define function "Date Value Raw"(V DateTime) returns String:
  if V is null then null
  else "Zero Padded"(year from V, 4)
    + (if month from V is null then '99' else "Zero Padded"(month from V, 2))
    + (if month from V is null then '99'
       else if day from V is null then '99'
       else "Zero Padded"(day from V, 2))

define function "Absent Reason Raw"(Reason String) returns String:
  case Reason
    when 'unknown' then '99999999'
    when 'not-applicable' then '00000000'
    when 'not-performed' then '88888888'
    else null
  end

define function "Performed Start"(P FHIR.Procedure) returns FHIR.dateTime:
  if P.performed is FHIR.Period then (P.performed as FHIR.Period).start
  else P.performed as FHIR.dateTime

define function "Performed End"(P FHIR.Procedure) returns FHIR.dateTime:
  if P.performed is FHIR.Period then (P.performed as FHIR.Period)."end"
  else null

// ==========================================================================
// 取值：依資源型別
// ==========================================================================

define function "Condition Extension Code"(C FHIR.Composition, ProfileId String, ExtensionId String) returns String:
  "Sole"(("Case Conditions"(C, ProfileId)) R return all "Concept Raw"("Extension Concept"(R.extension, ExtensionId)))

// 2.6 原發部位：bodySite 的 ICD-O-3 部位碼（C50.4），長表原始值不含小數點（C504）。
define function "Primary Site Raw"(C FHIR.Composition) returns String:
  "Sole"(("Case Conditions"(C, 'lf-PrimaryCancer-profile')) R
    return all First((flatten (R.bodySite B return B.coding)) K
      where K.system.value = "ICD-O-3 System"
      return ReplaceMatches(K.code.value, '\\.', '')))

// 組織型態與性態：腫瘤基礎 IG 的 histology-morphology-behavior extension，ICD-O-3 形態碼（8500/3）。
define function "Morphology Code"(C FHIR.Composition) returns String:
  "Sole"(("Case Conditions"(C, 'lf-PrimaryCancer-profile')) R
    return all First((R.extension E where E.url.value = "Morphology Extension Url") X
      return First(((X.value as FHIR.CodeableConcept).coding) K
        where K.system.value = "ICD-O-3 System"
        return K.code.value)))

// 2.8 組織型態：形態碼斜線前的部分（8500）。
define function "Histology Raw"(C FHIR.Composition) returns String:
  if "Morphology Code"(C) is null then null
  else First(Split("Morphology Code"(C), '/'))

// 2.9 性態碼：形態碼斜線後的部分（3）。沒有斜線時回傳 null。
define function "Behavior Raw"(C FHIR.Composition) returns String:
  if "Morphology Code"(C) is null then null
  else if Count(Split("Morphology Code"(C), '/')) = 2 then Last(Split("Morphology Code"(C), '/'))
  else null

// 2.7 側性：腫瘤基礎 IG 的 laterality extension（SNOMED CT），與長表側性代碼一對一對應。
// 不在對照內的代碼回傳 null。
define function "Laterality Raw"(C FHIR.Composition) returns String:
  "Sole"(("Case Conditions"(C, 'lf-PrimaryCancer-profile')) R
    return all First((R.extension E where E.url.value = "Laterality Extension Url") X
      return First(((X.value as FHIR.CodeableConcept).coding) K
        where K.system.value = "SNOMED CT System"
        return "Laterality Code"(K.code.value))))

define function "Laterality Code"(SnomedCode String) returns String:
  case SnomedCode
    when '385432009' then '0'
    when '24028007' then '1'
    when '7771000' then '2'
    when '66459002' then '3'
    when '51440002' then '4'
    when '399488007' then '5'
    when '261665006' then '9'
    else null
  end

define function "Condition Onset Date"(C FHIR.Composition, ProfileId String) returns String:
  "Sole"(("Case Conditions"(C, ProfileId)) R
    return all "Date Raw"(
      if R.onset is FHIR.Period then (R.onset as FHIR.Period).start
      else R.onset as FHIR.dateTime))

define function "Observation Value Raw"(O FHIR.Observation, Factor Decimal, Width Integer) returns String:
  if O.value is FHIR.CodeableConcept then "Concept Raw"(O.value as FHIR.CodeableConcept)
  else if O.value is FHIR.Quantity then "Number Raw"((O.value as FHIR.Quantity).value.value, Factor, Width)
  else if O.value is FHIR.string then (O.value as FHIR.string).value
  else if O.value is FHIR.integer then "Zero Padded"((O.value as FHIR.integer).value, Width)
  else null

// 代碼型的 Observation 欄位。
define function "Observation Code"(C FHIR.Composition, ProfileId String) returns String:
  "Sole"(("Case Observations"(C, ProfileId)) R return all "Observation Value Raw"(R, 1.0, 1))

// 數值或特殊代碼的 Observation 欄位：valueQuantity 乘上 Factor 後補零成 Width 碼。
define function "Observation Number"(C FHIR.Composition, ProfileId String, Factor Decimal, Width Integer) returns String:
  "Sole"(("Case Observations"(C, ProfileId)) R return all "Observation Value Raw"(R, Factor, Width))

define function "Observation Method Code"(C FHIR.Composition, ProfileId String) returns String:
  "Sole"(("Case Observations"(C, ProfileId)) R return all "Concept Raw"(R.method))

define function "Procedure Code"(C FHIR.Composition, ProfileId String) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R return all "Concept Raw"(R.code))

define function "Procedure Bit Sum"(C FHIR.Composition, ProfileId String) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R return all "Bit Sum Raw"(R.code))

define function "Procedure Reason Code"(C FHIR.Composition, ProfileId String) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R return all "Concept Raw"(First(R.reasonCode)))

define function "Procedure Start Date"(C FHIR.Composition, ProfileId String) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R return all "Date Raw"("Performed Start"(R)))

define function "Procedure End Date"(C FHIR.Composition, ProfileId String) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R return all "Date Raw"("Performed End"(R)))

define function "Procedure Extension Code"(C FHIR.Composition, ProfileId String, ExtensionId String) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R return all "Concept Raw"("Extension Concept"(R.extension, ExtensionId)))

define function "Procedure Extension Bit Sum"(C FHIR.Composition, ProfileId String, ExtensionId String) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R return all "Bit Sum Raw"("Extension Concept"(R.extension, ExtensionId)))

define function "Procedure Nested Bit Sum"(C FHIR.Composition, ProfileId String, OuterId String, InnerId String) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R
    return all "Bit Sum Raw"("Extension Concept"("Nested Extensions"(R.extension, OuterId), InnerId)))

define function "Procedure Nested Value"(C FHIR.Composition, ProfileId String, OuterId String, InnerId String, Width Integer) returns String:
  "Sole"(("Case Procedures"(C, ProfileId)) R
    return all "Extension Value Raw"("Nested Extensions"(R.extension, OuterId), InnerId, Width))

// 1.1 申報醫院代碼：Composition.author 參照的 Organization 的醫事機構代碼。
define function "Reporting Hospital Code"(C FHIR.Composition) returns String:
  "Sole"("Known Organizations" O
    where exists (C.author A where "Reference Matches"(A.reference.value, 'Organization', O.id.value))
    return all Coalesce(
      First(O.identifier I where I.system.value = "Hospital Identifier System" return I.value.value),
      if Count(O.identifier) = 1 then First(O.identifier).value.value else null
    ))

// 5.3 最後聯絡或死亡日期：Patient 的 lf-LastContactOrDeath-extension。
define "Last Contact Or Death Raw":
  First(Patient.extension E
    where E.url.value = "Profile Base" + 'lf-LastContactOrDeath-extension'
    return "Date Raw"(E.value as FHIR.dateTime))

// 5.4 生存狀態：長表原始值 0 = 死亡、1 = 存活，方向與 deceasedBoolean 相反。
define "Vital Status Raw":
  if Patient.deceased is FHIR.boolean then
    (if (Patient.deceased as FHIR.boolean).value then '0' else '1')
  else if Patient.deceased is FHIR.dateTime then '0'
  else null

// ==========================================================================
// 欄位對照
// ==========================================================================

define function "Field Raw"(C FHIR.Composition, FieldNo String) returns String:
  case FieldNo
    // ---- 1 個案確認
    when '1.1' then "Reporting Hospital Code"(C)
    // ---- 2 癌症確認
    when '2.2' then "Sole"(("Case Conditions"(C, 'lf-Condition-profile')) R return all "Concept Raw"(R.code))
    when '2.3' then "Condition Extension Code"(C, 'lf-Condition-profile', 'lf-ClassOfCase-extension')
    when '2.3.1' then "Condition Extension Code"(C, 'lf-Condition-profile', 'lf-ClassOfDiaSta-extension')
    when '2.3.2' then "Condition Extension Code"(C, 'lf-Condition-profile', 'lf-ClassOfTreatSta-extension')
    when '2.5' then "Condition Onset Date"(C, 'lf-DateOfDiaCondition-profile')
    when '2.6' then "Primary Site Raw"(C)
    when '2.7' then "Laterality Raw"(C)
    when '2.8' then "Histology Raw"(C)
    when '2.9' then "Behavior Raw"(C)
    when '2.10.1' then "Observation Code"(C, 'lf-GradeCli-profile')
    when '2.10.2' then "Observation Code"(C, 'lf-GradePath-profile')
    when '2.11' then "Sole"(("Case Conditions"(C, 'lf-Condition-profile')) R
      return all "Concept Raw"(First(First(R.evidence).code)))
    when '2.12' then "Condition Onset Date"(C, 'lf-DateOfFirMicroConfirm-profile')
    when '2.13' then "Observation Number"(C, 'lf-TumorSize-profile', 1.0, 3)
    when '2.13.1' then "Observation Code"(C, 'lf-PerInv-profile')
    when '2.13.2' then "Observation Code"(C, 'lf-LymVasInv-profile')
    when '2.14' then "Observation Number"(C, 'lf-RegLymNodesExa-profile', 1.0, 2)
    when '2.15' then "Observation Number"(C, 'lf-RegLymNodesPos-profile', 1.0, 2)
    // ---- 3 癌症最初診斷期別
    when '3.1' then "Procedure Start Date"(C, 'lf-SurDiaAndStagingProc-profile')
    when '3.2' then "Procedure Code"(C, 'lf-SurDiaAndStagingProcAtOthFac-profile')
    when '3.3' then "Procedure Code"(C, 'lf-SurDiaAndStagingProc-profile')
    when '3.4' then "Observation Code"(C, 'lf-CliT-profile')
    when '3.5' then "Observation Code"(C, 'lf-CliN-profile')
    when '3.6' then "Observation Code"(C, 'lf-CliM-profile')
    when '3.7' then "Observation Code"(C, 'lf-CliStage-profile')
    when '3.8' then "Observation Code"(C, 'lf-CliStageDes-profile')
    when '3.10' then "Observation Code"(C, 'lf-PathT-profile')
    when '3.11' then "Observation Code"(C, 'lf-PathN-profile')
    when '3.12' then "Observation Code"(C, 'lf-PathM-profile')
    when '3.13' then "Observation Code"(C, 'lf-PathStage-profile')
    when '3.14' then "Observation Code"(C, 'lf-PathStageDes-profile')
    when '3.17' then "Observation Method Code"(C, 'lf-CliOthStaging-profile')
    when '3.19' then "Observation Code"(C, 'lf-CliOthStaging-profile')
    when '3.21' then "Observation Code"(C, 'lf-PathOthStaging-profile')
    // ---- 4.1 手術
    when '4.1' then "Procedure Start Date"(C, 'lf-FirCouOfTreatment-profile')
    when '4.1.1' then "Procedure Start Date"(C, 'lf-FirSurProc-profile')
    when '4.1.2' then "Procedure Start Date"(C, 'lf-SurProcOfPriSite-profile')
    when '4.1.3' then "Procedure Code"(C, 'lf-SurProcOfPriSiteAtOthFac-profile')
    when '4.1.4' then "Procedure Code"(C, 'lf-SurProcOfPriSite-profile')
    when '4.1.4.1' then "Procedure Code"(C, 'lf-MiniInvSur-profile')
    when '4.1.5' then "Observation Code"(C, 'lf-SurMarOfPriSite-profile')
    // 切緣距離的長表單位是 0.1 mm，profile 的 valueQuantity 單位是 mm。
    when '4.1.5.1' then "Observation Number"(C, 'lf-SurMarDisOfPriSite-profile', 10.0, 3)
    when '4.1.6' then "Procedure Code"(C, 'lf-ScoOfRegLymNodeSurAtOthFac-profile')
    when '4.1.7' then "Procedure Code"(C, 'lf-ScoOfRegLymNodeSur-profile')
    when '4.1.8' then "Procedure Code"(C, 'lf-SurProcOthSiteAtOthFac-profile')
    when '4.1.9' then "Procedure Code"(C, 'lf-SurProcOthSite-profile')
    when '4.1.10' then "Procedure Reason Code"(C, 'lf-ReaForNoSurOfPriSite-profile')
    // ---- 4.2 放射治療
    when '4.2.1.1' then "Procedure Extension Bit Sum"(C, 'lf-RT-profile', 'lf-RTTarSum-extension')
    when '4.2.1.2' then "Procedure Bit Sum"(C, 'lf-RT-profile')
    when '4.2.1.3' then "Procedure Start Date"(C, 'lf-RT-profile')
    when '4.2.1.4' then "Procedure End Date"(C, 'lf-RT-profile')
    when '4.2.1.5' then "Procedure Bit Sum"(C, 'lf-SeqOfRadAndSur-profile')
    when '4.2.1.6' then "Procedure Bit Sum"(C, 'lf-SeqOfLocTherAndSysTher-profile')
    when '4.2.1.8' then "Procedure Extension Code"(C, 'lf-RT-profile', 'lf-RTSta-extension')
    when '4.2.2.1' then "Procedure Bit Sum"(C, 'lf-EBRTTech-profile')
    when '4.2.2.2.1' then "Procedure Nested Bit Sum"(C, 'lf-EBRTTech-profile', 'lf-CTVH-extension', 'lf-TarOfCTVH-extension')
    when '4.2.2.2.2' then "Procedure Nested Value"(C, 'lf-EBRTTech-profile', 'lf-CTVH-extension', 'lf-DoseToCTVH-extension', 5)
    when '4.2.2.2.3' then "Procedure Nested Value"(C, 'lf-EBRTTech-profile', 'lf-CTVH-extension', 'lf-NumOfFracToCTVH-extension', 2)
    when '4.2.2.3.1' then "Procedure Nested Bit Sum"(C, 'lf-EBRTTech-profile', 'lf-CTVL-extension', 'lf-TarOfCTVL-extension')
    when '4.2.2.3.2' then "Procedure Nested Value"(C, 'lf-EBRTTech-profile', 'lf-CTVL-extension', 'lf-DoseToCTVL-extension', 5)
    when '4.2.2.3.3' then "Procedure Nested Value"(C, 'lf-EBRTTech-profile', 'lf-CTVL-extension', 'lf-NumOfFracToCTVL-extension', 2)
    when '4.2.3.1' then "Procedure Bit Sum"(C, 'lf-OthRT-profile')
    when '4.2.3.3.1' then "Procedure Nested Bit Sum"(C, 'lf-OthRT-profile', 'lf-OtherRT-extension', 'lf-TarOfOthRT-extension')
    when '4.2.3.3.2' then "Procedure Nested Value"(C, 'lf-OthRT-profile', 'lf-OtherRT-extension', 'lf-DoseToOthRT-extension', 5)
    when '4.2.3.3.3' then "Procedure Nested Value"(C, 'lf-OthRT-profile', 'lf-OtherRT-extension', 'lf-NumOfFracToOthRT-extension', 2)
    // ---- 4.3 全身性治療、4.4 緩和照護、4.5 其他治療
    when '4.3.1' then "Procedure Start Date"(C, 'lf-SysTherapy-profile')
    when '4.3.2' then "Procedure Code"(C, 'lf-ChemAtOthFac-profile')
    when '4.3.3' then "Procedure Code"(C, 'lf-Chem-profile')
    when '4.3.4' then "Procedure Start Date"(C, 'lf-Chem-profile')
    when '4.3.5' then "Procedure Code"(C, 'lf-HorSteTherapyAtOthFac-profile')
    when '4.3.6' then "Procedure Code"(C, 'lf-HorSteTherapy-profile')
    when '4.3.7' then "Procedure Start Date"(C, 'lf-HorSteTherapy-profile')
    when '4.3.8' then "Procedure Code"(C, 'lf-ImmuAtOthFac-profile')
    when '4.3.9' then "Procedure Code"(C, 'lf-Immu-profile')
    when '4.3.10' then "Procedure Start Date"(C, 'lf-Immu-profile')
    when '4.3.11' then "Procedure Code"(C, 'lf-HemTransEndProcedure-profile')
    when '4.3.12' then "Procedure Start Date"(C, 'lf-HemTransEndProcedure-profile')
    when '4.3.13' then "Procedure Code"(C, 'lf-TarTherapyAtOthFac-profile')
    when '4.3.14' then "Procedure Code"(C, 'lf-TarTherapy-profile')
    when '4.3.15' then "Procedure Start Date"(C, 'lf-TarTherapy-profile')
    when '4.4' then "Procedure Code"(C, 'lf-PalCare-profile')
    when '4.5.1' then "Procedure Code"(C, 'lf-OthTreatment-profile')
    when '4.5.2' then "Procedure Start Date"(C, 'lf-OthTreatment-profile')
    // ---- 5 結果
    when '5.2' then "Observation Code"(C, 'lf-FirRecur-profile')
    when '5.3' then "Last Contact Or Death Raw"
    when '5.4' then "Vital Status Raw"
    // ---- 8 癌症部位特定因子
    when 'SSF1' then "Observation Code"(C, 'lf-SSF1-profile')
    when 'SSF2' then "Observation Code"(C, 'lf-SSF2-profile')
    when 'SSF3' then "Observation Code"(C, 'lf-SSF3-profile')
    when 'SSF4' then "Observation Code"(C, 'lf-SSF4-profile')
    when 'SSF5' then "Observation Code"(C, 'lf-SSF5-profile')
    when 'SSF6' then "Observation Code"(C, 'lf-SSF6-profile')
    when 'SSF7' then "Observation Code"(C, 'lf-SSF7-profile')
    when 'SSF8' then "Observation Code"(C, 'lf-SSF8-profile')
    when 'SSF9' then "Observation Code"(C, 'lf-SSF9-profile')
    when 'SSF10' then "Observation Code"(C, 'lf-SSF10-profile')
    else null
  end

// 個案 C 指定欄位的長表原始值。查不到（欄位不支援、資源不存在、沒有值）回傳 null。
// 只去除前後空白，其他不變。
define function "Field"(C FHIR.Composition, fieldNo String) returns String:
  "Trimmed"("Field Raw"(C, fieldNo))

// 除錯與測試用：個案所有支援欄位的原始值。
define function "All Fields"(C FHIR.Composition) returns List<Tuple { field String, value String }>:
  "Supported Fields" F
    return all Tuple { field: F, value: "Field"(C, F) }

// ==========================================================================
// 原始值的判讀
// ==========================================================================

// 只接受實際存在的 CCYYMMDD。00000000、88888888、99999999、月或日不詳（00、99）、
// 不存在的日期（例如 20250231）一律回傳 null。
define function "Registry Date"(raw String) returns Date:
  if "Trimmed"(raw) is null then null
  else if not Matches("Trimmed"(raw), '^[0-9]{4}(0[1-9]|1[0-2])(0[1-9]|[12][0-9]|3[01])$') then null
  else "Checked Date"(
    ToInteger(Substring("Trimmed"(raw), 0, 4)),
    ToInteger(Substring("Trimmed"(raw), 4, 2)),
    ToInteger(Substring("Trimmed"(raw), 6, 2))
  )

define function "Checked Date"(Y Integer, M Integer, D Integer) returns Date:
  if Y < 1 then null
  else if D > "Days In Month"(Y, M) then null
  else Date(Y, M, D)

define function "Days In Month"(CalendarYear Integer, CalendarMonth Integer) returns Integer:
  case
    when CalendarMonth in { 4, 6, 9, 11 } then 30
    when CalendarMonth = 2 then
      if (CalendarYear mod 4 = 0 and CalendarYear mod 100 != 0) or CalendarYear mod 400 = 0 then 29 else 28
    else 31
  end

// 日或月不詳的日期所涵蓋的範圍。完整日期回傳只含當日的區間，CCYYMM99（日不詳）回傳該月
// 第一天到最後一天，CCYY9999（月日不詳）回傳該年 1 月 1 日到 12 月 31 日。
// 其他寫法（00000000、88888888、99999999、不存在的日期、月不詳而日已知）回傳 null。
define function "Registry Date Interval"(raw String) returns Interval<Date>:
  if "Trimmed"(raw) is null then null
  else if "Trimmed"(raw) = '99999999' then null
  else if "Registry Date"(raw) is not null then Interval["Registry Date"(raw), "Registry Date"(raw)]
  else if Matches("Trimmed"(raw), '^[0-9]{4}(0[1-9]|1[0-2])99$') then
    "Month Interval"(ToInteger(Substring("Trimmed"(raw), 0, 4)), ToInteger(Substring("Trimmed"(raw), 4, 2)))
  else if Matches("Trimmed"(raw), '^[0-9]{4}9999$') then
    "Year Interval"(ToInteger(Substring("Trimmed"(raw), 0, 4)))
  else null

define function "Month Interval"(Y Integer, M Integer) returns Interval<Date>:
  if Y < 1 then null
  else Interval[Date(Y, M, 1), Date(Y, M, "Days In Month"(Y, M))]

define function "Year Interval"(Y Integer) returns Interval<Date>:
  if Y < 1 then null
  else Interval[Date(Y, 1, 1), Date(Y, 12, 31)]

// 只接受純半形數字（最多 9 碼，避免整數溢位）。
define function "Registry Integer"(raw String) returns Integer:
  if "Trimmed"(raw) is null then null
  else if Matches("Trimmed"(raw), '^[0-9]{1,9}$') then ToInteger("Trimmed"(raw))
  else null

// 期別組合的主期別：第一碼 0 到 4（1B → 1，3A → 3，0、0A、0IS → 0）。
// 888（不適用）、999（不詳）、BBB、OC、空白與其他值回傳 null。
define function "Stage Major"(raw String) returns Integer:
  if "Trimmed"(raw) is null then null
  else if Matches("Trimmed"(raw), '^[0-4][0-9A-Za-z]{0,3}$') then ToInteger(Substring("Trimmed"(raw), 0, 1))
  else null

// 兩碼數字代碼落在 Low 到 High（含兩端）。指標文件以「20~90」這類範圍表示手術方式等
// 代碼的區間。只接受恰好兩碼的半形數字，其他寫法（空白、2E、2M 這類英數代碼、三碼）
// 一律回傳 false，由呼叫端另外列舉。這個函式不分欄位，手術方式以外的欄位也在用，
// 所以不在這裡轉換三碼手術代碼。原發部位手術方式（4.1.3、4.1.4）請改用
// "Surgery Code Between"。
define function "Two Digit Code Between"(raw String, Low Integer, High Integer) returns Boolean:
  Coalesce(
    Matches("Trimmed"(raw), '^[0-9]{2}$')
      and "Registry Integer"(raw) between Low and High,
    false)

// ==========================================================================
// 原發部位手術方式：三碼代碼轉成兩碼
// ==========================================================================
//
// 摘錄手冊 114 年版把原發部位手術方式（4.1.3、4.1.4）改為三碼，指標文件的條件仍以兩碼
// 書寫。這裡依 ConceptMap lf-SurProcOfPriSite-3to2-conceptmap 與
// lf-OthSurProcOfPriSite-3to2-conceptmap 把三碼轉成兩碼再比對。同一個三碼代碼在不同部位
// 代表不同術式，所以轉換一定要有原發部位。下面的對應表由 tools/surgery-codes/gen.py
// 產生，內容與 ConceptMap 逐筆相同（tools/cql-test 有測試比對），請勿手改。
// 此對應為本系列依摘錄手冊的編碼結構整理，未經主管機關確認，主管機關如公告正式對照以其為準。
// 沒有可對應術式的代碼也列在表中，target 為 null。

// 原發部位（ICD-O-3 部位碼，C504 或 C50.4）所屬的手術代碼部位分組，代碼同
// CodeSystem lf-SurgerySiteGroup-codesystem。造血與淋巴系統腫瘤依組織型態歸類的規則
// 沒有實作，這類個案的手術方式固定為 980，不影響轉換結果。
define function "Surgery Site Group"(primarySite String) returns String:
  case
    when "Trimmed"(primarySite) is null then null
    when not Matches(ReplaceMatches("Trimmed"(primarySite), '\\.', ''), '^C[0-9]{2}[0-9]?$') then null
    else
      case
        when Matches("Site Digits"(primarySite), '^(00|01|02|03|04|05|06).*') then 'oral'
        when Matches("Site Digits"(primarySite), '^(07|08).*') then 'salivary'
        when Matches("Site Digits"(primarySite), '^(09|10|11|12|13|140).*') then 'pharynx'
        when Matches("Site Digits"(primarySite), '^15.*') then 'esophagus'
        when Matches("Site Digits"(primarySite), '^16.*') then 'stomach'
        when Matches("Site Digits"(primarySite), '^18.*') then 'colon'
        when Matches("Site Digits"(primarySite), '^19.*') then 'rectosigmoid'
        when Matches("Site Digits"(primarySite), '^20.*') then 'rectum'
        when Matches("Site Digits"(primarySite), '^21.*') then 'anus'
        when Matches("Site Digits"(primarySite), '^22.*') then 'liver'
        when Matches("Site Digits"(primarySite), '^25.*') then 'pancreas'
        when Matches("Site Digits"(primarySite), '^32.*') then 'larynx'
        when Matches("Site Digits"(primarySite), '^34.*') then 'lung'
        when Matches("Site Digits"(primarySite), '^(40|41|47|49).*') then 'bone-soft-tissue'
        when Matches("Site Digits"(primarySite), '^422.*') then 'spleen'
        when Matches("Site Digits"(primarySite), '^42.*') then 'hematopoietic'
        when Matches("Site Digits"(primarySite), '^44.*') then 'skin'
        when Matches("Site Digits"(primarySite), '^50.*') then 'breast'
        when Matches("Site Digits"(primarySite), '^53.*') then 'cervix'
        when Matches("Site Digits"(primarySite), '^(54|55).*') then 'corpus-uteri'
        when Matches("Site Digits"(primarySite), '^56.*') then 'ovary'
        when Matches("Site Digits"(primarySite), '^61.*') then 'prostate'
        when Matches("Site Digits"(primarySite), '^62.*') then 'testis'
        when Matches("Site Digits"(primarySite), '^(64|65|66).*') then 'kidney'
        when Matches("Site Digits"(primarySite), '^67.*') then 'bladder'
        when Matches("Site Digits"(primarySite), '^(70|71|72).*') then 'brain-cns'
        when Matches("Site Digits"(primarySite), '^73.*') then 'thyroid'
        when Matches("Site Digits"(primarySite), '^77.*') then 'lymph-nodes'
        when Matches("Site Digits"(primarySite), '^(76|80).*') then 'unknown'
        else 'other'
      end
  end

// 部位碼去掉 C 與小數點後的數字（C50.4 → 504）。
define function "Site Digits"(primarySite String) returns String:
  ReplaceMatches(ReplaceMatches("Trimmed"(primarySite), '\\.', ''), '^C', '')

// 手術方式代碼轉成兩碼：兩碼原樣回傳（含 2E、2M 這類英數代碼），三碼依部位分組查表，
// 查不到（沒有部位、部位分組沒有這個代碼、前一版沒有可對應的術式）回傳 null。
define function "Surgery Two Digit Code"(raw String, primarySite String) returns String:
  case
    when "Trimmed"(raw) is null then null
    when Length("Trimmed"(raw)) = 2 then "Trimmed"(raw)
    when Length("Trimmed"(raw)) = 3 then
      First("Surgery Code Map" M
        where M.site = "Surgery Site Group"(primarySite) and M.code = "Trimmed"(raw)
        return M.target)
    else null
  end

// 個案的手術方式欄位（'4.1.3' 或 '4.1.4'）轉成兩碼，部位取個案的原發部位（2.6）。
define function "Case Surgery Two Digit Code"(C FHIR.Composition, fieldNo String) returns String:
  "Surgery Two Digit Code"("Field"(C, fieldNo), "Primary Site Raw"(C))

// 個案的手術方式欄位落在 Low 到 High（含兩端），兩碼與三碼申報都適用。
// 兩碼個案的結果與 "Two Digit Code Between"("Field"(C, fieldNo), Low, High) 相同。
define function "Surgery Code Between"(C FHIR.Composition, fieldNo String, Low Integer, High Integer) returns Boolean:
  "Two Digit Code Between"("Case Surgery Two Digit Code"(C, fieldNo), Low, High)

// BEGIN GENERATED surgery-code-map
define "Surgery Code Map":
  {
    Tuple { site: 'anus', code: '000', target: '00' }, Tuple { site: 'anus', code: '100', target: '10' },
    Tuple { site: 'anus', code: '120', target: '12' }, Tuple { site: 'anus', code: '150', target: '15' },
    Tuple { site: 'anus', code: '200', target: '20' }, Tuple { site: 'anus', code: '220', target: '22' },
    Tuple { site: 'anus', code: '260', target: '26' }, Tuple { site: 'anus', code: '270', target: '27' },
    Tuple { site: 'anus', code: '600', target: '60' }, Tuple { site: 'anus', code: '610', target: '61' },
    Tuple { site: 'anus', code: '620', target: '62' }, Tuple { site: 'anus', code: '630', target: '63' },
    Tuple { site: 'anus', code: '900', target: '90' }, Tuple { site: 'anus', code: '990', target: '99' },
    Tuple { site: 'bladder', code: '000', target: '00' }, Tuple { site: 'bladder', code: '100', target: '10' },
    Tuple { site: 'bladder', code: '110', target: '11' }, Tuple { site: 'bladder', code: '120', target: '12' },
    Tuple { site: 'bladder', code: '130', target: '13' }, Tuple { site: 'bladder', code: '140', target: '14' },
    Tuple { site: 'bladder', code: '150', target: '15' }, Tuple { site: 'bladder', code: '160', target: '16' },
    Tuple { site: 'bladder', code: '200', target: '20' }, Tuple { site: 'bladder', code: '210', target: '21' },
    Tuple { site: 'bladder', code: '220', target: '22' }, Tuple { site: 'bladder', code: '230', target: '23' },
    Tuple { site: 'bladder', code: '240', target: '24' }, Tuple { site: 'bladder', code: '250', target: '25' },
    Tuple { site: 'bladder', code: '260', target: '26' }, Tuple { site: 'bladder', code: '270', target: '27' },
    Tuple { site: 'bladder', code: '300', target: '30' }, Tuple { site: 'bladder', code: '500', target: '50' },
    Tuple { site: 'bladder', code: '600', target: '60' }, Tuple { site: 'bladder', code: '610', target: '61' },
    Tuple { site: 'bladder', code: '620', target: '62' }, Tuple { site: 'bladder', code: '630', target: '63' },
    Tuple { site: 'bladder', code: '640', target: '64' }, Tuple { site: 'bladder', code: '700', target: '70' },
    Tuple { site: 'bladder', code: '710', target: '71' }, Tuple { site: 'bladder', code: '720', target: '72' },
    Tuple { site: 'bladder', code: '730', target: '73' }, Tuple { site: 'bladder', code: '740', target: '74' },
    Tuple { site: 'bladder', code: '800', target: '80' }, Tuple { site: 'bladder', code: '900', target: '90' },
    Tuple { site: 'bladder', code: '990', target: '99' }, Tuple { site: 'bone-soft-tissue', code: '000', target: '00' },
    Tuple { site: 'bone-soft-tissue', code: '150', target: '15' }, Tuple { site: 'bone-soft-tissue', code: '190', target: '19' },
    Tuple { site: 'bone-soft-tissue', code: '250', target: '25' }, Tuple { site: 'bone-soft-tissue', code: '260', target: '26' },
    Tuple { site: 'bone-soft-tissue', code: '300', target: '30' }, Tuple { site: 'bone-soft-tissue', code: '400', target: '40' },
    Tuple { site: 'bone-soft-tissue', code: '410', target: '41' }, Tuple { site: 'bone-soft-tissue', code: '420', target: '42' },
    Tuple { site: 'bone-soft-tissue', code: '500', target: '50' }, Tuple { site: 'bone-soft-tissue', code: '510', target: '51' },
    Tuple { site: 'bone-soft-tissue', code: '520', target: '52' }, Tuple { site: 'bone-soft-tissue', code: '530', target: '53' },
    Tuple { site: 'bone-soft-tissue', code: '540', target: '54' }, Tuple { site: 'bone-soft-tissue', code: '900', target: '90' },
    Tuple { site: 'bone-soft-tissue', code: '990', target: '99' }, Tuple { site: 'brain-cns', code: '000', target: '00' },
    Tuple { site: 'brain-cns', code: '100', target: '10' }, Tuple { site: 'brain-cns', code: '200', target: '20' },
    Tuple { site: 'brain-cns', code: '210', target: '21' }, Tuple { site: 'brain-cns', code: '220', target: '22' },
    Tuple { site: 'brain-cns', code: '300', target: '30' }, Tuple { site: 'brain-cns', code: '400', target: '40' },
    Tuple { site: 'brain-cns', code: '550', target: '55' }, Tuple { site: 'brain-cns', code: '900', target: '90' },
    Tuple { site: 'brain-cns', code: '990', target: '99' }, Tuple { site: 'breast', code: '000', target: '00' },
    Tuple { site: 'breast', code: '200', target: '20' }, Tuple { site: 'breast', code: '210', target: '22' },
    Tuple { site: 'breast', code: '215', target: '22' }, Tuple { site: 'breast', code: '240', target: '23' },
    Tuple { site: 'breast', code: '290', target: '21' }, Tuple { site: 'breast', code: '300', target: '40' },
    Tuple { site: 'breast', code: '310', target: '41' }, Tuple { site: 'breast', code: '311', target: '43' },
    Tuple { site: 'breast', code: '312', target: '44' }, Tuple { site: 'breast', code: '313', target: '45' },
    Tuple { site: 'breast', code: '314', target: '46' }, Tuple { site: 'breast', code: '320', target: '42' },
    Tuple { site: 'breast', code: '321', target: '47' }, Tuple { site: 'breast', code: '322', target: '48' },
    Tuple { site: 'breast', code: '323', target: '49' }, Tuple { site: 'breast', code: '324', target: '75' },
    Tuple { site: 'breast', code: '400', target: '30' }, Tuple { site: 'breast', code: '410', target: '30' },
    Tuple { site: 'breast', code: '411', target: '30' }, Tuple { site: 'breast', code: '412', target: '30' },
    Tuple { site: 'breast', code: '413', target: '30' }, Tuple { site: 'breast', code: '414', target: '30' },
    Tuple { site: 'breast', code: '420', target: '30' }, Tuple { site: 'breast', code: '421', target: '30' },
    Tuple { site: 'breast', code: '422', target: '30' }, Tuple { site: 'breast', code: '423', target: '30' },
    Tuple { site: 'breast', code: '424', target: '30' }, Tuple { site: 'breast', code: '500', target: null as String },
    Tuple { site: 'breast', code: '510', target: null as String }, Tuple { site: 'breast', code: '520', target: null as String },
    Tuple { site: 'breast', code: '530', target: null as String }, Tuple { site: 'breast', code: '540', target: null as String },
    Tuple { site: 'breast', code: '550', target: null as String }, Tuple { site: 'breast', code: '560', target: null as String },
    Tuple { site: 'breast', code: '570', target: null as String }, Tuple { site: 'breast', code: '580', target: null as String },
    Tuple { site: 'breast', code: '590', target: null as String }, Tuple { site: 'breast', code: '600', target: '40' },
    Tuple { site: 'breast', code: '610', target: '41' }, Tuple { site: 'breast', code: '620', target: '42' },
    Tuple { site: 'breast', code: '630', target: null as String }, Tuple { site: 'breast', code: '640', target: '43' },
    Tuple { site: 'breast', code: '650', target: '44' }, Tuple { site: 'breast', code: '660', target: '45' },
    Tuple { site: 'breast', code: '670', target: '46' }, Tuple { site: 'breast', code: '680', target: '47' },
    Tuple { site: 'breast', code: '690', target: '48' }, Tuple { site: 'breast', code: '700', target: '60' },
    Tuple { site: 'breast', code: '710', target: '61' }, Tuple { site: 'breast', code: '720', target: '62' },
    Tuple { site: 'breast', code: '730', target: '49' }, Tuple { site: 'breast', code: '740', target: '75' },
    Tuple { site: 'breast', code: '760', target: '76' }, Tuple { site: 'breast', code: '800', target: '80' },
    Tuple { site: 'breast', code: '900', target: '90' }, Tuple { site: 'breast', code: '990', target: '99' },
    Tuple { site: 'cervix', code: '000', target: '00' }, Tuple { site: 'cervix', code: '100', target: '10' },
    Tuple { site: 'cervix', code: '110', target: '11' }, Tuple { site: 'cervix', code: '120', target: '12' },
    Tuple { site: 'cervix', code: '130', target: '13' }, Tuple { site: 'cervix', code: '140', target: '14' },
    Tuple { site: 'cervix', code: '150', target: '15' }, Tuple { site: 'cervix', code: '160', target: '16' },
    Tuple { site: 'cervix', code: '200', target: '20' }, Tuple { site: 'cervix', code: '210', target: '21' },
    Tuple { site: 'cervix', code: '220', target: '22' }, Tuple { site: 'cervix', code: '230', target: '23' },
    Tuple { site: 'cervix', code: '240', target: '24' }, Tuple { site: 'cervix', code: '250', target: '25' },
    Tuple { site: 'cervix', code: '260', target: '26' }, Tuple { site: 'cervix', code: '270', target: '27' },
    Tuple { site: 'cervix', code: '280', target: '28' }, Tuple { site: 'cervix', code: '290', target: '29' },
    Tuple { site: 'cervix', code: '300', target: '30' }, Tuple { site: 'cervix', code: '400', target: '40' },
    Tuple { site: 'cervix', code: '500', target: '50' }, Tuple { site: 'cervix', code: '510', target: '51' },
    Tuple { site: 'cervix', code: '520', target: '52' }, Tuple { site: 'cervix', code: '530', target: '53' },
    Tuple { site: 'cervix', code: '540', target: '54' }, Tuple { site: 'cervix', code: '5T0', target: '5T' },
    Tuple { site: 'cervix', code: '600', target: '60' }, Tuple { site: 'cervix', code: '610', target: '61' },
    Tuple { site: 'cervix', code: '620', target: '62' }, Tuple { site: 'cervix', code: '700', target: '70' },
    Tuple { site: 'cervix', code: '710', target: '71' }, Tuple { site: 'cervix', code: '720', target: '72' },
    Tuple { site: 'cervix', code: '730', target: '73' }, Tuple { site: 'cervix', code: '740', target: '74' },
    Tuple { site: 'cervix', code: '900', target: '90' }, Tuple { site: 'cervix', code: '990', target: '99' },
    Tuple { site: 'colon', code: '000', target: '00' }, Tuple { site: 'colon', code: '100', target: '10' },
    Tuple { site: 'colon', code: '120', target: '10' }, Tuple { site: 'colon', code: '200', target: '20' },
    Tuple { site: 'colon', code: '220', target: '22' }, Tuple { site: 'colon', code: '260', target: '26' },
    Tuple { site: 'colon', code: '270', target: '27' }, Tuple { site: 'colon', code: '280', target: '28' },
    Tuple { site: 'colon', code: '281', target: '28' }, Tuple { site: 'colon', code: '290', target: '29' },
    Tuple { site: 'colon', code: '291', target: '20' }, Tuple { site: 'colon', code: '2E0', target: '2E' },
    Tuple { site: 'colon', code: '2M0', target: '2M' }, Tuple { site: 'colon', code: '300', target: '30' },
    Tuple { site: 'colon', code: '320', target: '32' }, Tuple { site: 'colon', code: '330', target: '30' },
    Tuple { site: 'colon', code: '400', target: '40' }, Tuple { site: 'colon', code: '401', target: '40' },
    Tuple { site: 'colon', code: '410', target: '41' }, Tuple { site: 'colon', code: '500', target: '50' },
    Tuple { site: 'colon', code: '510', target: '51' }, Tuple { site: 'colon', code: '600', target: '60' },
    Tuple { site: 'colon', code: '610', target: '61' }, Tuple { site: 'colon', code: '700', target: '70' },
    Tuple { site: 'colon', code: '800', target: '80' }, Tuple { site: 'colon', code: '900', target: '90' },
    Tuple { site: 'colon', code: '990', target: '99' }, Tuple { site: 'corpus-uteri', code: '000', target: '00' },
    Tuple { site: 'corpus-uteri', code: '100', target: '10' }, Tuple { site: 'corpus-uteri', code: '110', target: '11' },
    Tuple { site: 'corpus-uteri', code: '120', target: '12' }, Tuple { site: 'corpus-uteri', code: '130', target: '13' },
    Tuple { site: 'corpus-uteri', code: '140', target: '14' }, Tuple { site: 'corpus-uteri', code: '150', target: '15' },
    Tuple { site: 'corpus-uteri', code: '160', target: '16' }, Tuple { site: 'corpus-uteri', code: '190', target: '19' },
    Tuple { site: 'corpus-uteri', code: '200', target: '20' }, Tuple { site: 'corpus-uteri', code: '210', target: '21' },
    Tuple { site: 'corpus-uteri', code: '220', target: '22' }, Tuple { site: 'corpus-uteri', code: '230', target: '23' },
    Tuple { site: 'corpus-uteri', code: '240', target: '24' }, Tuple { site: 'corpus-uteri', code: '250', target: '25' },
    Tuple { site: 'corpus-uteri', code: '260', target: '26' }, Tuple { site: 'corpus-uteri', code: '300', target: '30' },
    Tuple { site: 'corpus-uteri', code: '310', target: '31' }, Tuple { site: 'corpus-uteri', code: '320', target: '32' },
    Tuple { site: 'corpus-uteri', code: '400', target: '40' }, Tuple { site: 'corpus-uteri', code: '500', target: '50' },
    Tuple { site: 'corpus-uteri', code: '600', target: '60' }, Tuple { site: 'corpus-uteri', code: '610', target: '61' },
    Tuple { site: 'corpus-uteri', code: '620', target: '62' }, Tuple { site: 'corpus-uteri', code: '630', target: '63' },
    Tuple { site: 'corpus-uteri', code: '640', target: '64' }, Tuple { site: 'corpus-uteri', code: '650', target: '65' },
    Tuple { site: 'corpus-uteri', code: '660', target: '66' }, Tuple { site: 'corpus-uteri', code: '670', target: '67' },
    Tuple { site: 'corpus-uteri', code: '750', target: '75' }, Tuple { site: 'corpus-uteri', code: '760', target: '76' },
    Tuple { site: 'corpus-uteri', code: '770', target: '77' }, Tuple { site: 'corpus-uteri', code: '780', target: '78' },
    Tuple { site: 'corpus-uteri', code: '790', target: '79' }, Tuple { site: 'corpus-uteri', code: '900', target: '90' },
    Tuple { site: 'corpus-uteri', code: '990', target: '99' }, Tuple { site: 'esophagus', code: '000', target: '00' },
    Tuple { site: 'esophagus', code: '100', target: '10' }, Tuple { site: 'esophagus', code: '110', target: '11' },
    Tuple { site: 'esophagus', code: '120', target: '12' }, Tuple { site: 'esophagus', code: '130', target: '13' },
    Tuple { site: 'esophagus', code: '140', target: '14' }, Tuple { site: 'esophagus', code: '170', target: '17' },
    Tuple { site: 'esophagus', code: '200', target: '20' }, Tuple { site: 'esophagus', code: '210', target: '21' },
    Tuple { site: 'esophagus', code: '220', target: '22' }, Tuple { site: 'esophagus', code: '230', target: '23' },
    Tuple { site: 'esophagus', code: '240', target: '24' }, Tuple { site: 'esophagus', code: '250', target: '25' },
    Tuple { site: 'esophagus', code: '260', target: '26' }, Tuple { site: 'esophagus', code: '270', target: '27' },
    Tuple { site: 'esophagus', code: '2E0', target: '2E' }, Tuple { site: 'esophagus', code: '2M0', target: '2M' },
    Tuple { site: 'esophagus', code: '300', target: '30' }, Tuple { site: 'esophagus', code: '400', target: '40' },
    Tuple { site: 'esophagus', code: '500', target: '50' }, Tuple { site: 'esophagus', code: '510', target: '51' },
    Tuple { site: 'esophagus', code: '520', target: '52' }, Tuple { site: 'esophagus', code: '530', target: '53' },
    Tuple { site: 'esophagus', code: '540', target: '54' }, Tuple { site: 'esophagus', code: '550', target: '55' },
    Tuple { site: 'esophagus', code: '800', target: '80' }, Tuple { site: 'esophagus', code: '900', target: '90' },
    Tuple { site: 'esophagus', code: '990', target: '99' }, Tuple { site: 'hematopoietic', code: '980', target: '98' },
    Tuple { site: 'kidney', code: '000', target: '00' }, Tuple { site: 'kidney', code: '100', target: '10' },
    Tuple { site: 'kidney', code: '110', target: '11' }, Tuple { site: 'kidney', code: '120', target: '12' },
    Tuple { site: 'kidney', code: '130', target: '13' }, Tuple { site: 'kidney', code: '140', target: '14' },
    Tuple { site: 'kidney', code: '150', target: '15' }, Tuple { site: 'kidney', code: '200', target: '20' },
    Tuple { site: 'kidney', code: '210', target: '21' }, Tuple { site: 'kidney', code: '220', target: '22' },
    Tuple { site: 'kidney', code: '230', target: '23' }, Tuple { site: 'kidney', code: '240', target: '24' },
    Tuple { site: 'kidney', code: '250', target: '25' }, Tuple { site: 'kidney', code: '260', target: '26' },
    Tuple { site: 'kidney', code: '270', target: '27' }, Tuple { site: 'kidney', code: '300', target: '30' },
    Tuple { site: 'kidney', code: '400', target: '40' }, Tuple { site: 'kidney', code: '500', target: '50' },
    Tuple { site: 'kidney', code: '700', target: '70' }, Tuple { site: 'kidney', code: '800', target: '80' },
    Tuple { site: 'kidney', code: '900', target: '90' }, Tuple { site: 'kidney', code: '990', target: '99' },
    Tuple { site: 'larynx', code: '000', target: '00' }, Tuple { site: 'larynx', code: '100', target: '10' },
    Tuple { site: 'larynx', code: '110', target: '11' }, Tuple { site: 'larynx', code: '120', target: '12' },
    Tuple { site: 'larynx', code: '130', target: '13' }, Tuple { site: 'larynx', code: '140', target: '14' },
    Tuple { site: 'larynx', code: '150', target: '15' }, Tuple { site: 'larynx', code: '200', target: '20' },
    Tuple { site: 'larynx', code: '210', target: '21' }, Tuple { site: 'larynx', code: '220', target: '22' },
    Tuple { site: 'larynx', code: '230', target: '23' }, Tuple { site: 'larynx', code: '240', target: '24' },
    Tuple { site: 'larynx', code: '250', target: '25' }, Tuple { site: 'larynx', code: '260', target: '26' },
    Tuple { site: 'larynx', code: '270', target: '27' }, Tuple { site: 'larynx', code: '280', target: '28' },
    Tuple { site: 'larynx', code: '300', target: '30' }, Tuple { site: 'larynx', code: '310', target: '31' },
    Tuple { site: 'larynx', code: '320', target: '32' }, Tuple { site: 'larynx', code: '330', target: '33' },
    Tuple { site: 'larynx', code: '400', target: '40' }, Tuple { site: 'larynx', code: '410', target: '41' },
    Tuple { site: 'larynx', code: '420', target: '42' }, Tuple { site: 'larynx', code: '500', target: '50' },
    Tuple { site: 'larynx', code: '800', target: '80' }, Tuple { site: 'larynx', code: '900', target: '90' },
    Tuple { site: 'larynx', code: '990', target: '99' }, Tuple { site: 'liver', code: '000', target: '00' },
    Tuple { site: 'liver', code: '100', target: '10' }, Tuple { site: 'liver', code: '110', target: '11' },
    Tuple { site: 'liver', code: '120', target: '12' }, Tuple { site: 'liver', code: '130', target: '13' },
    Tuple { site: 'liver', code: '140', target: '14' }, Tuple { site: 'liver', code: '150', target: '15' },
    Tuple { site: 'liver', code: '160', target: '16' }, Tuple { site: 'liver', code: '170', target: '17' },
    Tuple { site: 'liver', code: '180', target: '18' }, Tuple { site: 'liver', code: '190', target: '19' },
    Tuple { site: 'liver', code: '200', target: '20' }, Tuple { site: 'liver', code: '210', target: '21' },
    Tuple { site: 'liver', code: '220', target: '22' }, Tuple { site: 'liver', code: '230', target: '23' },
    Tuple { site: 'liver', code: '240', target: '24' }, Tuple { site: 'liver', code: '250', target: '25' },
    Tuple { site: 'liver', code: '260', target: '26' }, Tuple { site: 'liver', code: '270', target: '27' },
    Tuple { site: 'liver', code: '280', target: '28' }, Tuple { site: 'liver', code: '290', target: '29' },
    Tuple { site: 'liver', code: '300', target: '30' }, Tuple { site: 'liver', code: '310', target: '31' },
    Tuple { site: 'liver', code: '320', target: '32' }, Tuple { site: 'liver', code: '330', target: '33' },
    Tuple { site: 'liver', code: '340', target: '34' }, Tuple { site: 'liver', code: '350', target: '35' },
    Tuple { site: 'liver', code: '380', target: '38' }, Tuple { site: 'liver', code: '500', target: '50' },
    Tuple { site: 'liver', code: '510', target: '51' }, Tuple { site: 'liver', code: '520', target: '52' },
    Tuple { site: 'liver', code: '530', target: '53' }, Tuple { site: 'liver', code: '540', target: '54' },
    Tuple { site: 'liver', code: '550', target: '55' }, Tuple { site: 'liver', code: '590', target: '59' },
    Tuple { site: 'liver', code: '600', target: '60' }, Tuple { site: 'liver', code: '610', target: '61' },
    Tuple { site: 'liver', code: '650', target: '65' }, Tuple { site: 'liver', code: '660', target: '66' },
    Tuple { site: 'liver', code: '750', target: '75' }, Tuple { site: 'liver', code: '900', target: '90' },
    Tuple { site: 'liver', code: '990', target: '99' }, Tuple { site: 'lung', code: '000', target: '00' },
    Tuple { site: 'lung', code: '120', target: '12' }, Tuple { site: 'lung', code: '130', target: '13' },
    Tuple { site: 'lung', code: '150', target: '15' }, Tuple { site: 'lung', code: '190', target: '19' },
    Tuple { site: 'lung', code: '200', target: '20' }, Tuple { site: 'lung', code: '210', target: '21' },
    Tuple { site: 'lung', code: '220', target: '22' }, Tuple { site: 'lung', code: '230', target: '23' },
    Tuple { site: 'lung', code: '240', target: '24' }, Tuple { site: 'lung', code: '250', target: '25' },
    Tuple { site: 'lung', code: '300', target: '30' }, Tuple { site: 'lung', code: '320', target: '30' },
    Tuple { site: 'lung', code: '330', target: '33' }, Tuple { site: 'lung', code: '450', target: '45' },
    Tuple { site: 'lung', code: '460', target: '46' }, Tuple { site: 'lung', code: '470', target: '47' },
    Tuple { site: 'lung', code: '480', target: '48' }, Tuple { site: 'lung', code: '550', target: '55' },
    Tuple { site: 'lung', code: '560', target: '56' }, Tuple { site: 'lung', code: '650', target: '65' },
    Tuple { site: 'lung', code: '660', target: '66' }, Tuple { site: 'lung', code: '700', target: '70' },
    Tuple { site: 'lung', code: '800', target: '80' }, Tuple { site: 'lung', code: '900', target: '90' },
    Tuple { site: 'lung', code: '990', target: '99' }, Tuple { site: 'lymph-nodes', code: '000', target: '00' },
    Tuple { site: 'lymph-nodes', code: '150', target: '15' }, Tuple { site: 'lymph-nodes', code: '190', target: '19' },
    Tuple { site: 'lymph-nodes', code: '250', target: '25' }, Tuple { site: 'lymph-nodes', code: '300', target: '30' },
    Tuple { site: 'lymph-nodes', code: '310', target: '31' }, Tuple { site: 'lymph-nodes', code: '320', target: '32' },
    Tuple { site: 'lymph-nodes', code: '400', target: '40' }, Tuple { site: 'lymph-nodes', code: '410', target: '41' },
    Tuple { site: 'lymph-nodes', code: '420', target: '42' }, Tuple { site: 'lymph-nodes', code: '500', target: '50' },
    Tuple { site: 'lymph-nodes', code: '510', target: '51' }, Tuple { site: 'lymph-nodes', code: '520', target: '52' },
    Tuple { site: 'lymph-nodes', code: '600', target: '60' }, Tuple { site: 'lymph-nodes', code: '610', target: '61' },
    Tuple { site: 'lymph-nodes', code: '620', target: '62' }, Tuple { site: 'lymph-nodes', code: '900', target: '90' },
    Tuple { site: 'lymph-nodes', code: '990', target: '99' }, Tuple { site: 'oral', code: '000', target: '00' },
    Tuple { site: 'oral', code: '100', target: '10' }, Tuple { site: 'oral', code: '110', target: '11' },
    Tuple { site: 'oral', code: '120', target: '12' }, Tuple { site: 'oral', code: '130', target: '13' },
    Tuple { site: 'oral', code: '140', target: '14' }, Tuple { site: 'oral', code: '200', target: '20' },
    Tuple { site: 'oral', code: '210', target: '21' }, Tuple { site: 'oral', code: '220', target: '22' },
    Tuple { site: 'oral', code: '230', target: '23' }, Tuple { site: 'oral', code: '240', target: '24' },
    Tuple { site: 'oral', code: '250', target: '25' }, Tuple { site: 'oral', code: '260', target: '26' },
    Tuple { site: 'oral', code: '270', target: '27' }, Tuple { site: 'oral', code: '300', target: '30' },
    Tuple { site: 'oral', code: '400', target: '40' }, Tuple { site: 'oral', code: '410', target: '41' },
    Tuple { site: 'oral', code: '420', target: '42' }, Tuple { site: 'oral', code: '430', target: '43' },
    Tuple { site: 'oral', code: '440', target: '44' }, Tuple { site: 'oral', code: '900', target: '90' },
    Tuple { site: 'oral', code: '990', target: '99' }, Tuple { site: 'other', code: '000', target: '00' },
    Tuple { site: 'other', code: '100', target: '10' }, Tuple { site: 'other', code: '110', target: '11' },
    Tuple { site: 'other', code: '120', target: '12' }, Tuple { site: 'other', code: '130', target: '13' },
    Tuple { site: 'other', code: '140', target: '14' }, Tuple { site: 'other', code: '200', target: '20' },
    Tuple { site: 'other', code: '210', target: '21' }, Tuple { site: 'other', code: '220', target: '22' },
    Tuple { site: 'other', code: '230', target: '23' }, Tuple { site: 'other', code: '240', target: '24' },
    Tuple { site: 'other', code: '250', target: '25' }, Tuple { site: 'other', code: '260', target: '26' },
    Tuple { site: 'other', code: '270', target: '27' }, Tuple { site: 'other', code: '300', target: '30' },
    Tuple { site: 'other', code: '400', target: '40' }, Tuple { site: 'other', code: '410', target: '41' },
    Tuple { site: 'other', code: '500', target: '50' }, Tuple { site: 'other', code: '600', target: '60' },
    Tuple { site: 'other', code: '900', target: '90' }, Tuple { site: 'other', code: '990', target: '99' },
    Tuple { site: 'ovary', code: '000', target: '00' }, Tuple { site: 'ovary', code: '170', target: '17' },
    Tuple { site: 'ovary', code: '250', target: '25' }, Tuple { site: 'ovary', code: '260', target: '26' },
    Tuple { site: 'ovary', code: '270', target: '27' }, Tuple { site: 'ovary', code: '280', target: '28' },
    Tuple { site: 'ovary', code: '350', target: '35' }, Tuple { site: 'ovary', code: '360', target: '36' },
    Tuple { site: 'ovary', code: '370', target: '37' }, Tuple { site: 'ovary', code: '500', target: '50' },
    Tuple { site: 'ovary', code: '510', target: '51' }, Tuple { site: 'ovary', code: '520', target: '52' },
    Tuple { site: 'ovary', code: '550', target: '55' }, Tuple { site: 'ovary', code: '560', target: '56' },
    Tuple { site: 'ovary', code: '570', target: '57' }, Tuple { site: 'ovary', code: '600', target: '60' },
    Tuple { site: 'ovary', code: '610', target: '61' }, Tuple { site: 'ovary', code: '620', target: '62' },
    Tuple { site: 'ovary', code: '630', target: '63' }, Tuple { site: 'ovary', code: '700', target: '70' },
    Tuple { site: 'ovary', code: '710', target: '71' }, Tuple { site: 'ovary', code: '720', target: '72' },
    Tuple { site: 'ovary', code: '730', target: '73' }, Tuple { site: 'ovary', code: '740', target: '74' },
    Tuple { site: 'ovary', code: '800', target: '80' }, Tuple { site: 'ovary', code: '900', target: '90' },
    Tuple { site: 'ovary', code: '990', target: '99' }, Tuple { site: 'pancreas', code: '000', target: '00' },
    Tuple { site: 'pancreas', code: '160', target: '16' }, Tuple { site: 'pancreas', code: '170', target: '17' },
    Tuple { site: 'pancreas', code: '250', target: '25' }, Tuple { site: 'pancreas', code: '300', target: '30' },
    Tuple { site: 'pancreas', code: '350', target: '35' }, Tuple { site: 'pancreas', code: '351', target: '36' },
    Tuple { site: 'pancreas', code: '352', target: '37' }, Tuple { site: 'pancreas', code: '400', target: '40' },
    Tuple { site: 'pancreas', code: '600', target: '60' }, Tuple { site: 'pancreas', code: '800', target: '80' },
    Tuple { site: 'pancreas', code: '900', target: '90' }, Tuple { site: 'pancreas', code: '990', target: '99' },
    Tuple { site: 'pharynx', code: '000', target: '00' }, Tuple { site: 'pharynx', code: '100', target: '10' },
    Tuple { site: 'pharynx', code: '110', target: '11' }, Tuple { site: 'pharynx', code: '120', target: '12' },
    Tuple { site: 'pharynx', code: '130', target: '13' }, Tuple { site: 'pharynx', code: '140', target: '14' },
    Tuple { site: 'pharynx', code: '150', target: '15' }, Tuple { site: 'pharynx', code: '200', target: '20' },
    Tuple { site: 'pharynx', code: '210', target: '21' }, Tuple { site: 'pharynx', code: '220', target: '22' },
    Tuple { site: 'pharynx', code: '230', target: '23' }, Tuple { site: 'pharynx', code: '240', target: '24' },
    Tuple { site: 'pharynx', code: '250', target: '25' }, Tuple { site: 'pharynx', code: '260', target: '26' },
    Tuple { site: 'pharynx', code: '270', target: '27' }, Tuple { site: 'pharynx', code: '280', target: '28' },
    Tuple { site: 'pharynx', code: '300', target: '30' }, Tuple { site: 'pharynx', code: '310', target: '31' },
    Tuple { site: 'pharynx', code: '320', target: '32' }, Tuple { site: 'pharynx', code: '400', target: '40' },
    Tuple { site: 'pharynx', code: '410', target: '41' }, Tuple { site: 'pharynx', code: '420', target: '42' },
    Tuple { site: 'pharynx', code: '430', target: '43' }, Tuple { site: 'pharynx', code: '500', target: '50' },
    Tuple { site: 'pharynx', code: '510', target: '51' }, Tuple { site: 'pharynx', code: '520', target: '52' },
    Tuple { site: 'pharynx', code: '900', target: '90' }, Tuple { site: 'pharynx', code: '990', target: '99' },
    Tuple { site: 'prostate', code: '000', target: '00' }, Tuple { site: 'prostate', code: '100', target: '10' },
    Tuple { site: 'prostate', code: '140', target: '14' }, Tuple { site: 'prostate', code: '150', target: '15' },
    Tuple { site: 'prostate', code: '160', target: '16' }, Tuple { site: 'prostate', code: '170', target: '17' },
    Tuple { site: 'prostate', code: '180', target: '18' }, Tuple { site: 'prostate', code: '190', target: '19' },
    Tuple { site: 'prostate', code: '200', target: '20' }, Tuple { site: 'prostate', code: '210', target: '21' },
    Tuple { site: 'prostate', code: '220', target: '22' }, Tuple { site: 'prostate', code: '230', target: '23' },
    Tuple { site: 'prostate', code: '240', target: '24' }, Tuple { site: 'prostate', code: '250', target: '25' },
    Tuple { site: 'prostate', code: '260', target: '26' }, Tuple { site: 'prostate', code: '270', target: '27' },
    Tuple { site: 'prostate', code: '300', target: '30' }, Tuple { site: 'prostate', code: '500', target: '50' },
    Tuple { site: 'prostate', code: '700', target: '70' }, Tuple { site: 'prostate', code: '800', target: '80' },
    Tuple { site: 'prostate', code: '900', target: '90' }, Tuple { site: 'prostate', code: '990', target: '99' },
    Tuple { site: 'rectosigmoid', code: '000', target: '00' }, Tuple { site: 'rectosigmoid', code: '100', target: '10' },
    Tuple { site: 'rectosigmoid', code: '120', target: '12' }, Tuple { site: 'rectosigmoid', code: '200', target: '20' },
    Tuple { site: 'rectosigmoid', code: '220', target: '22' }, Tuple { site: 'rectosigmoid', code: '260', target: '26' },
    Tuple { site: 'rectosigmoid', code: '270', target: '27' }, Tuple { site: 'rectosigmoid', code: '2E0', target: '2E' },
    Tuple { site: 'rectosigmoid', code: '2M0', target: '2M' }, Tuple { site: 'rectosigmoid', code: '300', target: '30' },
    Tuple { site: 'rectosigmoid', code: '310', target: '31' }, Tuple { site: 'rectosigmoid', code: '400', target: '40' },
    Tuple { site: 'rectosigmoid', code: '500', target: '50' }, Tuple { site: 'rectosigmoid', code: '510', target: '51' },
    Tuple { site: 'rectosigmoid', code: '550', target: '55' }, Tuple { site: 'rectosigmoid', code: '560', target: '56' },
    Tuple { site: 'rectosigmoid', code: '570', target: '57' }, Tuple { site: 'rectosigmoid', code: '600', target: '60' },
    Tuple { site: 'rectosigmoid', code: '650', target: '65' }, Tuple { site: 'rectosigmoid', code: '660', target: '66' },
    Tuple { site: 'rectosigmoid', code: '700', target: '70' }, Tuple { site: 'rectosigmoid', code: '800', target: '80' },
    Tuple { site: 'rectosigmoid', code: '900', target: '90' }, Tuple { site: 'rectosigmoid', code: '990', target: '99' },
    Tuple { site: 'rectum', code: '000', target: '00' }, Tuple { site: 'rectum', code: '100', target: '10' },
    Tuple { site: 'rectum', code: '120', target: '12' }, Tuple { site: 'rectum', code: '200', target: '20' },
    Tuple { site: 'rectum', code: '220', target: '22' }, Tuple { site: 'rectum', code: '260', target: '26' },
    Tuple { site: 'rectum', code: '270', target: '27' }, Tuple { site: 'rectum', code: '280', target: '28' },
    Tuple { site: 'rectum', code: '2E0', target: '2E' }, Tuple { site: 'rectum', code: '2M0', target: '2M' },
    Tuple { site: 'rectum', code: '300', target: '30' }, Tuple { site: 'rectum', code: '400', target: '40' },
    Tuple { site: 'rectum', code: '500', target: '50' }, Tuple { site: 'rectum', code: '600', target: '60' },
    Tuple { site: 'rectum', code: '700', target: '70' }, Tuple { site: 'rectum', code: '800', target: '80' },
    Tuple { site: 'rectum', code: '900', target: '90' }, Tuple { site: 'rectum', code: '990', target: '99' },
    Tuple { site: 'salivary', code: '000', target: '00' }, Tuple { site: 'salivary', code: '100', target: '10' },
    Tuple { site: 'salivary', code: '110', target: '11' }, Tuple { site: 'salivary', code: '120', target: '12' },
    Tuple { site: 'salivary', code: '130', target: '13' }, Tuple { site: 'salivary', code: '140', target: '14' },
    Tuple { site: 'salivary', code: '200', target: '20' }, Tuple { site: 'salivary', code: '210', target: '21' },
    Tuple { site: 'salivary', code: '220', target: '22' }, Tuple { site: 'salivary', code: '230', target: '23' },
    Tuple { site: 'salivary', code: '240', target: '24' }, Tuple { site: 'salivary', code: '250', target: '25' },
    Tuple { site: 'salivary', code: '260', target: '26' }, Tuple { site: 'salivary', code: '270', target: '27' },
    Tuple { site: 'salivary', code: '300', target: '30' }, Tuple { site: 'salivary', code: '310', target: '31' },
    Tuple { site: 'salivary', code: '320', target: '32' }, Tuple { site: 'salivary', code: '330', target: '33' },
    Tuple { site: 'salivary', code: '340', target: '34' }, Tuple { site: 'salivary', code: '350', target: '35' },
    Tuple { site: 'salivary', code: '360', target: '36' }, Tuple { site: 'salivary', code: '370', target: '37' },
    Tuple { site: 'salivary', code: '380', target: '38' }, Tuple { site: 'salivary', code: '400', target: '40' },
    Tuple { site: 'salivary', code: '410', target: '41' }, Tuple { site: 'salivary', code: '420', target: '42' },
    Tuple { site: 'salivary', code: '500', target: '50' }, Tuple { site: 'salivary', code: '510', target: '51' },
    Tuple { site: 'salivary', code: '520', target: '52' }, Tuple { site: 'salivary', code: '530', target: '53' },
    Tuple { site: 'salivary', code: '800', target: '80' }, Tuple { site: 'salivary', code: '900', target: '90' },
    Tuple { site: 'salivary', code: '990', target: '99' }, Tuple { site: 'skin', code: '000', target: '00' },
    Tuple { site: 'skin', code: '100', target: '10' }, Tuple { site: 'skin', code: '110', target: '11' },
    Tuple { site: 'skin', code: '120', target: '12' }, Tuple { site: 'skin', code: '130', target: '13' },
    Tuple { site: 'skin', code: '140', target: '14' }, Tuple { site: 'skin', code: '200', target: '20' },
    Tuple { site: 'skin', code: '220', target: null as String }, Tuple { site: 'skin', code: '230', target: null as String },
    Tuple { site: 'skin', code: '240', target: null as String }, Tuple { site: 'skin', code: '300', target: '34' },
    Tuple { site: 'skin', code: '310', target: '34' }, Tuple { site: 'skin', code: '320', target: '34' },
    Tuple { site: 'skin', code: '500', target: null as String }, Tuple { site: 'skin', code: '510', target: null as String },
    Tuple { site: 'skin', code: '520', target: null as String }, Tuple { site: 'skin', code: '530', target: null as String },
    Tuple { site: 'skin', code: '540', target: null as String }, Tuple { site: 'skin', code: '600', target: '60' },
    Tuple { site: 'skin', code: '900', target: '90' }, Tuple { site: 'skin', code: '990', target: '99' },
    Tuple { site: 'spleen', code: '000', target: '00' }, Tuple { site: 'spleen', code: '190', target: '19' },
    Tuple { site: 'spleen', code: '210', target: '21' }, Tuple { site: 'spleen', code: '220', target: '22' },
    Tuple { site: 'spleen', code: '800', target: '80' }, Tuple { site: 'spleen', code: '900', target: '90' },
    Tuple { site: 'spleen', code: '990', target: '99' }, Tuple { site: 'stomach', code: '000', target: '00' },
    Tuple { site: 'stomach', code: '100', target: '10' }, Tuple { site: 'stomach', code: '110', target: '11' },
    Tuple { site: 'stomach', code: '120', target: '12' }, Tuple { site: 'stomach', code: '130', target: '13' },
    Tuple { site: 'stomach', code: '140', target: '14' }, Tuple { site: 'stomach', code: '200', target: '20' },
    Tuple { site: 'stomach', code: '210', target: '21' }, Tuple { site: 'stomach', code: '220', target: '22' },
    Tuple { site: 'stomach', code: '230', target: '23' }, Tuple { site: 'stomach', code: '240', target: '24' },
    Tuple { site: 'stomach', code: '250', target: '25' }, Tuple { site: 'stomach', code: '260', target: '26' },
    Tuple { site: 'stomach', code: '270', target: '27' }, Tuple { site: 'stomach', code: '2E0', target: '2E' },
    Tuple { site: 'stomach', code: '2M0', target: '2M' }, Tuple { site: 'stomach', code: '300', target: '30' },
    Tuple { site: 'stomach', code: '310', target: '31' }, Tuple { site: 'stomach', code: '320', target: '32' },
    Tuple { site: 'stomach', code: '330', target: '33' }, Tuple { site: 'stomach', code: '400', target: '40' },
    Tuple { site: 'stomach', code: '410', target: '41' }, Tuple { site: 'stomach', code: '420', target: '42' },
    Tuple { site: 'stomach', code: '500', target: '50' }, Tuple { site: 'stomach', code: '510', target: '51' },
    Tuple { site: 'stomach', code: '520', target: '52' }, Tuple { site: 'stomach', code: '600', target: '60' },
    Tuple { site: 'stomach', code: '610', target: '61' }, Tuple { site: 'stomach', code: '620', target: '62' },
    Tuple { site: 'stomach', code: '630', target: '63' }, Tuple { site: 'stomach', code: '800', target: '80' },
    Tuple { site: 'stomach', code: '900', target: '90' }, Tuple { site: 'stomach', code: '990', target: '99' },
    Tuple { site: 'testis', code: '000', target: '00' }, Tuple { site: 'testis', code: '120', target: '12' },
    Tuple { site: 'testis', code: '200', target: '20' }, Tuple { site: 'testis', code: '300', target: '30' },
    Tuple { site: 'testis', code: '400', target: '40' }, Tuple { site: 'testis', code: '800', target: '80' },
    Tuple { site: 'testis', code: '900', target: '90' }, Tuple { site: 'testis', code: '990', target: '99' },
    Tuple { site: 'thyroid', code: '000', target: '00' }, Tuple { site: 'thyroid', code: '130', target: '13' },
    Tuple { site: 'thyroid', code: '200', target: '25' }, Tuple { site: 'thyroid', code: '210', target: '26' },
    Tuple { site: 'thyroid', code: '220', target: '27' }, Tuple { site: 'thyroid', code: '250', target: '20' },
    Tuple { site: 'thyroid', code: '251', target: '21' }, Tuple { site: 'thyroid', code: '252', target: '22' },
    Tuple { site: 'thyroid', code: '253', target: '23' }, Tuple { site: 'thyroid', code: '300', target: '30' },
    Tuple { site: 'thyroid', code: '400', target: '40' }, Tuple { site: 'thyroid', code: '500', target: '50' },
    Tuple { site: 'thyroid', code: '800', target: '80' }, Tuple { site: 'thyroid', code: '900', target: '90' },
    Tuple { site: 'thyroid', code: '990', target: '99' }, Tuple { site: 'unknown', code: '980', target: '98' }
  }
// END GENERATED surgery-code-map
