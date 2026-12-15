{% include disclaimer.md %}

本頁說明實作本指引時有關資料存取授權與安全的要求，供建置與維運系統的資訊人員閱讀。

實作者**建議應該（SHOULD）**了解與 FHIR 交易相關的[安全考量](http://hl7.org/fhir/R4/security.html)，特別是與以下相關：

- [通訊（Communication）](http://hl7.org/fhir/R4/security.html#http)
- [驗證（Authentication）](http://hl7.org/fhir/R4/security.html#authentication)
- [授權與存取控制（Authorization/Access Control）](http://hl7.org/fhir/R4/security.html#authorization/access%20control)
- [稽核日誌（Audit Logging）](http://hl7.org/fhir/R4/security.html#audit%20logging)
- [數位簽章（Digital Signatures）](http://hl7.org/fhir/R4/security.html#digital%20signatures)
- [安全標籤（Security Labels）](http://hl7.org/fhir/R4/security-labels.html)
- [說明（Narrative）](http://hl7.org/fhir/R4/security.html#narrative)

## 安全一致性要求

- 系統**建議應該（SHOULD）**保留各種交易的稽核日誌（audit logs），包含 `$evaluate-measure` 的呼叫者、量測期間與報告類型。
- 系統**建議應該（SHOULD）**符合 [FHIR 通訊安全（Communications Security）](http://hl7.org/fhir/R4/security.html#http)要求。
- 對於認證和授權，系統**建議應該（SHOULD）**支援用於用戶端與伺服器互動的 [SMART App 執行框架（launch framework）](http://www.hl7.org/fhir/smart-app-launch/history.cfml)。SMART 以 OAuth 2.0 scope 表達授權的資源與操作範圍。
- 系統**建議應該（SHOULD）**依據國家、地方和機構政策實作同意要求。業務夥伴協定（Business Associate Agreements）**建議應該（SHOULD）**記錄系統相互同意的要求。
- 系統**可以（MAY）**透過加密和相關存取控制來保護資料的機密性。

## 指標計算特有的考量

- 癌症登記資料、大腸鏡檢報告與病理報告都包含可識別個人的資料。計算指標的系統**建議應該（SHOULD）**只取得計算所需的資料，[視覺化邏輯模型](models.html)列出了大腸癌指標實際讀取的項目。
- 摘要（`summary`）MeasureReport 只有各群體的個案數，不含個案資料。對象清單（`subject-list`）與單一病人的報告會指向個別病人，系統**建議應該（SHOULD）**以與癌症登記資料相同的權限控管。
- 群體個案數很少時，摘要報告仍可能讓人推知特定個案。對外提供指標結果前，**建議應該（SHOULD）**依機構政策評估小樣本的揭露風險。
- 第五點外院資料排除宣告會改變指標的分母與分子。系統**建議應該（SHOULD）**記錄宣告的建立者與時間，並以 `note` 保存稽核說明，撤回時以 `entered-in-error` 標示而不是刪除。
- 一次評估只能涵蓋單一醫院的資料。存有多家醫院資料的伺服器**建議應該（SHOULD）**在評估前依呼叫者的授權範圍限制可讀取的資料。
- 本指引的範例與測試個案全部是合成資料。實作者**不得（SHALL NOT）**把真實病人資料放進測試個案或回報到公開的原始碼儲存庫。
