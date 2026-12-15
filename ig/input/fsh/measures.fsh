// 大腸癌核心測量指標：3 個 Measure 與其共用 CQL Library。
// 每個 population 的 criteria.expression 對應 CQL 的 define 名稱，criteria 來源為
// mappings/crc-core-indicator-criteria.csv。CSV、CQL 與 reference/crc_indicators.py
// 必須逐條對齊，tests/test_specification.py 與 CQL 執行測試會檢查。

Instance: ColorectalCancerCoreIndicatorsLibrary
InstanceOf: Library
Usage: #definition
Title: "大腸癌核心測量指標 CQL Library"
Description: "115 年大腸癌診療核心測量指標 3 項的群體條件。癌登個案是癌登長表 IG 的 Composition，欄位值與共通收錄規則由癌登長表 IG 的 TWCRLFCommon 與 TWCancerQICommon 函式庫提供，本函式庫只寫大腸癌特有的條件。指標 2、3 讀癌登長表欄位，指標 1 為醫院自行申報，另外讀取連到原發腫瘤的臨床事實。"
* id = "ColorectalCancerCoreIndicators"
* url = "https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerCoreIndicators"
* language = #zh-TW
* name = "ColorectalCancerCoreIndicators"
* version = "0.2.0-preview.3"
* date = "2026-12-15"
* insert HPASourceCitation
* status = #draft
* experimental = false
* type = $LibraryType#logic-library
* content.id = "ig-loader-ColorectalCancerCoreIndicators.cql"
* meta.profile[0] = "http://hl7.org/fhir/uv/crmi/StructureDefinition/crmi-shareablelibrary"
* meta.profile[1] = "http://hl7.org/fhir/uv/crmi/StructureDefinition/crmi-computablelibrary"
* meta.profile[2] = "http://hl7.org/fhir/uv/crmi/StructureDefinition/crmi-publishablelibrary"
* meta.profile[3] = "http://hl7.org/fhir/uv/crmi/StructureDefinition/crmi-executablelibrary"
* meta.profile[4] = "http://hl7.org/fhir/uv/cql/StructureDefinition/cql-library"

Instance: ColorectalCancerSupplementaryRulesLibrary
InstanceOf: Library
Usage: #definition
Title: "大腸癌補充判讀規則 CQL Library"
Description: "臨床醫師提供的院內品質指標與判讀規則中，國民健康署核心指標以外的部分：MMR、RAS、BRAF、HER2、PD-L1 的判讀，以及多專科團隊會議討論。判讀邏輯在臺灣腫瘤基礎實作指引（腫瘤基礎 IG）的共用函式庫 TWOncoCommon，本函式庫決定取用範圍與大腸直腸癌的團隊別。沒有對應的 Measure，結果是病人層級的判讀，不是國民健康署公告的指標。"
* id = "ColorectalCancerSupplementaryRules"
* url = "https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerSupplementaryRules"
* language = #zh-TW
* name = "ColorectalCancerSupplementaryRules"
* version = "0.2.0-preview.3"
* date = "2026-12-15"
* status = #draft
* experimental = false
* type = $LibraryType#logic-library
* content.id = "ig-loader-ColorectalCancerSupplementaryRules.cql"
* meta.profile[0] = "http://hl7.org/fhir/uv/crmi/StructureDefinition/crmi-shareablelibrary"
* meta.profile[1] = "http://hl7.org/fhir/uv/crmi/StructureDefinition/crmi-computablelibrary"
* meta.profile[2] = "http://hl7.org/fhir/uv/crmi/StructureDefinition/crmi-publishablelibrary"
* meta.profile[3] = "http://hl7.org/fhir/uv/crmi/StructureDefinition/crmi-executablelibrary"
* meta.profile[4] = "http://hl7.org/fhir/uv/cql/StructureDefinition/cql-library"

