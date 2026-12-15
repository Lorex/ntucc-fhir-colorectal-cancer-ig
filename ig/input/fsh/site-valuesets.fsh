// 指標所用的原發部位範圍，以 ICD-O-3 部位碼值集發布。
// 原發部位本身由 TWCR_LF 的 lf-PrimaryCancer-profile（沿用 TW Oncology Core 的表示法）承載，
// 本 IG 不再自行定義組織型態 Extension。CQL 以長表原始值（例如 C187）比對同一份清單，
// tests/test_specification.py 會核對值集、CQL 與參考實作三邊一致。

ValueSet: CRCColonExcludingAppendixVS
Id: crc-colon-excluding-appendix
Title: "結腸（不含闌尾）"
Description: "指標 2 適用範圍：C18.0–C18.9，不包含 Appendix C18.1（115/06/18 附件1）。criterion D2-SITE。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* $ICDO3#C18.0
* $ICDO3#C18.2
* $ICDO3#C18.3
* $ICDO3#C18.4
* $ICDO3#C18.5
* $ICDO3#C18.6
* $ICDO3#C18.7
* $ICDO3#C18.8
* $ICDO3#C18.9

ValueSet: CRCRectosigmoidRectumVS
Id: crc-rectosigmoid-rectum
Title: "直腸乙狀結腸交界與直腸"
Description: "指標 3 適用範圍：C19–20。criterion D3-SITE。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* $ICDO3#C19.9
* $ICDO3#C20.9

ValueSet: CRCColorectalCategoryVS
Id: crc-colorectal-category
Title: "癌別「大腸癌」"
Description: "註1 重複個案判定所用之癌別：結腸（不含闌尾）與直腸乙狀結腸交界、直腸。C21 不屬之（本 IG 決定，待確認）。criterion IP-SCOPE。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* $ICDO3#C18.0
* $ICDO3#C18.2
* $ICDO3#C18.3
* $ICDO3#C18.4
* $ICDO3#C18.5
* $ICDO3#C18.6
* $ICDO3#C18.7
* $ICDO3#C18.8
* $ICDO3#C18.9
* $ICDO3#C19.9
* $ICDO3#C20.9

ValueSet: CRCColonoscopyVS
Id: crc-colonoscopy
Title: "大腸鏡檢查"
Description: "大腸鏡檢查的處置代碼。條件 A（大腸鏡檢報告指出息肉未完全被切除）的來源報告屬於這類檢查。條件 A 目前仍以 CRCColonoscopyHighRiskFeature 表示，這個值集供日後改以處置或報告資源表示時使用（見已知歧義與待確認事項）。"
* ^status = #draft
* ^experimental = false
* ^language = #zh-TW
* $SCT#73761001 "Colonoscopy"
