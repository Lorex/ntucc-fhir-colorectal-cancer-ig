// 大腸癌指標計算所需的資料項目。只列三項指標與共通收錄規則實際會讀到的項目，
// 每個項目對應到 TWCR_LF 或本指引的 Profile 元素。癌症登記長表的完整欄位（含欄位序號）
// 由 TWCR_LF 的邏輯模型維護，這裡不重複。
Logical: CRCIndicatorDataModel
Id: CRCIndicatorDataModel
Title: "大腸癌指標計算資料項目邏輯模型"
Description: "計算大腸癌診療核心測量指標所需的資料項目，一筆資料代表一個癌症登記長表個案。癌登欄位對應到臺灣癌症登記長表實作指引（TWCR_LF）的 Profiles，指標 1 的臨床事實與第五點外院資料宣告對應到本指引的 Profiles，見 Mappings 頁籤。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* registryCase 1..1 BackboneElement "癌症登記個案" "一個癌症登記長表個案。同一位病人可以有多個個案。"
  * status 1..1 code "個案文件狀態" "個案文件的狀態。只有狀態為 final 或 amended 的個案納入計算。"
  * reportingHospital 1..1 Identifier "申報醫院代碼" "申報本個案的醫院代碼（長表 1.1），用來判定院內重複個案。"
* patient 1..1 BackboneElement "病人" "個案所屬的病人。"
  * vitalStatus 1..1 boolean "生存狀態" "病人是否已死亡（長表 5.4），用來判定治療前已死亡。"
  * lastContactOrDeathDate 0..1 dateTime "最後聯絡或死亡日期" "病人最後聯絡日期，病人已死亡時為死亡日期（長表 5.3）。"
* caseClassification 1..1 BackboneElement "個案分類" "個案在申報醫院的診斷與治療情形。"
  * classOfCase 1..1 CodeableConcept "個案分類" "個案於申報醫院診斷與治療的分類（長表 2.3）。指標只收分類為 1 或 2 的個案，指標 3 只收分類 1。"
  * classOfCase from https://ig.fhir.tw/twcrlf/ValueSet/lf-ClassOfCase-valueset (required)
  * diagnosisStatus 1..1 CodeableConcept "診斷狀態分類" "個案的診斷是否在申報醫院完成（長表 2.3.1），用來判定跨院治療。"
  * diagnosisStatus from https://ig.fhir.tw/twcrlf/ValueSet/lf-ClassOfDiaSta-valueset (required)
  * treatmentStatus 1..1 CodeableConcept "治療狀態分類" "個案的首次療程是否在申報醫院完成（長表 2.3.2），用來判定跨院治療與治療前已死亡。"
  * treatmentStatus from https://ig.fhir.tw/twcrlf/ValueSet/lf-ClassOfTreatSta-valueset (required)
* diagnosis 1..1 BackboneElement "診斷" "原發腫瘤的診斷資料。"
  * diagnosisDate 1..1 dateTime "最初診斷日期" "個案最初被診斷為癌症的日期（長表 2.5），用來判定是否在收錄期間內。"
  * microscopicConfirmationDate 0..1 dateTime "首次顯微鏡檢證實日期" "首次以顯微鏡檢證實癌症的日期（長表 2.12），是指標 3 的計時起點。"
  * primarySite 1..1 CodeableConcept "原發部位" "原發腫瘤的部位（長表 2.6），以 ICD-O-3 部位碼表示。指標 2 收結腸（不含闌尾），指標 3 收直腸乙狀結腸交界與直腸。"
  * primarySite from https://ig.fhir.tw/oncology-core/ValueSet/icd-o-3-topography (required)
  * histologyAndBehavior 1..1 CodeableConcept "組織型態與性態" "原發腫瘤的組織型態與性態（長表 2.8、2.9），以 ICD-O-3 形態碼表示，用來判定指標 2 的特殊組織型態排除。"
  * histologyAndBehavior from https://ig.fhir.tw/oncology-core/ValueSet/icd-o-3-morphology (required)
