// 指標 1（惡性息肉，醫院自行申報）所需、癌症登記長表沒有的臨床事實。
//
// 0.2.0 起本 IG 不再自行定義病人、原發腫瘤與癌登欄位的 Profile：癌登個案直接是
// TWCR_LF Profile 的實例（lf-Composition-profile 與它參照的欄位資源）。這裡只留下
// 指標 1 另外需要的資料，並且都連到個案的原發腫瘤（TWCR_LF 的 lf-PrimaryCancer-profile）。
// 這些 Profile 表達的概念（病理發現、後續切除）跨癌別通用，日後應移到 TW Oncology Core。

// ---------------------------------------------------------------------------
// 指標 1（惡性息肉，醫院自行申報）所需之臨床來源事實
// ---------------------------------------------------------------------------

Profile: CRCMalignantPolypCondition
Parent: $LFPrimaryCancer
Id: crc-malignant-polyp-condition
Title: "惡性息肉（T1）原發腫瘤"
Description: "切除的息肉中出現 T1 腺癌（Tis 不算）的原發腫瘤。它就是癌登個案的原發腫瘤（繼承 TWCR_LF 的 lf-PrimaryCancer-profile，原發部位、組織型態與側性的寫法都沿用上游），另外以 code 的 malignantPolyp coding 標示為惡性息肉，並以 evidence 連到確立診斷的病理報告。實例的 meta.profile 要同時列出 lf-PrimaryCancer-profile 與本 Profile，TWCR_LF 的共用 CQL 函式庫才會把它認作個案的原發腫瘤。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* verificationStatus 1..1 MS
* verificationStatus ^short = "confirmed 才計入指標 1。[應輸入 condition-ver-status 的代碼]"
* code 1..1 MS
* code.coding contains malignantPolyp 1..1 MS
* code.coding[malignantPolyp] ^short = "malignant-polyp-t1 － 標示為惡性息肉（T1）"
* code.coding[malignantPolyp] = CRCIndicatorConceptCodeSystem#malignant-polyp-t1
* evidence 1..* MS
* evidence.detail 1..* MS
* evidence.detail only Reference(CRCMalignantPolypPathologyReport)
* evidence.detail ^short = "確立惡性息肉診斷的病理報告，指標 1 的 12 週由此報告起算"

Profile: CRCMalignantPolypPathologyReport
Parent: $TWCoreDiagnosticReport
Id: crc-malignant-polyp-pathology-report
Title: "惡性息肉病理報告"
Description: "指標 1 的計時起點，繼承 TW Core DiagnosticReport。issued 為病理報告日期（以臺灣時間 +08:00 取日期，見已知歧義 A-05），12 週以此日起算。result 指向病理報告記載的條件 B、C、D。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* status MS
* code 1..1 MS
* code = http://loinc.org#11529-5
* code ^short = "報告類型：LOINC 11529-5 Surgical pathology study"
* category 1..* MS
* category ^slicing.discriminator.type = #pattern
* category ^slicing.discriminator.path = "$this"
* category ^slicing.rules = #open
* category contains pathology 1..1 MS
* category[pathology] = http://terminology.hl7.org/CodeSystem/v2-0074#SP
* subject 1..1 MS
* issued 1..1 MS
* result MS
* result only Reference(CRCPathologyHighRiskFeature)

// 條件 B、C、D 記載於病理報告。TW Core DiagnosticReport.result 只能指向 TW Core
// 檢驗結果 Observation，因此本 Profile 繼承 Observation-laboratoryResult-twcore
// （category = laboratory，病理判讀在 FHIR 中屬檢驗結果）。
Profile: CRCPathologyHighRiskFeature
Parent: $TWCoreLabResult
Id: crc-pathology-high-risk-feature
Title: "惡性息肉病理高風險條件（B、C、D）"
Description: "病理報告記載、用來判定惡性息肉高風險條件 B、C、D 的檢驗結果，以 LOINC 問題加答案表達，符合 TW Core 檢驗結果對 LOINC 的 extensible 綁定。B：85290-5，答案 LA27251-0（有癌細胞）表示成立。C：59544-7，答案 LA13328-2（有侵犯）表示成立。D：33732-9，答案 SNOMED CT 1155704001（G3）表示成立。valueCodeableConcept 須恰有一個 coding 取自該問題自己的答案清單，其他代碼系統的同義 coding（translation）可以另附。未記載者不建立本 Observation。effective[x] 為檢體採檢或病理判讀日期。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* status MS
* code 1..1 MS
* code from CRCPathologyHighRiskFeatureVS (required)
* subject 1..1 MS
* focus 1..1 MS
* focus only Reference(CRCMalignantPolypCondition)
* focus ^short = "此條件所屬的惡性息肉（原發腫瘤）"
* value[x] 1..1 MS
* value[x] only CodeableConcept
* valueCodeableConcept from CRCPathologyHighRiskAnswerVS (required)
* valueCodeableConcept ^short = "答案：恰一個 coding 取自該問題自己的答案清單，其他 coding（translation）可另附"
* obeys crc-hrf-b-answer and crc-hrf-c-answer and crc-hrf-d-answer

