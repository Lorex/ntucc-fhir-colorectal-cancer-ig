{% include disclaimer.md %}

本頁列出本 IG 相依的實作指引、跨版本分析、全域 Profiles 與智慧財產權聲明。

## 相依性

本指引宣告的相依套件：

| 套件 | 版本 | 用途 |
|------|------|------|
| `tw.gov.mohw.twcore` | 見下方相依清單 | [臺灣核心實作指引](https://twcore.mohw.gov.tw/ig/twcore/0.3.2/)，整個系列的基礎 |
| `tw.fhir.oncology.core` | current（CI Build） | [臺灣腫瘤核心實作指引](https://ig.fhir.tw/oncology-core/)，癌症相關處置、腫瘤標記、基因變異、多專科團隊討論紀錄等共用 Profiles，以及共用 CQL 函式庫 `TWOncoCommon` |
| `fhir.twcrlf` | current（CI Build） | [臺灣癌症登記長表實作指引](https://ig.fhir.tw/twcrlf/)，癌症登記欄位的 Profiles 與兩個共用 CQL 函式庫 |
| `hl7.fhir.uv.cql` | 2.0.0 | Using CQL with FHIR，Library 的 Profile 與 FHIRHelpers |
| `hl7.fhir.uv.crmi` | 2.0.0 | Canonical Resource Management Infrastructure，Library 的 Profiles |
| `hl7.fhir.uv.cqm` | 2.0.0 | Quality Measure，Measure 的 Profiles 與 population basis Extension |
{: .grid .rwd-table}

上游兩個臺灣實作指引目前只有 CI Build，本指引相依它們的最新建置。上游發布正式版本後，本指引會改為相依固定版本。TW Core IG 已由前一版相依的版本改為系列共用的版本。各套件實際解析到的版本以下方清單為準。

IG Publisher 解析出的完整相依清單：

{% include dependency-table.xhtml %}

## 跨版本分析

{% capture cross-version-analysis %}{% include cross-version-analysis.xhtml %}{% endcapture %}{{ cross-version-analysis | remove: '<p>' | remove: '</p>'}}

## 全域 Profiles

{% include globals-table.xhtml %}

## 專門術語展開參數

{% include expansion-params.xhtml %}

## 智慧財產權聲明

本指引的原創內容依 CC BY 4.0 授權。所引用的國民健康署「癌症診療核心測量指標」、癌症登記長表摘錄手冊、HL7 FHIR、TW Core IG 等第三方著作，權利仍屬各該權利人所有。本指引未經上述任何機構認可或背書。

{% include ip-statements.xhtml %}
