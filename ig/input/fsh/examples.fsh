// 完全合成範例：不代表任何真實病人，不可用於臨床或申報。
//
// 癌登個案的範例是 TWCR_LF 的文件 Bundle（ig/input/examples/Bundle-crc-case-*.json），由
// ig/tools/examples/build-examples.js 產生，不寫在 FSH。這裡是指標 1 另外需要的臨床事實，
// 它們參照的病人與原發腫瘤（Patient/crc-patient-polyp、Condition/crc-malignant-polyp）
// 也由同一支腳本產生，內容與 Bundle crc-case-polyp-t1 的個案相同。

RuleSet: SyntheticTag
* meta.tag = https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/CodeSystem/fixture-tag#synthetic

Instance: CRCPolypFeatureMarginExample
InstanceOf: CRCPathologyHighRiskFeature
Usage: #example
Title: "合成條件 B：切緣陽性"
Description: "完全合成範例：病理報告記載切緣有癌細胞，條件 B 成立。"
* id = "crc-polyp-feature-b"
* language = #zh-TW
* insert SyntheticTag
* status = #final
* category[twcore] = $ObservationCategory#laboratory
* code = $LOINC#85290-5 "Surgical margin tumor involvement [Presence] in Colorectal cancer specimen by Light microscopy"
* subject = Reference(Patient/crc-patient-polyp)
* focus = Reference(Condition/crc-malignant-polyp)
* effectiveDateTime = "2025-02-25"
* valueCodeableConcept = $LOINC#LA27251-0 "Surgical margin involved by tumor"

Instance: CRCPolypFeatureIncompleteExample
InstanceOf: CRCColonoscopyHighRiskFeature
Usage: #example
Title: "合成條件 A：大腸鏡檢報告指出息肉未完全切除"
Description: "完全合成範例：大腸鏡檢報告記載息肉未完全被切除，條件 A 成立。"
* id = "crc-polyp-feature-a"
* language = #zh-TW
* insert SyntheticTag
* status = #final
* category[twcore] = $ObservationCategory#procedure
* code = CRCIndicatorConceptCodeSystem#criterion-a-polyp-incompletely-excised
* subject = Reference(Patient/crc-patient-polyp)
* focus = Reference(Condition/crc-malignant-polyp)
* effectiveDateTime = "2025-02-25"
* valueBoolean = true

Instance: CRCPolypPathologyReportExample
InstanceOf: CRCMalignantPolypPathologyReport
Usage: #example
Title: "合成惡性息肉病理報告"
Description: "完全合成範例，issued 是指標 1 的計時起點。"
* id = "crc-polyp-pathology-report"
* language = #zh-TW
* insert SyntheticTag
* status = #final
* category[pathology] = http://terminology.hl7.org/CodeSystem/v2-0074#SP "Surgical Pathology"
* code = $LOINC#11529-5 "Surgical pathology study"
* subject = Reference(Patient/crc-patient-polyp)
* issued = "2025-03-01T10:00:00+08:00"
* result = Reference(CRCPolypFeatureMarginExample)

Instance: CRCCurativeResectionExample
InstanceOf: CRCCurativeResectionProcedure
Usage: #example
Title: "合成治癒性切除（病理報告後第 84 天）"
Description: "完全合成範例，落在 12 週內，計入指標 1 分子。"
* id = "crc-curative-resection"
* language = #zh-TW
* insert SyntheticTag
* status = #completed
* code = CRCIndicatorConceptCodeSystem#curative-resection
* subject = Reference(Patient/crc-patient-polyp)
* reasonReference = Reference(Condition/crc-malignant-polyp)
* performedDateTime = "2025-05-24T09:00:00+08:00"

// ---------------------------------------------------------------------------
// 錯配修復（MMR）蛋白免疫組織化學染色：腫瘤基礎 IG 腫瘤標記檢驗的實例，每個蛋白一筆。
// 判讀規則（任一蛋白缺失即 dMMR）見「生物標記判讀」頁。
// dMMR 組：個案 E 的病人，MLH1 與 PMS2 缺失，MSH2 與 MSH6 保留。
// pMMR 組：個案 A 的病人，四個蛋白都保留。
// ---------------------------------------------------------------------------