* stageAndPathology 1..1 BackboneElement "期別與病理" "原發腫瘤的 AJCC 期別組合與淋巴結檢查。"
  * clinicalStageGroup 1..1 CodeableConcept "臨床期別組合" "治療前依臨床檢查判定的期別組合（長表 3.7），指標 3 以它選取分母。"
  * clinicalStageGroup from https://ig.fhir.tw/twcrlf/ValueSet/lf-CliStageGroup-valueset (required)
  * pathologicStageGroup 1..1 CodeableConcept "病理期別組合" "手術後依病理檢查判定的期別組合（長表 3.13），指標 2 以它選取分母。"
  * pathologicStageGroup from https://ig.fhir.tw/twcrlf/ValueSet/lf-PathStageGroup-valueset (required)
  * regionalNodesExamined[x] 1..1 CodeableConcept or Quantity "區域淋巴結檢查數目" "病理檢查的區域淋巴結數目（長表 2.14），是指標 2 的分子。實際顆數以 Quantity 表示，95 到 99 等特殊碼以 CodeableConcept 表示。"
* treatment 1..1 BackboneElement "首次療程" "個案的首次療程資料。"
  * firstCourseStartDate 0..1 dateTime "首次療程開始日期" "首次療程開始的日期（長表 4.1），用來判定治療前已死亡，也是指標 3 的計時終點。"
  * primarySiteSurgery 1..1 CodeableConcept "申報醫院原發部位手術方式" "個案在申報醫院接受的原發部位手術方式（長表 4.1.4），用來判定指標 2 的分母。"
  * primarySiteSurgery from https://ig.fhir.tw/twcrlf/ValueSet/lf-SurProcOfPriSite-valueset (required)
* malignantPolyp 0..1 BackboneElement "指標 1 臨床事實" "惡性息肉（T1）個案在癌症登記長表以外、由醫院自行申報的臨床事實。只有計算指標 1 時需要。"
  * isMalignantPolyp 1..1 CodeableConcept "惡性息肉標示" "個案的原發腫瘤是切除的息肉中出現的 T1 腺癌。"
  * pathologyReportDate 1..1 instant "病理報告日期" "確立惡性息肉診斷的病理報告發出時間，指標 1 的 12 週由此起算。"
  * incompletelyExcised 0..1 boolean "條件 A：息肉未完全被切除" "大腸鏡檢報告是否指出息肉未完全被切除。"
  * marginInvolvement 0..1 CodeableConcept "條件 B：切緣癌細胞" "病理報告記載的手術切除外緣癌細胞情形。"
  * marginInvolvement from CRCSurgicalMarginAnswerVS (required)
  * lymphovascularInvasion 0..1 CodeableConcept "條件 C：淋巴血管侵犯" "病理報告記載的淋巴或靜脈組織侵犯情形。"
  * lymphovascularInvasion from CRCLymphovascularInvasionAnswerVS (required)
  * histologicGrade 0..1 CodeableConcept "條件 D：組織學分級" "病理報告記載的組織學分級。"
  * histologicGrade from CRCHistologicGradeAnswerVS (required)
  * curativeResectionDate 0..* dateTime "治癒性切除日期" "後續治癒性切除的手術日期，用來判定指標 1 的分子。"
* outsideDataExclusion 0..3 BackboneElement "第五點外院資料" "醫院依說明檔第五點宣告個案自某一項指標排除。每項指標至多一筆。"
  * indicator 1..1 CodeableConcept "排除的指標" "宣告自哪一項指標排除。"
  * indicator from CRCOutsideDataIndicatorVS (required)
  * reason 1..1 CodeableConcept "排除理由" "第五點的哪一種情形。"
  * reason from CRCOutsideDataReasonVS (required)

