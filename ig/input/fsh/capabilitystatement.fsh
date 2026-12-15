RuleSet: CapInteraction(resource, index, code, expectation)
* rest.resource[{resource}].interaction[{index}].code = #{code}
* rest.resource[{resource}].interaction[{index}].extension[0].url = $Expectation
* rest.resource[{resource}].interaction[{index}].extension[0].valueCode = #{expectation}

RuleSet: CapReadSearch(resource)
* insert CapInteraction({resource}, 0, read, SHALL)
* insert CapInteraction({resource}, 1, search-type, SHALL)

RuleSet: CapPatientSearch(resource)
* rest.resource[{resource}].searchParam[0].name = "patient"
* rest.resource[{resource}].searchParam[0].definition = "http://hl7.org/fhir/SearchParameter/clinical-patient"
* rest.resource[{resource}].searchParam[0].type = #reference
* rest.resource[{resource}].searchParam[0].extension[0].url = $Expectation
* rest.resource[{resource}].searchParam[0].extension[0].valueCode = #SHALL

RuleSet: CapUrlVersionSearch(resource, type)
* rest.resource[{resource}].searchParam[0].name = "url"
* rest.resource[{resource}].searchParam[0].definition = "http://hl7.org/fhir/SearchParameter/{type}-url"
* rest.resource[{resource}].searchParam[0].type = #uri
* rest.resource[{resource}].searchParam[0].extension[0].url = $Expectation
* rest.resource[{resource}].searchParam[0].extension[0].valueCode = #SHALL
* rest.resource[{resource}].searchParam[1].name = "version"
* rest.resource[{resource}].searchParam[1].definition = "http://hl7.org/fhir/SearchParameter/{type}-version"
* rest.resource[{resource}].searchParam[1].type = #token
* rest.resource[{resource}].searchParam[1].extension[0].url = $Expectation
* rest.resource[{resource}].searchParam[1].extension[0].valueCode = #SHOULD

Instance: CRCQIMeasureServer
InstanceOf: CapabilityStatement
Usage: #definition
Title: "大腸癌診療核心測量指標伺服器能力聲明"
* id = "crc-qi-server"
* url = "https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig/CapabilityStatement/crc-qi-server"
* version = "0.2.0-preview.1"
* name = "CRCQIMeasureServerCapabilityStatement"
* title = "大腸癌診療核心測量指標伺服器能力聲明"
* language = #zh-TW
* status = #draft
* experimental = false
* date = "2026-12-15"
* description = "計算大腸癌診療核心測量指標的 FHIR 伺服器應具備的能力：提供本指引的 Measure 與 Library，支援 Measure 的 $evaluate-measure 操作，並能讀取與查詢計算所需、符合 TWCR_LF Profiles 的癌症登記長表資料，以及符合本指引 Profiles 的指標 1 臨床事實與第五點外院資料宣告。"
* kind = #requirements
* fhirVersion = #4.0.1
* format[0] = #json
* format[1] = #xml
* rest.mode = #server
* rest.documentation = "伺服器必須（SHALL）支援 Measure 與 Library 的 read 與 search-type，以及 Measure 的 $evaluate-measure 操作。計算所需的癌症登記長表資料、指標 1 臨床事實與第五點外院資料宣告必須（SHALL）能以 read 與 search-type 取得。"

// Measure
* rest.resource[0].type = #Measure
* rest.resource[0].supportedProfile[0] = "http://hl7.org/fhir/uv/cqm/StructureDefinition/cqm-proportionmeasure"
* rest.resource[0].supportedProfile[1] = "http://hl7.org/fhir/uv/cqm/StructureDefinition/cqm-cqlmeasure"
* insert CapReadSearch(0)
* insert CapUrlVersionSearch(0, Measure)
* rest.resource[0].operation[0].name = "evaluate-measure"
* rest.resource[0].operation[0].definition = "http://hl7.org/fhir/OperationDefinition/Measure-evaluate-measure"
* rest.resource[0].operation[0].documentation = "以指定的收錄期間（periodStart、periodEnd）計算指標，回傳 MeasureReport。"
* rest.resource[0].operation[0].extension[0].url = $Expectation
* rest.resource[0].operation[0].extension[0].valueCode = #SHALL

// Library
* rest.resource[1].type = #Library
* rest.resource[1].supportedProfile[0] = "http://hl7.org/fhir/uv/cql/StructureDefinition/cql-library"
* insert CapReadSearch(1)
* insert CapUrlVersionSearch(1, Library)

// MeasureReport
* rest.resource[2].type = #MeasureReport
* insert CapInteraction(2, 0, read, SHOULD)
* insert CapInteraction(2, 1, search-type, SHOULD)

// 計算所需的癌症登記長表資料（TWCR_LF 的 Profiles）
* rest.resource[3].type = #Composition
* rest.resource[3].supportedProfile[0] = $LFComposition
* insert CapReadSearch(3)
* insert CapPatientSearch(3)

* rest.resource[4].type = #Patient
* rest.resource[4].supportedProfile[0] = $LFPatient
* insert CapReadSearch(4)

* rest.resource[5].type = #Organization
* rest.resource[5].supportedProfile[0] = $LFOrganization
* insert CapReadSearch(5)

// Condition：癌登欄位，加上本指引的惡性息肉
* rest.resource[6].type = #Condition
* rest.resource[6].supportedProfile[0] = $LFCondition
* rest.resource[6].supportedProfile[1] = $LFDateOfDiaCondition
* rest.resource[6].supportedProfile[2] = $LFDateOfFirMicroConfirm
* rest.resource[6].supportedProfile[3] = $LFPrimaryCancer
* rest.resource[6].supportedProfile[4] = Canonical(CRCMalignantPolypCondition)
* insert CapReadSearch(6)
* insert CapPatientSearch(6)

// Observation：癌登欄位，加上本指引的條件 A 到 D 與第五點外院資料宣告
* rest.resource[7].type = #Observation
* rest.resource[7].supportedProfile[0] = $LFCliStage
* rest.resource[7].supportedProfile[1] = $LFPathStage
* rest.resource[7].supportedProfile[2] = $LFRegLymNodesExa
* rest.resource[7].supportedProfile[3] = Canonical(CRCColonoscopyHighRiskFeature)
* rest.resource[7].supportedProfile[4] = Canonical(CRCPathologyHighRiskFeature)
* rest.resource[7].supportedProfile[5] = Canonical(CRCOutsideDataExclusion)
* insert CapReadSearch(7)
* insert CapPatientSearch(7)

// Procedure：癌登欄位，加上本指引的治癒性切除
* rest.resource[8].type = #Procedure
* rest.resource[8].supportedProfile[0] = $LFFirCouOfTreatment
* rest.resource[8].supportedProfile[1] = $LFSurProcOfPriSite
* rest.resource[8].supportedProfile[2] = Canonical(CRCCurativeResectionProcedure)
* insert CapReadSearch(8)
* insert CapPatientSearch(8)

* rest.resource[9].type = #DiagnosticReport
* rest.resource[9].supportedProfile[0] = Canonical(CRCMalignantPolypPathologyReport)
* insert CapReadSearch(9)
* insert CapPatientSearch(9)