RuleSet: CRCMMRProteinExample(protein, loinc, loincDisplay, sct, sctDisplay, result, patient)
* language = #zh-TW
* insert SyntheticTag
* status = #final
* category[twcore] = $ObservationCategory#laboratory
* code = $LOINC#{loinc} "{loincDisplay}"
* code.text = "{protein} 免疫組織化學染色"
* subject = Reference(Patient/{patient})
* effectiveDateTime = "2025-03-10"
* valueCodeableConcept = $SCT#{sct} "{sctDisplay}"
* valueCodeableConcept.text = "{result}"

Instance: CRCMMRDMMRMLH1Example
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 MMR 蛋白檢驗（dMMR 組）：MLH1 缺失"
Description: "完全合成範例：MLH1 免疫組織化學染色結果為缺失（Loss），記為 Absent。同組四筆合起來判讀為 dMMR。"
* id = "crc-mmr-dmmr-mlh1"
* insert CRCMMRProteinExample(MLH1, 81691-8, MLH-1 Ag [Presence] in Cancer specimen by Immune stain, 2667000, Absent, Loss, crc-patient-polyp)
* focus = Reference(Condition/crc-malignant-polyp)

Instance: CRCMMRDMMRPMS2Example
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 MMR 蛋白檢驗（dMMR 組）：PMS2 缺失"
Description: "完全合成範例：PMS2 免疫組織化學染色結果為缺失（Loss），記為 Absent。同組四筆合起來判讀為 dMMR。"
* id = "crc-mmr-dmmr-pms2"
* insert CRCMMRProteinExample(PMS2, 81694-2, PMS2 Ag [Presence] in Cancer specimen by Immune stain, 2667000, Absent, Loss, crc-patient-polyp)
* focus = Reference(Condition/crc-malignant-polyp)

Instance: CRCMMRDMMRMSH2Example
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 MMR 蛋白檢驗（dMMR 組）：MSH2 保留"
Description: "完全合成範例：MSH2 免疫組織化學染色結果為保留（Intact），記為 Present。同組四筆合起來判讀為 dMMR。"
* id = "crc-mmr-dmmr-msh2"
* insert CRCMMRProteinExample(MSH2, 81692-6, MSH-2 Ag [Presence] in Cancer specimen by Immune stain, 52101004, Present, Intact, crc-patient-polyp)
* focus = Reference(Condition/crc-malignant-polyp)

Instance: CRCMMRDMMRMSH6Example
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 MMR 蛋白檢驗（dMMR 組）：MSH6 保留"
Description: "完全合成範例：MSH6 免疫組織化學染色結果為保留（Intact），記為 Present。同組四筆合起來判讀為 dMMR。"
* id = "crc-mmr-dmmr-msh6"
* insert CRCMMRProteinExample(MSH6, 81693-4, MSH-6 Ag [Presence] in Cancer specimen by Immune stain, 52101004, Present, Intact, crc-patient-polyp)
* focus = Reference(Condition/crc-malignant-polyp)

Instance: CRCMMRPMMRMLH1Example
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 MMR 蛋白檢驗（pMMR 組）：MLH1 保留"
Description: "完全合成範例：MLH1 免疫組織化學染色結果為保留（Intact），記為 Present。同組四筆合起來判讀為 pMMR。"
* id = "crc-mmr-pmmr-mlh1"
* insert CRCMMRProteinExample(MLH1, 81691-8, MLH-1 Ag [Presence] in Cancer specimen by Immune stain, 52101004, Present, Intact, crc-patient-colon)

Instance: CRCMMRPMMRPMS2Example
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 MMR 蛋白檢驗（pMMR 組）：PMS2 保留"
Description: "完全合成範例：PMS2 免疫組織化學染色結果為保留（Intact），記為 Present。同組四筆合起來判讀為 pMMR。"
* id = "crc-mmr-pmmr-pms2"
* insert CRCMMRProteinExample(PMS2, 81694-2, PMS2 Ag [Presence] in Cancer specimen by Immune stain, 52101004, Present, Intact, crc-patient-colon)

