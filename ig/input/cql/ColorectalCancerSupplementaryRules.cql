/*
ColorectalCancerSupplementaryRules：大腸癌的補充判讀規則。

來源是臨床醫師提供的院內品質指標與判讀規則，不屬於國民健康署「115 年癌症診療核心測量指標」，
所以與 ColorectalCancerCoreIndicators 分開，也沒有對應的 Measure。這裡的每個 define 是
病人層級的判讀結果，可供院內統計或掛到 Measure 的 supplementalData。

判讀邏輯全部在 TW Oncology Core 的共用函式庫 TWOncoCommon，本函式庫只決定取用範圍
（病人所有已完成的檢驗結果與多專科團隊討論紀錄）與大腸癌的團隊別代碼。各規則的依據、
資料的表示法與待確認事項見 IG 的「生物標記判讀規則」與「多專科團隊會議」兩頁。

回傳 null 表示資料不足以判讀，不代表陰性。

範圍的限制：判讀以病人為單位，沒有限定到某一個原發腫瘤。同一病人有兩個原發腫瘤而且
各自做過檢驗時，需要改用 Onco."About Condition" 限定腫瘤，見已知歧義與待確認事項。
*/

library ColorectalCancerSupplementaryRules version '0.2.0-preview.1'

using FHIR version '4.0.1'

include hl7.fhir.uv.cql.FHIRHelpers version '4.0.1' called FHIRHelpers
// include 不寫版本，由本 IG 相依的 TW Oncology Core 套件（tw.fhir.oncology.core）決定。
include tw.fhir.oncology.core.TWOncoCommon called Onco

parameter "Measurement Period" Interval<DateTime>

context Patient

// 多專科團隊別代碼系統（TW Oncology Core 的 tumor-board-team）中的大腸直腸癌團隊。
define "Colorectal Team Code": 'CRC'

// ==========================================================================
// 基因型態與生物標記
// ==========================================================================

// 錯配修復蛋白（MLH1、MSH2、MSH6、PMS2）免疫組織化學染色。
// 'dMMR'：任一蛋白表現缺失。'pMMR'：有結果而且沒有任何缺失。null：四個蛋白都沒有結果。
define "MMR Status":
  Onco."MMR Status"(Onco."Final Observations")

// 'mutated'：KRAS 或 NRAS 任一偵測到變異。'wild-type'：兩者都有檢測而且都沒有變異。null：其他情形。
define "RAS Status":
  Onco."RAS Status"(Onco."Final Observations")

// 'mutated'：BRAF 偵測到變異。'wild-type'：有檢測而且沒有變異。null：其他情形。
define "BRAF Status":
  Onco."BRAF Status"(Onco."Final Observations")

// 免疫組織化學染色分數 0、1+ 為 'negative'，3+ 為 'positive'，2+ 再看 FISH，
// 2+ 而沒有 FISH 結果為 'equivocal'。null：沒有分數。
define "HER2 Status":
  Onco."HER2 Status"(Onco."Final Observations")

// PD-L1 綜合陽性分數（CPS），只取值不判讀。取有數值的最新一筆，保留 comparator。
define "PD-L1 CPS":
  Onco."PD-L1 CPS"(Onco."Final Observations")

// PD-L1 CPS 的數值部分。報告為「小於 1」這類結果時，要一併看 "PD-L1 CPS" 的 comparator。
define "PD-L1 CPS Value":
  "PD-L1 CPS".value.value

// ==========================================================================
// 多專科團隊會議
// ==========================================================================

// 量測期間起始日所在的年度。
define "Measurement Year":
  year from start of "Measurement Period"

// 該年度有大腸直腸癌團隊的多專科團隊討論紀錄（團隊別相符，而且討論日期在該年度）。
define "Has MDT Discussion":
  Onco."Has Team Discussion In Year"(Onco."Tumor Board Notes", "Colorectal Team Code", "Measurement Year")