Mapping: CRCIndicatorDataModelToProfiles
Id: profiles
Source: CRCIndicatorDataModel
Target: "https://ig.fhir.tw/twcrlf"
Title: "對應至 TWCR_LF 與本指引的 Profiles"
Description: "邏輯模型的資料項目對應到哪個 Profile 的哪個路徑。lf- 開頭的是臺灣癌症登記長表實作指引（TWCR_LF）的 Profiles，本指引繼承該指引並直接使用，crc- 開頭的是本指引定義的 Profiles。"
* registryCase -> "lf-Composition-profile"
* registryCase.status -> "lf-Composition-profile.status"
* registryCase.reportingHospital -> "lf-Organization-profile.identifier，由 lf-Composition-profile.author 參照"
* patient -> "lf-Patient-profile，由 lf-Composition-profile.subject 參照"
* patient.vitalStatus -> "lf-Patient-profile.deceasedBoolean"
* patient.lastContactOrDeathDate -> "lf-Patient-profile.extension:LastContactOrDeath"
* caseClassification -> "lf-Condition-profile"
* caseClassification.classOfCase -> "lf-Condition-profile.extension:ClassOfCase"
* caseClassification.diagnosisStatus -> "lf-Condition-profile.extension:ClassOfDiagnosisStatus"
* caseClassification.treatmentStatus -> "lf-Condition-profile.extension:ClassOfTreatmentStatus"
* diagnosis -> "lf-DateOfDiaCondition-profile、lf-DateOfFirMicroConfirm-profile 與 lf-PrimaryCancer-profile"
* diagnosis.diagnosisDate -> "lf-DateOfDiaCondition-profile.onsetPeriod.start"
* diagnosis.microscopicConfirmationDate -> "lf-DateOfFirMicroConfirm-profile.onsetDateTime"
* diagnosis.primarySite -> "lf-PrimaryCancer-profile.bodySite"
* diagnosis.histologyAndBehavior -> "lf-PrimaryCancer-profile.extension:histologyMorphologyBehavior"
* stageAndPathology -> "lf-CliStage-profile、lf-PathStage-profile 與 lf-RegLymNodesExa-profile"
* stageAndPathology.clinicalStageGroup -> "lf-CliStage-profile.valueCodeableConcept"
* stageAndPathology.pathologicStageGroup -> "lf-PathStage-profile.valueCodeableConcept"
* stageAndPathology.regionalNodesExamined[x] -> "lf-RegLymNodesExa-profile.value[x]（特殊碼為 valueCodeableConcept，實際顆數為 valueQuantity）"
* treatment -> "lf-FirCouOfTreatment-profile 與 lf-SurProcOfPriSite-profile"
* treatment.firstCourseStartDate -> "lf-FirCouOfTreatment-profile.performedPeriod.start"
* treatment.primarySiteSurgery -> "lf-SurProcOfPriSite-profile.code"
* malignantPolyp -> "crc-malignant-polyp-condition（同一筆資源也是個案的 lf-PrimaryCancer-profile）"
* malignantPolyp.isMalignantPolyp -> "crc-malignant-polyp-condition.code.coding:malignantPolyp"
* malignantPolyp.pathologyReportDate -> "crc-malignant-polyp-pathology-report.issued，由 crc-malignant-polyp-condition.evidence.detail 參照"
* malignantPolyp.incompletelyExcised -> "crc-colonoscopy-high-risk-feature.valueBoolean"
* malignantPolyp.marginInvolvement -> "crc-pathology-high-risk-feature.valueCodeableConcept（code 為 LOINC 85290-5）"
* malignantPolyp.lymphovascularInvasion -> "crc-pathology-high-risk-feature.valueCodeableConcept（code 為 LOINC 59544-7）"
* malignantPolyp.histologicGrade -> "crc-pathology-high-risk-feature.valueCodeableConcept（code 為 LOINC 33732-9）"
* malignantPolyp.curativeResectionDate -> "crc-curative-resection-procedure.performed[x]"
* outsideDataExclusion -> "crc-outside-data-exclusion"
* outsideDataExclusion.indicator -> "crc-outside-data-exclusion.code"
* outsideDataExclusion.reason -> "crc-outside-data-exclusion.valueCodeableConcept"