Instance: CRCMMRPMMRMSH2Example
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 MMR 蛋白檢驗（pMMR 組）：MSH2 保留"
Description: "完全合成範例：MSH2 免疫組織化學染色結果為保留（Intact），記為 Present。同組四筆合起來判讀為 pMMR。"
* id = "crc-mmr-pmmr-msh2"
* insert CRCMMRProteinExample(MSH2, 81692-6, MSH-2 Ag [Presence] in Cancer specimen by Immune stain, 52101004, Present, Intact, crc-patient-colon)

Instance: CRCMMRPMMRMSH6Example
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 MMR 蛋白檢驗（pMMR 組）：MSH6 保留"
Description: "完全合成範例：MSH6 免疫組織化學染色結果為保留（Intact），記為 Present。同組四筆合起來判讀為 pMMR。"
* id = "crc-mmr-pmmr-msh6"
* insert CRCMMRProteinExample(MSH6, 81693-4, MSH-6 Ag [Presence] in Cancer specimen by Immune stain, 52101004, Present, Intact, crc-patient-colon)

// ---------------------------------------------------------------------------
// RAS、BRAF、HER2、PD-L1 與多專科團隊討論紀錄：腫瘤基礎 IG Profiles 的實例。
// 都是個案 E 的病人。依判讀規則：RAS 為 mutated（KRAS 偵測到變異）、BRAF 為 wild-type、
// HER2 為 negative（IHC 2+ 而 FISH 陰性）、PD-L1 CPS 為 15，2025 年有大腸直腸癌團隊的討論紀錄。
// ---------------------------------------------------------------------------

RuleSet: CRCBiomarkerCommon(date)
* language = #zh-TW
* insert SyntheticTag
* status = #final
* category[twcore] = $ObservationCategory#laboratory
* subject = Reference(Patient/crc-patient-polyp)
* focus = Reference(Condition/crc-malignant-polyp)
* effectiveDateTime = "{date}"

RuleSet: CRCVariantCommon(gene, hgnc)
* insert CRCBiomarkerCommon(2025-03-12)
* code = $LOINC#69548-6 "Genetic variant assessment"
* component[gene].code = $LOINC#48018-6 "Gene studied [ID]"
* component[gene].valueCodeableConcept = $HGNC#{hgnc} "{gene}"

Instance: CRCKRASMutatedExample
InstanceOf: $TWOncoGenomicVariant
Usage: #example
Title: "合成基因檢測：KRAS 偵測到變異"
Description: "完全合成範例：KRAS 偵測到變異（p.Gly12Asp）。依判讀規則，KRAS 或 NRAS 任一偵測到變異，RAS 即為 mutated。"
* id = "crc-kras-mutated"
* insert CRCVariantCommon(KRAS, HGNC:6407)
* valueCodeableConcept = $LOINC#LA9633-4 "Present"
* component[aminoAcidChange].code = $LOINC#48005-3 "Amino acid change (pHGVS)"
* component[aminoAcidChange].valueString = "p.Gly12Asp"
* component[dnaChange].code = $LOINC#48004-6 "DNA change (c.HGVS)"
* component[dnaChange].valueString = "c.35G>A"
* component[variantCategory].code = $LOINC#83005-9 "Variant category"
* component[variantCategory].valueCodeableConcept = $TWOncoVariantCategory#SNV "點突變"

Instance: CRCNRASWildTypeExample
InstanceOf: $TWOncoGenomicVariant
Usage: #example
Title: "合成基因檢測：NRAS 未偵測到變異"
Description: "完全合成範例：NRAS 有檢測而且沒有偵測到變異。"
* id = "crc-nras-wild-type"
* insert CRCVariantCommon(NRAS, HGNC:7989)
* valueCodeableConcept = $LOINC#LA9634-2 "Absent"

Instance: CRCBRAFWildTypeExample
InstanceOf: $TWOncoGenomicVariant
Usage: #example
Title: "合成基因檢測：BRAF 未偵測到變異"
Description: "完全合成範例：BRAF 有檢測而且沒有偵測到變異，判讀為 wild-type。"
* id = "crc-braf-wild-type"
* insert CRCVariantCommon(BRAF, HGNC:1097)
* valueCodeableConcept = $LOINC#LA9634-2 "Absent"