// 答案與問題配對：每一題的答案須取自自己的答案清單，而且該清單的 coding 恰有一個。
// 同一清單出現兩個 coding（例如同時「有」與「無」淋巴血管侵犯）是互相矛盾的錯誤資料，
// 驗證即失敗。其他代碼系統或清單的 coding 視為 translation，不受限（例如 LOINC 答案
// 加上同義的 SNOMED CT coding），translation 與答案是否一致由 CQL 把關：發現只要帶有
// 任何不屬於「成立」值集的答案清單 coding，就不算成立。
Invariant: crc-hrf-b-answer
Description: "問題為 LOINC 85290-5（條件 B）時，valueCodeableConcept 恰有一個 coding 屬於 CRCSurgicalMarginAnswerVS（LL4381-1）。"
Severity: #error
Expression: "code.coding.where(system = 'http://loinc.org' and code = '85290-5').exists() implies value.ofType(CodeableConcept).coding.where(memberOf('https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-surgical-margin-answer')).count() = 1"

Invariant: crc-hrf-c-answer
Description: "問題為 LOINC 59544-7（條件 C）時，valueCodeableConcept 恰有一個 coding 屬於 CRCLymphovascularInvasionAnswerVS（LL906-9）。"
Severity: #error
Expression: "code.coding.where(system = 'http://loinc.org' and code = '59544-7').exists() implies value.ofType(CodeableConcept).coding.where(memberOf('https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-lymphovascular-invasion-answer')).count() = 1"

Invariant: crc-hrf-d-answer
Description: "問題為 LOINC 33732-9（條件 D）時，valueCodeableConcept 恰有一個 coding 屬於 CRCHistologicGradeAnswerVS（SNOMED CT G1–G4）。"
Severity: #error
Expression: "code.coding.where(system = 'http://loinc.org' and code = '33732-9').exists() implies value.ofType(CodeableConcept).coding.where(memberOf('https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/ValueSet/crc-histologic-grade-answer')).count() = 1"

// 條件 A 記載於大腸鏡檢報告，屬於處置結果（category = procedure），不是檢驗結果。
Profile: CRCColonoscopyHighRiskFeature
Parent: $TWCoreClinicalResult
Id: crc-colonoscopy-high-risk-feature
Title: "惡性息肉大腸鏡高風險條件（A）"
Description: "大腸鏡檢報告記載的條件 A：息肉未完全被切除。以本地代碼加 valueBoolean 表達：true 表示條件 A 成立，false 表示不成立，未記載者不建立本 Observation。（條件 B–D 改用 CRCPathologyHighRiskFeature 的 LOINC 問題加答案，只有條件 A 仍用 boolean。）effective[x] 為大腸鏡檢日期。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* status MS
* category[twcore] 1..1
* category[twcore] = $ObservationCategory#procedure
* code 1..1 MS
* code from CRCColonoscopyHighRiskFeatureVS (required)
* subject 1..1 MS
* focus 1..1 MS
* focus only Reference(CRCMalignantPolypCondition)
* focus ^short = "此條件所屬的惡性息肉（原發腫瘤）"
* effective[x] 1..1 MS
* value[x] 1..1 MS
* value[x] only boolean

Profile: CRCCurativeResectionProcedure
Parent: $TWOncoCancerRelatedProcedure
Id: crc-curative-resection-procedure
Title: "惡性息肉後續治癒性切除"
Description: "指標 1 分子的治癒性切除，繼承 TW Oncology Core 的癌症相關處置。performed[x] 為手術日期（以臺灣時間 +08:00 取日期，見已知歧義 A-05），reasonReference 指向所治療的惡性息肉。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* status MS
* code 1..1 MS
* code from CRCCurativeResectionVS (required)
* subject 1..1 MS
* reasonReference 1..* MS
* reasonReference only Reference(CRCMalignantPolypCondition)
* reasonReference ^short = "此切除所治療的惡性息肉（原發腫瘤）"
* performed[x] 1..1 MS
* performed[x] only dateTime or Period
