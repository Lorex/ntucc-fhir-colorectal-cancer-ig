{% include disclaimer.md %}

本頁列出本指引的邏輯模型（Logical Model）。

## 邏輯模型

| 邏輯模型 | 內容 |
|----------|------|
| [大腸癌指標計算資料項目邏輯模型（CRCIndicatorDataModel）](StructureDefinition-CRCIndicatorDataModel.html) | 計算大腸癌指標編號 1、2、3 所需的資料項目，一筆資料代表一個癌症登記長表個案 |
{: .grid .rwd-table}

邏輯模型用易懂的名稱列出指標計算會讀取的資料項目，不涉及 FHIR 的資源結構，讓不熟悉 FHIR 的讀者也能看懂計算指標需要哪些資料。

模型只列三項指標與共通收錄規則實際會讀到的項目。癌症登記長表的完整欄位由 [TWCR_LF 的邏輯模型](https://ig.fhir.tw/twcrlf/artifacts.html)維護，本指引不重複。

## 如何閱讀

邏輯模型的對應在模型頁面的 Mappings 頁籤查看：

- **癌症登記欄位**：對應到 TWCR_LF 哪個 Profile 的哪個路徑。本指引繼承 TWCR_LF，直接使用它的 Profiles，沒有另外定義癌症登記欄位的 Profile，所以對應的對象是 TWCR_LF。
- **指標 1 的臨床事實與第五點外院資料宣告**：對應到本指引的 Profiles，見 [FHIR Profiles 及 Extensions](profiles-and-extensions.html)。

癌症登記欄位的值集沿用 TWCR_LF 或臺灣腫瘤基礎實作指引（腫瘤基礎 IG）已定義的值集，本指引沒有另外建立癌症登記欄位的代碼系統，也沒有把欄位序號做成代碼。前一版的癌登欄位代碼系統（`crc-tcr-field`）與欄位對 LOINC 的代碼對應表已經移除。

癌症登記長表的欄位序號（例如 3.7、4.1.4）不寫在邏輯模型的元素名稱裡，以欄位序號查詢的對照表在[臨床規則](cql.html#fields)。

以圖呈現的對照見[視覺化邏輯模型](models.html)。