// Measure metadata follows CQF Measures / CRMI conventions.
// - date: when this artifact last changed (not the HPA date). The HPA
//   announcement and revision dates are cited in relatedArtifact instead.
// - effectivePeriod: the 115 indicator set applies from its announcement on
//   2026-04-20. No end date: HPA states none, and the next annual revision
//   supersedes it (see known-ambiguities A-16).
// - population basis: Composition (cqm-populationBasis). The indicators count
//   registry cases. A registry case is one TWCR_LF Composition, so every
//   population returns a list of Compositions (same as the other cancer QI IGs).
// - conformance: CQM computable proportion measure + CQL measure. Not claimed:
//   cqm-publishablemeasure, which needs version-independent / version-specific
//   / short-name identifiers and endorsement metadata a draft does not have.
RuleSet: HPASourceCitation
* relatedArtifact[0].type = #citation
* relatedArtifact[0].label = "HPA-115"
* relatedArtifact[0].display = "衛生福利部國民健康署，公告修訂「115年癌症診療核心測量指標」，115/04/20 發布，大腸癌附件1、附件2 於 115/06/18 修訂，公告頁 115/06/25 更新"
* relatedArtifact[0].url = "https://www.hpa.gov.tw/Pages/Detail.aspx?nodeid=129&pid=20013"

RuleSet: CRCMeasureCommon
* language = #zh-TW
* version = "0.2.0-preview.3"
* status = #draft
* experimental = false
* date = "2026-12-15"
* effectivePeriod.start = "2026-04-20"
* insert HPASourceCitation
* subjectCodeableConcept = http://hl7.org/fhir/resource-types#Patient
* type = $MeasureType#process
* library = "https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Library/ColorectalCancerCoreIndicators"
* scoring = $MeasureScoring#proportion
* improvementNotation = $MeasureImprovement#increase
* meta.profile[0] = "http://hl7.org/fhir/uv/cqm/StructureDefinition/cqm-proportionmeasure"
* meta.profile[1] = "http://hl7.org/fhir/uv/cqm/StructureDefinition/cqm-cqlmeasure"
* extension[0].url = "http://hl7.org/fhir/uv/cqm/StructureDefinition/cqm-populationBasis"
* extension[0].valueCode = #Composition
* group.extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.linkId"
* group.extension[0].valueString = "main"

Instance: ColorectalCancerCoreIndicator01
InstanceOf: Measure
Usage: #definition
Title: "大腸癌指標1－惡性息肉於病理報告後 12 週內接受治癒性切除的比率"
Description: "malignant polyp(T1 cancer) 若有下列 A.B.C.D.之一，於病理報告後 12 週內接受治癒性切除(curative resection)的比率。A.大腸鏡檢報告指出息肉未完全被切除，B.手術切除外緣之癌細胞呈陽性，C.癌細胞已侵犯淋巴或靜脈組織，D.病理顯示為第 3 級或屬分化不全之癌細胞。資料來源：醫院自行申報（癌登資料指標分母僅能提供條件 B/D）。評估面：過程面，品質面：及時性(IOM)，證據等級 1+ (SIGN)。"
* id = "crc-qi-01"
* text.status = #additional
* text.div = "<div xmlns=\"http://www.w3.org/1999/xhtml\" lang=\"zh-TW\" xml:lang=\"zh-TW\"><p>群體條件（CQL define 名稱，定義於 Library ColorectalCancerCoreIndicators）。每個群體回傳癌登個案（癌登長表 IG 的 Composition）的清單。</p><table><thead><tr><th>群體</th><th>條件</th></tr></thead><tbody><tr><td>Initial Population</td><td>共通收錄（由 癌登長表 IG 的 TWCancerQICommon 計算）：2.6 原發部位屬大腸癌癌別，2.5 最初診斷日期為有效日期、2024-01-01 起新診斷且在量測期間內，依註 1 同一病人、同院、同癌別只保留一筆代表個案，代表個案須為 class 1 或 2、非跨院治療、非治療前已死亡</td></tr><tr><td>Denominator 1</td><td>個案的原發腫瘤標示為 malignant polyp (T1) 且已確認，並記載 A、B、C、D 任一條件成立</td></tr><tr><td>Denominator 1 Exclusion</td><td>醫院依第五點（外院資料）以 CRCOutsideDataExclusion（code <code>excluded-qi01</code>）宣告者</td></tr><tr><td>Numerator 1</td><td>病理報告後 12 週（84 天）內接受治癒性切除</td></tr></tbody></table></div>"
* url = "https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Measure/crc-qi-01"
* name = "ColorectalCancerCoreIndicator01MalignantPolypResection"
* insert CRCMeasureCommon
* group.population[0].code = $MeasurePopulation#initial-population
* group.population[0].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[0].extension[0].valueString = "initial-population"
* group.population[0].criteria.language = #text/cql-identifier
* group.population[0].criteria.expression = "Initial Population"
* group.population[1].code = $MeasurePopulation#denominator
* group.population[1].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[1].extension[0].valueString = "denominator"
* group.population[1].criteria.language = #text/cql-identifier
* group.population[1].criteria.expression = "Denominator 1"
* group.population[2].code = $MeasurePopulation#denominator-exclusion
* group.population[2].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[2].extension[0].valueString = "denominator-exclusion"
* group.population[2].criteria.language = #text/cql-identifier
* group.population[2].criteria.expression = "Denominator 1 Exclusion"
* group.population[3].code = $MeasurePopulation#numerator
* group.population[3].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[3].extension[0].valueString = "numerator"
* group.population[3].criteria.language = #text/cql-identifier
* group.population[3].criteria.expression = "Numerator 1"
* supplementalData[0].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.supplementalData.linkId"
* supplementalData[0].extension[0].valueString = "outside-data-excluded"
* supplementalData[0].code.text = "第五點外院資料排除"
* supplementalData[0].usage = http://terminology.hl7.org/CodeSystem/measure-data-usage#supplemental-data
* supplementalData[0].description = "醫院依第五點以 CRCOutsideDataExclusion 宣告、自本指標排除的個案（供稽核）。"
* supplementalData[0].criteria.language = #text/cql-identifier
* supplementalData[0].criteria.expression = "Outside Data Excluded 1"

