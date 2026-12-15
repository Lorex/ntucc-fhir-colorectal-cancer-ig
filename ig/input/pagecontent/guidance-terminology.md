{% include disclaimer.md %}

本頁列出本地代碼與國際標準術語（LOINC、SNOMED CT）的**候選對應**，供術語與臨床專家審核。指標 1 本地概念的對應以 [ConceptMap indicator-concept-to-standard](ConceptMap-indicator-concept-to-standard.html) 發布，狀態是草稿。本指引使用的代碼系統與值集清單見[專門術語](terminologies.html)。

> **狀態：全部待審核。** 每個候選代碼都已在公開術語伺服器查證**存在、為 active，且官方名稱與表內一致**（LOINC 2.83、SNOMED CT International 2026-07-01）。但「這個代碼是否就是正確的對應」屬於術語與臨床判斷，尚未經專家確認。審核完成前，這些對應**不得用於正式交換**，指標計算也不依賴它們。

前一版另外發布癌登欄位對 LOINC 觀察碼的代碼對應表。本版的癌症登記欄位改由 TWCR_LF 的 Profiles 表示，欄位層級的代碼由 TWCR_LF 決定，那份代碼對應表已經移除。候選資料仍保留在原始碼的 `mappings/terminology-candidates.csv`，作為向上游提供意見的參考。

## 審核方式

1. 逐列判斷「候選代碼」是否正確表達「來源概念」，以及「關係」是否恰當：
   - `equivalent`：語意相同。
   - `wider`：候選代碼的範圍比來源概念**寬**。
   - `narrower`：候選代碼的範圍比來源概念**窄**（例如條件 C 是「淋巴**或**靜脈」侵犯，要兩個代碼的聯集才等同）。
   - `relatedto`：相關但不同類型，例如 LOINC 觀察碼（問題）對應到本地的發現（答案）。
   - `unmatched`：找不到適合的國際代碼。
2. 在 `mappings/terminology-candidates.csv` 把 `review_status` 改為 `accepted` 或 `rejected`，填上審核者與審核日期，需要時修改候選代碼或關係。
3. 執行 `python3 scripts/build_terminology.py` 重新產生 ConceptMap 與本表，再執行 `python3 scripts/verify_terminology.py` 確認代碼仍存在且名稱未變。
4. CI 會檢查產生的檔案與 CSV 一致。

## 需要專家特別判斷的項目

| 項目 | 問題 |
|------|------|
| 惡性息肉 `malignant-polyp-t1` | SNOMED CT `1259447005` 限腺瘤性息肉、不限 T1，標為 `inexact`。是否接受，或改用 Haggitt、Kikuchi 浸潤深度分類等更精確的表達？鋸齒狀病灶的惡性息肉如何表達？ |
| 條件 A（息肉未完全切除） | 候選 SNOMED CT `1295388007`（任何腫瘤切除後殘留）範圍較寬。是否接受，或維持本地代碼？ |
| 條件 B、C、D | **Profile 已採用**「LOINC 問題加答案」：B 為 85290-5 答 LA27251-0，C 為 59544-7 答 LA13328-2（答案取自 LOINC 官方答案清單 LL4381-1、LL906-9），D 為 33732-9 答 SNOMED CT 1155704001。每一題的答案清單各為一個值集（`crc-surgical-margin-answer`、`crc-lymphovascular-invasion-answer`、`crc-histologic-grade-answer`），`crc-pathology-high-risk-answer` 為三者聯集。Profile 以 invariant 規定每一題恰有一個 coding 取自自己的答案清單（見[已知歧義與待確認事項](guidance-ambiguities.html) A-21）。請確認答案代碼的選擇，以及條件 C 的 LOINC 59544-7 是否涵蓋大靜脈侵犯 |
| 條件 D | 是否也要涵蓋 G4（未分化）？目前 Measure 只計 G3 |
| 治癒性切除 | `23968004`（結腸切除）與 `87677003`（直腸切除）都不含「治癒性」語意，標為 `inexact`。是否改為一組術式代碼的值集，再搭配手術意圖？ |
| 首次顯微鏡檢證實日期（前一版癌登欄位對應，供上游參考） | 候選 LOINC `21919-6` 只涵蓋切片（biopsy），標為 `narrower`。細胞學證實的個案如何表達？ |
| 臨床與病理期別組合（前一版癌登欄位對應，供上游參考） | LOINC 觀察碼確定，但癌登的期別代碼格式（`1A`、`3B`）轉成 AJCC 答案代碼的規則仍需定義 |
| 生物標記 | PD-L1 的 CPS 與 HER2 的 IHC 分數沒有合適的國際標準代碼，使用臺灣腫瘤基礎實作指引（腫瘤基礎 IG）的代碼系統（`oncology-biomarker-code`、`ihc-score`），見[生物標記判讀規則](guidance-biomarkers.html) |
{: .grid .rwd-table}

## 候選對應總表

下表由 `scripts/build_terminology.py` 從 `mappings/terminology-candidates.csv` 產生，請勿手動修改。

{% include terminology-candidates-table.md %}

## ICD-O-3

原發部位與組織型態本來就是世界衛生組織的 ICD-O-3 代碼，不需要對應，只需要明確標示代碼系統。表示方式與公開術語伺服器的驗證限制見[專門術語](terminologies.html#icd-o-3)。
