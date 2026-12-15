/*
TWCancerQICommon：國健署「115 年癌症診療核心測量指標」壹、收錄資料說明的十三癌共通收錄規則，
以及各癌別指標共用的治療日期函式。

呼叫端先依癌別挑出候選個案（通常以原發部位 2.6 篩選 TWCRLFCommon."Registry Cases"），
再交給 "Eligible Cases"。本 library 依序套用：

  1. 最初診斷日期 2.5 是完整日期，或日不詳（CCYYMM99）、月日不詳（CCYY9999）。
     不完整的日期以該月或該年的起訖日代表
  2. 2.5 不早於 2024-01-01（自 113 年 1 月 1 日起新診斷）
  3. 申報醫院代碼 1.1 不是空白（重複個案比對鍵）
  4. 院內重複個案（註 1）：同一病人、同一申報醫院、同一癌別只留一筆。
     比較的對象是通過步驟 1 到 3 的全部個案，不受 Measurement Period 限制。
     取 2.5 最早者，同日取期別較嚴重者（病理期別 3.13 優先，無法排序時用臨床期別 3.7），
     仍相同取 Composition.id 最小者。不完整的日期以該月或該年的第一天參與比較
  5. 代表個案的 2.5 完全落在 Measurement Period 內
  以下只對留下來的代表個案判定，代表個案被排除時不由其他個案遞補：
  6. 個案分類 2.3 在允許的清單內（預設 1、2）
  7. 排除跨院治療（註 3）：2.3 = 2 且 2.3.1 = 2 且 2.3.2 = 3
  8. 排除治療前已死亡

需要「先判定步驟 6 到 8，再去重」的呼叫端改用 "Eligible Cases With Backfill"。

資料一律經由 TWCRLFCommon."Field" 讀取。同一病人的判定由 Patient context 代表，同一人
分散在多個 Patient 資源時必須先完成身分整合。
*/
library TWCancerQICommon version '0.7.0'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
include TWCRLFCommon called LF

parameter "Measurement Period" Interval<DateTime>

context Patient

// 收錄資料說明第一點「自 113 年 1 月 1 日起新診斷個案」。屬於 115 年指標定義的一部分，
// 不做成參數。
define "Collection Start Date": @2024-01-01

define "Measurement Dates":
  Interval[date from start of "Measurement Period", date from end of "Measurement Period"]

// ==========================================================================
// 步驟 1 到 3：診斷日期、收錄起始日、比對鍵
// ==========================================================================

// 完整的最初診斷日期。日或月不詳時回傳 null，需要以區間判斷時用 "Diagnosis Date Interval"。
define function "Diagnosis Date"(C FHIR.Composition) returns Date:
  LF."Registry Date"(LF."Field"(C, '2.5'))

// 最初診斷日期可能落在的範圍：完整日期是當日，日不詳是該月，月日不詳是該年。
define function "Diagnosis Date Interval"(C FHIR.Composition) returns Interval<Date>:
  LF."Registry Date Interval"(LF."Field"(C, '2.5'))

// 去重比較用的日期：完整日期是當日，不完整的日期是該月或該年的第一天。
define function "Diagnosis Sort Date"(C FHIR.Composition) returns Date:
  start of "Diagnosis Date Interval"(C)

// 申報醫院代碼去除前後空白後轉大寫。
define function "Hospital Key"(C FHIR.Composition) returns String:
  Upper(LF."Field"(C, '1.1'))

// 2.5 不早於收錄起始日。不完整的日期不會跨年，以起日判斷即可。
define function "On Or After Collection Start"(C FHIR.Composition) returns Boolean:
  Coalesce("Diagnosis Sort Date"(C) >= "Collection Start Date", false)

// 2.5 完全落在 Measurement Period 內。不完整的日期只有在整個月或整年都在期間內時才成立。
define function "In Measurement Period"(C FHIR.Composition) returns Boolean:
  Coalesce("Diagnosis Date Interval"(C) included in "Measurement Dates", false)

define function "In Collection Window"(C FHIR.Composition) returns Boolean:
  "On Or After Collection Start"(C) and "In Measurement Period"(C)

// 進入去重比較的個案：2.5 可判讀、不早於收錄起始日、1.1 不是空白。
// 不看 Measurement Period，量測期間以前診斷的個案也參與比較，結果不隨期間長度改變。
define function "Dedup Candidates"(Candidates List<FHIR.Composition>) returns List<FHIR.Composition>:
  Candidates C
    where "On Or After Collection Start"(C)
      and "Hospital Key"(C) is not null

// ==========================================================================
// 步驟 4：院內重複個案（註 1）
// ==========================================================================

// 期別嚴重度由輕到重。主期別 0 < I < II < III < IV，同一主期別內只記主期別者排在
// 其次分期之下，之後依字母、再依數字。不在清單內的值（888、999、BBB、OC、空白）
// 無法排序，排在所有可排序期別之下。
define "Stage Severity Order":
  { '0', '0A', '0IS',
    '1', '1A', '1A1', '1A2', '1A3', '1B', '1B1', '1B2', '1C', '1E', '1S',
    '2', '2A', '2A1', '2A2', '2B', '2BU', '2C', '2E',
    '3', '3A', '3A1', '3A2', '3B', '3C', '3C1', '3C2', '3D',
    '4', '4A', '4A1', '4A2', '4B', '4C' }