Instance: ColorectalCancerCoreIndicator02
InstanceOf: Measure
Usage: #definition
Title: "大腸癌指標2－病理期別第 I–III 期結腸癌手術病人淋巴結病理檢查 12 顆以上的比率"
Description: "病理期別第 I-III 期結腸癌(Colon Ca)手術病人，淋巴結病理檢查 12 顆以上的比率。部位＝Colon (C18)，但排除 Appendix (C18.1)，排除 Polyp 或 wide excision 之病人，結腸癌適用範圍不包含 GIST、NETs 與 high grade dysplasia。資料來源：癌登資料庫。評估面：過程面，品質面：有效性(IOM)，證據等級 2+ (SIGN)。"
* id = "crc-qi-02"
* text.status = #additional
* text.div = "<div xmlns=\"http://www.w3.org/1999/xhtml\" lang=\"zh-TW\" xml:lang=\"zh-TW\"><p>群體條件（CQL define 名稱，定義於 Library ColorectalCancerCoreIndicators）。每個群體回傳癌登個案（癌登長表 IG 的 Composition）的清單。</p><table><thead><tr><th>群體</th><th>條件</th></tr></thead><tbody><tr><td>Initial Population</td><td>共通收錄（由 癌登長表 IG 的 TWCancerQICommon 計算）：2.6 原發部位屬大腸癌癌別，2.5 最初診斷日期為有效日期、2024-01-01 起新診斷且在量測期間內，依註 1 同一病人、同院、同癌別只保留一筆代表個案，代表個案須為 class 1 或 2、非跨院治療、非治療前已死亡</td></tr><tr><td>Denominator 2</td><td>2.6=C18 排除 C18.1，4.1.4=30~90，3.13=I~III 期</td></tr><tr><td>Denominator 2 Exclusion</td><td>特殊組織型態（GIST、NETs、high grade dysplasia），或醫院依第五點（外院資料）以 CRCOutsideDataExclusion（code <code>excluded-qi02</code>）宣告者</td></tr><tr><td>Numerator 2</td><td>2.14 區域淋巴結檢查數目=12~90</td></tr></tbody></table></div>"
* url = "https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Measure/crc-qi-02"
* name = "ColorectalCancerCoreIndicator02ColonLymphNodes"
* insert CRCMeasureCommon
* group.population[0].code = $MeasurePopulation#initial-population
* group.population[0].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[0].extension[0].valueString = "initial-population"
* group.population[0].criteria.language = #text/cql-identifier
* group.population[0].criteria.expression = "Initial Population"
* group.population[1].code = $MeasurePopulation#denominator
* group.population[1].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[1].extension[0].valueString = "denominator"
* group.population[1].criteria.language = #text/cql-identifier
* group.population[1].criteria.expression = "Denominator 2"
* group.population[2].code = $MeasurePopulation#denominator-exclusion
* group.population[2].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[2].extension[0].valueString = "denominator-exclusion"
* group.population[2].criteria.language = #text/cql-identifier
* group.population[2].criteria.expression = "Denominator 2 Exclusion"
* group.population[3].code = $MeasurePopulation#numerator
* group.population[3].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[3].extension[0].valueString = "numerator"
* group.population[3].criteria.language = #text/cql-identifier
* group.population[3].criteria.expression = "Numerator 2"
* supplementalData[0].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.supplementalData.linkId"
* supplementalData[0].extension[0].valueString = "outside-data-excluded"
* supplementalData[0].code.text = "第五點外院資料排除"
* supplementalData[0].usage = http://terminology.hl7.org/CodeSystem/measure-data-usage#supplemental-data
* supplementalData[0].description = "醫院依第五點以 CRCOutsideDataExclusion 宣告、自本指標排除的個案（供稽核）。"
* supplementalData[0].criteria.language = #text/cql-identifier
* supplementalData[0].criteria.expression = "Outside Data Excluded 2"