Instance: CRCHER2IHCExample
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 HER2 免疫組織化學染色：2+"
Description: "完全合成範例：HER2 免疫組織化學染色分數 2+，依判讀規則要再看 FISH 結果。"
* id = "crc-her2-ihc-2plus"
* insert CRCBiomarkerCommon(2025-03-10)
* code = $LOINC#18474-7 "HER2 Ag [Presence] in Tissue by Immune stain"
* valueCodeableConcept = $TWOncoIHCScore#2+ "2+"

Instance: CRCHER2FISHExample
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 HER2 FISH：陰性"
Description: "完全合成範例：HER2 螢光原位雜交（FISH）結果為陰性。與 IHC 2+ 合起來判讀為 HER2 negative。"
* id = "crc-her2-fish-negative"
* insert CRCBiomarkerCommon(2025-03-17)
* code = $LOINC#31150-6 "ERBB2 gene duplication [Presence] in Tissue by FISH"
* valueCodeableConcept = $SCT#260385009 "Negative"

Instance: CRCPDL1CPSExample
InstanceOf: $TWOncoTumorMarkerTest
Usage: #example
Title: "合成 PD-L1 綜合陽性分數：CPS 15"
Description: "完全合成範例：PD-L1 綜合陽性分數（CPS）為 15。判讀規則只取數值。"
* id = "crc-pdl1-cps-15"
* insert CRCBiomarkerCommon(2025-03-10)
* code = $TWOncoBiomarkerCode#PDL1-CPS "PD-L1 Combined Positive Score"
* valueQuantity.value = 15

Instance: CRCMDTNoteExample
InstanceOf: $TWOncoTumorBoardNote
Usage: #example
Title: "合成多專科團隊討論紀錄：大腸直腸癌團隊"
Description: "完全合成範例：大腸直腸癌多專科團隊於 2025-03-20 討論個案 E 的紀錄，含分期、治療計畫與討論內容三段。"
* id = "crc-mdt-note"
* language = #zh-TW
* insert SyntheticTag
* status = #final
* type = $LOINC#85231-9 "Tumor Board Note"
* subject = Reference(Patient/crc-patient-polyp)
* date = "2025-03-20T17:30:00+08:00"
* author = Reference(Organization/crc-organization-synthetic) "國立臺灣大學醫學院附設醫院癌醫中心分院"
* title = "大腸直腸癌多專科團隊討論紀錄（合成）"
* event.code = $TWOncoTumorBoardTeam#CRC "大腸直腸癌"
* event.period.start = "2025-03-20"
* section[stage].title = "分期"
* section[stage].code = $LOINC#21908-9 "Stage group.clinical Cancer"
* section[stage].text.status = #generated
* section[stage].text.div = "<div xmlns=\"http://www.w3.org/1999/xhtml\">乙狀結腸惡性息肉，病理分期 pT1。（合成內容）</div>"
* section[stage].entry = Reference(Condition/crc-malignant-polyp)
* section[plan].title = "治療計畫"
* section[plan].code = $LOINC#18776-5 "Plan of care note"
* section[plan].text.status = #generated
* section[plan].text.div = "<div xmlns=\"http://www.w3.org/1999/xhtml\">息肉切除切緣有殘存癌細胞，建議於 12 週內接受治癒性切除。（合成內容）</div>"
* section[discussion].title = "討論內容"
* section[discussion].code = $LOINC#51848-0 "Evaluation note"
* section[discussion].text.status = #generated
* section[discussion].text.div = "<div xmlns=\"http://www.w3.org/1999/xhtml\">團隊確認高風險條件與後續手術安排。（合成內容）</div>"

CodeSystem: CRCFixtureTagCodeSystem
Id: fixture-tag
Title: "合成資料標記"
Description: "標記完全合成、不得用於臨床或申報的範例與測試資料。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* ^caseSensitive = true
* #synthetic "完全合成資料"
