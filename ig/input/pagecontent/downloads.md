{% include disclaimer.md %}

本頁提供整份實作指引、定義檔與範例檔的下載，供資訊人員離線閱讀或載入系統使用。

## 下載整份實作指引

- 臺灣大腸癌診療核心測量指標實作指引：[下載](full-ig.zip)
- 套件（`io.github.healthymind-tech.ntucc-colorectal-cancer`）：[下載](../package.tgz)

## 文件定義

- JSON：[下載](../definitions.json.zip)

## 範例

- JSON：[下載](../examples.json.zip)

## CQL 原始檔與測試工具

CQL 原始檔、Python 參考實作、合成測試個案與測試工具都在公開的原始碼儲存庫：

- 原始碼儲存庫：<https://github.com/healthymind-tech/ntucc-fhir-colorectal-cancer-ig>
- CQL 原始檔：`ig/input/cql/ColorectalCancerCoreIndicators.cql`
- CQL 測試工具：`ig/tools/cql-test/`
- 合成測試個案：`tests/fixtures/synthetic-cases.json`
- 規則表與對照表：`mappings/`

用法見[臨床規則](cql.html#testing)。編譯後供引擎執行的 ELM 包含在套件的 [Library 資源](Library-ColorectalCancerCoreIndicators.html)內。

本頁的檔案全部由合成資料與公開規格產生，不含任何真實病人資料。