Instance: ColorectalCancerCoreIndicator03
InstanceOf: Measure
Usage: #definition
Title: "大腸癌指標3－第 II、III 期直腸癌病人 6 週內開始治療的比率"
Description: "第 II、III 期(臨床期別為主)直腸癌(Rectum Ca)病人，6 週內開始治療(手術或放療或 CCRT)的比率。部位 C19-20，僅納入 class 1（限制診斷與治療同一醫院病人）。資料來源：癌登資料庫。評估面：過程面，品質面：及時性(IOM)，證據等級 2+ (SIGN)。"
* id = "crc-qi-03"
* text.status = #additional
* text.div = "<div xmlns=\"http://www.w3.org/1999/xhtml\" lang=\"zh-TW\" xml:lang=\"zh-TW\"><p>群體條件（CQL define 名稱，定義於 Library ColorectalCancerCoreIndicators）。每個群體回傳癌登個案（癌登長表 IG 的 Composition）的清單。</p><table><thead><tr><th>群體</th><th>條件</th></tr></thead><tbody><tr><td>Initial Population</td><td>共通收錄（由 癌登長表 IG 的 TWCancerQICommon 計算）：2.6 原發部位屬大腸癌癌別，2.5 最初診斷日期為有效日期、2024-01-01 起新診斷且在量測期間內，依註 1 同一病人、同院、同癌別只保留一筆代表個案，代表個案須為 class 1 或 2、非跨院治療、非治療前已死亡</td></tr><tr><td>Denominator 3</td><td>2.6=C19、C20，2.3=class 1，3.7=2、3 期</td></tr><tr><td>Denominator 3 Exclusion</td><td>醫院依第五點（外院資料）以 CRCOutsideDataExclusion（code <code>excluded-qi03</code>）宣告者</td></tr><tr><td>Numerator 3</td><td>4.1 首次療程開始日期 − 2.12 首次顯微鏡檢證實日期 ≦ 42 天</td></tr></tbody></table></div>"
* url = "https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/Measure/crc-qi-03"
* name = "ColorectalCancerCoreIndicator03RectalTimeToTreatment"
* insert CRCMeasureCommon
* group.population[0].code = $MeasurePopulation#initial-population
* group.population[0].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[0].extension[0].valueString = "initial-population"
* group.population[0].criteria.language = #text/cql-identifier
* group.population[0].criteria.expression = "Initial Population"
* group.population[1].code = $MeasurePopulation#denominator
* group.population[1].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[1].extension[0].valueString = "denominator"
* group.population[1].criteria.language = #text/cql-identifier
* group.population[1].criteria.expression = "Denominator 3"
* group.population[2].code = $MeasurePopulation#denominator-exclusion
* group.population[2].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[2].extension[0].valueString = "denominator-exclusion"
* group.population[2].criteria.language = #text/cql-identifier
* group.population[2].criteria.expression = "Denominator 3 Exclusion"
* group.population[3].code = $MeasurePopulation#numerator
* group.population[3].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.group.population.linkId"
* group.population[3].extension[0].valueString = "numerator"
* group.population[3].criteria.language = #text/cql-identifier
* group.population[3].criteria.expression = "Numerator 3"
* supplementalData[0].extension[0].url = "http://hl7.org/fhir/5.0/StructureDefinition/extension-Measure.supplementalData.linkId"
* supplementalData[0].extension[0].valueString = "outside-data-excluded"
* supplementalData[0].code.text = "第五點外院資料排除"
* supplementalData[0].usage = http://terminology.hl7.org/CodeSystem/measure-data-usage#supplemental-data
* supplementalData[0].description = "醫院依第五點以 CRCOutsideDataExclusion 宣告、自本指標排除的個案（供稽核）。"
* supplementalData[0].criteria.language = #text/cql-identifier
* supplementalData[0].criteria.expression = "Outside Data Excluded 3"