define function "Stage Rank"(Raw String) returns Integer:
  if Raw is null then -1
  else IndexOf("Stage Severity Order", Upper(Raw))

// 病理期別組合 3.13 優先，無法排序時改用臨床期別組合 3.7，兩者都無法排序為 -1。
define function "Severity"(C FHIR.Composition) returns Integer:
  if "Stage Rank"(LF."Field"(C, '3.13')) >= 0 then "Stage Rank"(LF."Field"(C, '3.13'))
  else "Stage Rank"(LF."Field"(C, '3.7'))

// Other 在註 1 的比較中勝過 C：診斷較早，或同日且期別較嚴重，或同日同期別且 id 較小。
define function "Beats"(Other FHIR.Composition, C FHIR.Composition) returns Boolean:
  "Diagnosis Sort Date"(Other) < "Diagnosis Sort Date"(C)
    or ("Diagnosis Sort Date"(Other) = "Diagnosis Sort Date"(C)
      and ("Severity"(Other) > "Severity"(C)
        or ("Severity"(Other) = "Severity"(C) and Other.id.value < C.id.value)))

define function "Is Duplicate"(Candidates List<FHIR.Composition>, C FHIR.Composition) returns Boolean:
  exists (("Dedup Candidates"(Candidates)) Other
    where Other.id.value != C.id.value
      and "Hospital Key"(Other) = "Hospital Key"(C)
      and "Beats"(Other, C))

// 每個「病人 + 申報醫院 + 癌別」留下的代表個案中，2.5 在 Measurement Period 內者。
// 癌別由呼叫端傳入的候選個案決定。Measurement Period 在選出代表個案之後才套用，
// 代表個案在期間以前診斷時，期間內的重複個案不遞補。
define function "Representative Cases"(Candidates List<FHIR.Composition>) returns List<FHIR.Composition>:
  ("Dedup Candidates"(Candidates)) C
    where not "Is Duplicate"(Candidates, C)
      and "In Measurement Period"(C)

// ==========================================================================
// 步驟 6 到 8：個案分類、跨院治療、治療前已死亡
// ==========================================================================

define function "Class Allowed"(C FHIR.Composition, AllowedClasses List<String>) returns Boolean:
  Coalesce(LF."Field"(C, '2.3') in AllowedClasses, false)

// 註 3：個案分類 2、診斷狀態分類 2、治療狀態分類 3 同時成立。三者缺一不排除。
define function "Cross Hospital Treatment"(C FHIR.Composition) returns Boolean:
  Coalesce(LF."Field"(C, '2.3') = '2', false)
    and Coalesce(LF."Field"(C, '2.3.1') = '2', false)
    and Coalesce(LF."Field"(C, '2.3.2') = '3', false)

// 5.4 生存狀態：0 = 死亡、1 = 存活。其他值視為不知是否死亡。
define function "Is Dead"(C FHIR.Composition) returns Boolean:
  Coalesce(LF."Field"(C, '5.4') = '0', false)

// 治療前已死亡，符合任一項：
//   (a) 治療狀態分類 2.3.2 = 0（未於申報醫院接受任何治療即死亡）
//   (b) 5.4 = 死亡，且 4.1 = 00000000（沒有首次療程），且 2.3.2 不是 4
//   (c) 5.4 = 死亡，5.3 與 4.1 都是有效日期，且 5.3 早於 4.1
// 死亡日與首次療程開始日同一天視為治療後死亡。日期不詳而無法比較先後時不排除。
define function "Died Before Treatment"(C FHIR.Composition) returns Boolean:
  Coalesce(LF."Field"(C, '2.3.2') = '0', false)
    or ("Is Dead"(C)
      and ((Coalesce(LF."Field"(C, '4.1') = '00000000', false)
            and not Coalesce(LF."Field"(C, '2.3.2') = '4', false))
        or Coalesce(
             LF."Registry Date"(LF."Field"(C, '5.3')) < LF."Registry Date"(LF."Field"(C, '4.1')),
             false)))

// 步驟 6 到 8 都通過。
define function "Passes Case Rules"(C FHIR.Composition, AllowedClasses List<String>) returns Boolean:
  "Class Allowed"(C, AllowedClasses)
    and not "Cross Hospital Treatment"(C)
    and not "Died Before Treatment"(C)

// ==========================================================================
// 對外的函式：收錄
// ==========================================================================

// 共通收錄規則，個案分類的允許清單由呼叫端指定。攝護腺癌指標編號 1、2 選取
// class 0 與 1，呼叫時傳入 { '0', '1' }。
define function "Eligible Cases For Classes"(Candidates List<FHIR.Composition>, AllowedClasses List<String>) returns List<FHIR.Composition>:
  ("Representative Cases"(Candidates)) C
    where "Passes Case Rules"(C, AllowedClasses)

// 共通收錄規則，個案分類為 1 或 2（收錄資料說明第三點）。
define function "Eligible Cases"(Candidates List<FHIR.Composition>) returns List<FHIR.Composition>:
  "Eligible Cases For Classes"(Candidates, { '1', '2' })

// 另一種順序：先以步驟 6 到 8 篩選，再對通過的個案去重。代表個案因個案分類、跨院治療或
// 治療前已死亡被排除時，由同組的下一筆個案遞補。原文沒有規定兩者的先後，預設仍是
// "Eligible Cases" 的順序，這一組函式供解讀不同的指標選用。
define function "Eligible Cases With Backfill For Classes"(Candidates List<FHIR.Composition>, AllowedClasses List<String>) returns List<FHIR.Composition>:
  "Representative Cases"(Candidates C where "Passes Case Rules"(C, AllowedClasses))

define function "Eligible Cases With Backfill"(Candidates List<FHIR.Composition>) returns List<FHIR.Composition>:
  "Eligible Cases With Backfill For Classes"(Candidates, { '1', '2' })

// 個案未被 "Eligible Cases" 收錄的原因，依處理順序回傳第一個不符合的步驟。收錄的個案
// 回傳 null。C 必須是 Candidates 的成員。
// DIAGNOSIS_DATE_INDETERMINATE：2.5 日或月不詳，所在的月或年只有一部分在 Measurement Period 內。
define function "Exclusion Reason For Classes"(Candidates List<FHIR.Composition>, C FHIR.Composition, AllowedClasses List<String>) returns String:
  if "Diagnosis Date Interval"(C) is null then 'INVALID_DIAGNOSIS_DATE'
  else if "Diagnosis Sort Date"(C) < "Collection Start Date" then 'DIAGNOSIS_BEFORE_COLLECTION_START'
  else if not Coalesce("Diagnosis Date Interval"(C) overlaps "Measurement Dates", false) then 'OUTSIDE_MEASUREMENT_PERIOD'
  else if not "In Measurement Period"(C) then 'DIAGNOSIS_DATE_INDETERMINATE'
  else if "Hospital Key"(C) is null then 'MISSING_DEDUP_KEY'
  else if "Is Duplicate"(Candidates, C) then 'DUPLICATE'
  else if not "Class Allowed"(C, AllowedClasses) then 'CLASS_NOT_ALLOWED'
  else if "Cross Hospital Treatment"(C) then 'CROSS_HOSPITAL_TREATMENT'
  else if "Died Before Treatment"(C) then 'DIED_BEFORE_TREATMENT'
  else null

define function "Exclusion Reason"(Candidates List<FHIR.Composition>, C FHIR.Composition) returns String:
  "Exclusion Reason For Classes"(Candidates, C, { '1', '2' })

// ==========================================================================
// 對外的函式：治療日期
// 日期一律以 TWCRLFCommon."Registry Date" 判讀，特殊代碼（00000000、88888888、99999999）
// 與日或月不詳的值視為沒有日期。
// ==========================================================================

// 原發部位最確切的手術切除日期 4.1.2。
define function "Resection Date"(C FHIR.Composition) returns Date:
  LF."Registry Date"(LF."Field"(C, '4.1.2'))

// 申報醫院的全身性治療與放射治療開始日期，依序為化學治療 4.3.4、標靶治療 4.3.15、
// 免疫治療 4.3.10、荷爾蒙/類固醇治療 4.3.7、放射治療 4.2.1.3。沒有日期的項目不列入。
define function "Systemic Or Radiation Start Dates"(C FHIR.Composition) returns List<Date>:
  ({ LF."Registry Date"(LF."Field"(C, '4.3.4')),
     LF."Registry Date"(LF."Field"(C, '4.3.15')),
     LF."Registry Date"(LF."Field"(C, '4.3.10')),
     LF."Registry Date"(LF."Field"(C, '4.3.7')),
     LF."Registry Date"(LF."Field"(C, '4.2.1.3')) }) D
    where D is not null

// FromDate 當日或之後最早的全身性治療或放射治療開始日期。沒有符合的日期或 FromDate 為
// null 時回傳 null。
define function "Earliest Treatment On Or After"(C FHIR.Composition, FromDate Date) returns Date:
  Min(("Systemic Or Radiation Start Dates"(C)) D where D >= FromDate)

// FromDate 到 ToDate 的日數，同一天為 0，ToDate 較早時為負數。任一為 null 時回傳 null。
define function "Days Between"(FromDate Date, ToDate Date) returns Integer:
  difference in days between FromDate and ToDate

// 個案已死亡（5.4 = 0），且最後聯絡或死亡日期 5.3 在 FromDate 當日到其後 Days 天之間
// （含兩端，Days = 30 表示第 0 到第 30 天）。存活或生存狀態不詳回傳 false。
// 已死亡但 5.3 或 FromDate 不是完整日期時無法判定，回傳 null。
define function "Died Within Days After"(C FHIR.Composition, FromDate Date, Days Integer) returns Boolean:
  if not "Is Dead"(C) then false
  else "Days Between"(FromDate, LF."Registry Date"(LF."Field"(C, '5.3'))) between 0 and Days
