// 合成測試個案產生器：把「欄位序號 → 長表原始值」轉成符合 TWCR_LF profile 元素路徑的
// FHIR 資源（一份 Composition 加上它參照的欄位資源）。
//
// 這裡的編碼規則是 TWCRLFCommon."Field" 的反向，兩者都依 IG 的 CQL 專章（cql.html）。
// 產生的資源只包含 CQL 會讀取的元素與少數必要欄位，不保證通過完整的 profile 驗證。
'use strict';

const BASE = 'https://ig.fhir.tw/twcrlf';
const PROFILE = `${BASE}/StructureDefinition/`;
const CS = `${BASE}/CodeSystem/`;
const RAW_EXT = `${PROFILE}lf-RegistryRawValue-extension`;
const DAR_EXT = 'http://hl7.org/fhir/StructureDefinition/data-absent-reason';
const HOSPITAL_SYSTEM = 'https://twcore.mohw.gov.tw/ig/twcore/CodeSystem/organization-identifier-tw';

// Composition 的六個 section，順序與 lf-Composition-profile 相同。
const SECTIONS = {
  confirmation: { title: '癌症確認section', system: 'http://snomed.info/sct', code: '395099008' },
  stage: { title: '癌症最初診斷期別section', system: `${CS}lf-LogicalModel-codesystem`, code: 'StageOfInitialDiagnosisOfCancer' },
  treatment: { title: '首次療程section', system: 'http://snomed.info/sct', code: '708255002' },
  other: { title: '其他因子section', system: `${CS}lf-LogicalModel-codesystem`, code: 'OtherFactors' },
  outcome: { title: '結果section', system: 'http://loinc.org', code: '21976-6' },
  ssf: { title: '癌症部位特定因子section', system: `${CS}lf-LogicalModel-codesystem`, code: 'SSF' }
};

// ---------------------------------------------------------------------------
// 原始值 → FHIR 元素
// ---------------------------------------------------------------------------

function isRealDate(raw) {
  if (!/^[0-9]{8}$/.test(raw)) return false;
  const y = Number(raw.slice(0, 4)), m = Number(raw.slice(4, 6)), d = Number(raw.slice(6, 8));
  if (y < 1 || m < 1 || m > 12 || d < 1) return false;
  const leap = (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
  const days = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1];
  return d <= days;
}

const ABSENT_REASON = { '99999999': 'unknown', '00000000': 'not-applicable', '88888888': 'not-performed' };

// 長表日期（CCYYMMDD）→ { value, _value }。value 是 FHIR dateTime 字串，_value 是該元素的
// primitive extension。兩者至多一個有內容。
function dateParts(raw) {
  if (isRealDate(raw)) return { value: `${raw.slice(0, 4)}-${raw.slice(4, 6)}-${raw.slice(6, 8)}` };
  if (/^[0-9]{4}(0[1-9]|1[0-2])99$/.test(raw) && Number(raw.slice(0, 4)) > 0) {
    return { value: `${raw.slice(0, 4)}-${raw.slice(4, 6)}` };
  }
  if (/^[0-9]{4}9999$/.test(raw) && raw !== '99999999' && Number(raw.slice(0, 4)) > 0) {
    return { value: raw.slice(0, 4) };
  }
  const extension = [{ url: RAW_EXT, valueString: raw }];
  if (ABSENT_REASON[raw]) extension.push({ url: DAR_EXT, valueCode: ABSENT_REASON[raw] });
  return { _value: { extension } };
}

// 把日期寫進 target[name]（必要時寫 target['_' + name]）。
function setDate(target, name, raw) {
  const parts = dateParts(raw);
  if (parts.value !== undefined) target[name] = parts.value;
  if (parts._value !== undefined) target[`_${name}`] = parts._value;
}

function concept(codeSystemId, code) {
  return { coding: [{ system: `${CS}${codeSystemId}`, code }] };
}

// 位元加總欄位：單一位元或非正值用一個 coding，組合值拆成多個 coding。
function bitConcept(codeSystemId, raw) {
  const n = Number(raw);
  if (!/^-?[0-9]+$/.test(raw) || n <= 0 || (n & (n - 1)) === 0) return concept(codeSystemId, raw);
  const coding = [];
  for (let bit = 1; bit <= n; bit <<= 1) {
    if (n & bit) coding.push({ system: `${CS}${codeSystemId}`, code: String(bit) });
  }
  return { coding };
}

// 數值或特殊代碼：raw 在 codes 內用代碼，否則用 Quantity（raw 除以 divisor）。
function numberOrCode(raw, codeSystemId, codes, divisor, quantity) {
  if (codes.includes(raw) || !/^[0-9]+$/.test(raw)) return { concept: concept(codeSystemId, raw) };
  return { quantity: { ...quantity, value: Number(raw) / divisor } };
}

// ---------------------------------------------------------------------------
// 欄位定義：欄位序號 → 寫入哪個 profile 的資源、怎麼寫
// ---------------------------------------------------------------------------

const MM = { unit: 'millimeter', system: 'http://unitsofmeasure.org', code: 'mm' };
const CGY = { unit: 'centiGray', system: 'http://unitsofmeasure.org', code: 'cGy' };

function observationCode(profile, section, loinc, codeSystemId) {
  return {
    type: 'Observation', profile, section, loinc,
    apply: (r, raw) => { r.valueCodeableConcept = concept(codeSystemId, raw); }
  };
}

function observationNumber(profile, section, loinc, codeSystemId, codes, divisor, quantity) {
  return {
    type: 'Observation', profile, section, loinc,
    apply: (r, raw) => {
      const v = numberOrCode(raw, codeSystemId, codes, divisor, quantity);
      if (v.concept) r.valueCodeableConcept = v.concept; else r.valueQuantity = v.quantity;
    }
  };
}

function procedureCode(profile, section, codeSystemId) {
  return { type: 'Procedure', profile, section, apply: (r, raw) => { r.code = concept(codeSystemId, raw); } };
}

function procedureBits(profile, section, codeSystemId) {
  return { type: 'Procedure', profile, section, apply: (r, raw) => { r.code = bitConcept(codeSystemId, raw); } };
}

function procedureDate(profile, section, where) {
  return {
    type: 'Procedure', profile, section,
    apply: (r, raw) => {
      if (where === 'dateTime') { setDate(r, 'performedDateTime', raw); return; }
      r.performedPeriod = r.performedPeriod || {};
      setDate(r.performedPeriod, where, raw);
    }
  };
}

function extensionOf(resource, id) {
  resource.extension = resource.extension || [];
  let ext = resource.extension.find(e => e.url === `${PROFILE}${id}`);
  if (!ext) { ext = { url: `${PROFILE}${id}` }; resource.extension.push(ext); }
  return ext;
}

function procedureExtension(profile, section, extensionId, codeSystemId, bits) {
  return {
    type: 'Procedure', profile, section,
    apply: (r, raw) => {
      extensionOf(r, extensionId).valueCodeableConcept = bits ? bitConcept(codeSystemId, raw) : concept(codeSystemId, raw);
    }
  };
}

function nestedExtension(profile, outerId, innerId, codeSystemId, mode, codes) {
  return {
    type: 'Procedure', profile, section: 'treatment',
    apply: (r, raw) => {
      const outer = extensionOf(r, outerId);
      const inner = extensionOf(outer, innerId);
      if (mode === 'bits') { inner.valueCodeableConcept = bitConcept(codeSystemId, raw); return; }
      const v = numberOrCode(raw, codeSystemId, codes, 1, mode === 'dose' ? CGY : {});
      if (v.concept) inner.valueCodeableConcept = v.concept; else inner.valueQuantity = v.quantity;
    }
  };
}

function conditionExtension(profile, extensionId, codeSystemId) {
  return {
    type: 'Condition', profile, section: 'confirmation',
    apply: (r, raw) => { extensionOf(r, extensionId).valueCodeableConcept = concept(codeSystemId, raw); }
  };
}

// 原發腫瘤（lf-PrimaryCancer-profile）沿用腫瘤基礎 IG 的表示法：
//   2.6 原發部位        bodySite 的 ICD-O-3 部位碼，C504 寫成 C50.4
//   2.7 側性            laterality extension 的 SNOMED CT 代碼
//   2.8、2.9 組織型態與性態  histology-morphology-behavior extension 的 ICD-O-3 形態碼，8500 與 3 寫成 8500/3
const ICDO3 = 'http://terminology.hl7.org/CodeSystem/icd-o-3';
const SNOMED = 'http://snomed.info/sct';
const CORE_EXT = 'https://ig.fhir.tw/oncology-base/StructureDefinition/';
const LATERALITY_SNOMED = {
  '0': '385432009', '1': '24028007', '2': '7771000', '3': '66459002', '4': '51440002', '5': '399488007', '9': '261665006'
};

function coreExtension(resource, id) {
  resource.extension = resource.extension || [];
  let ext = resource.extension.find(e => e.url === `${CORE_EXT}${id}`);
  if (!ext) { ext = { url: `${CORE_EXT}${id}` }; resource.extension.push(ext); }
  return ext;
}

function primaryCancer(apply) {
  return { type: 'Condition', profile: 'lf-PrimaryCancer-profile', section: 'confirmation', apply };
}

function setPrimarySite(r, raw) {
  const code = /^C[0-9]{3}$/.test(raw) ? `${raw.slice(0, 3)}.${raw.slice(3)}` : raw;
  r.bodySite = [{ coding: [{ system: ICDO3, code }] }];
}

function setLaterality(r, raw) {
  if (!LATERALITY_SNOMED[raw]) throw new Error(`2.7 側性只能是 ${Object.keys(LATERALITY_SNOMED).join('、')}，收到 ${JSON.stringify(raw)}`);
  coreExtension(r, 'laterality').valueCodeableConcept = { coding: [{ system: SNOMED, code: LATERALITY_SNOMED[raw] }] };
}

// 2.8 與 2.9 共用一個形態碼。只給 2.8 時形態碼沒有斜線與性態碼，這種實例不符合 profile，只用來測試。
function setMorphology(r, part, raw) {
  const ext = coreExtension(r, 'histology-morphology-behavior');
  const current = ext.valueCodeableConcept ? ext.valueCodeableConcept.coding[0].code : '';
  let [histology, behavior] = current.includes('/') ? current.split('/') : [current, ''];
  if (part === 'histology') histology = raw; else behavior = raw;
  const code = behavior === '' ? histology : `${histology}/${behavior}`;
  ext.valueCodeableConcept = { coding: [{ system: ICDO3, code }] };
}

// SSF 的 profile 沒有綁定值集，預設只填 text。options.ssfCodeSystems 可指定各 SSF 的代碼系統 id
// （例如 { SSF7: 'ssf-7-breast-codesystem' }），此時改填 coding 並保留 text。
function ssf(n, loinc) {
  return {
    type: 'Observation', profile: `lf-SSF${n}-profile`, section: 'ssf', loinc,
    apply: (r, raw, options) => {
      const system = options.ssfCodeSystems && options.ssfCodeSystems[`SSF${n}`];
      r.valueCodeableConcept = system ? { ...concept(system, raw), text: raw } : { text: raw };
    }
  };
}

const TNM = (profile, loinc, codeSystemId) => observationCode(profile, 'stage', loinc, codeSystemId);

const FIELDS = {
  '2.2': { type: 'Condition', profile: 'lf-Condition-profile', section: 'confirmation',
    apply: (r, raw) => { r.code = concept('lf-SeqNum-codesystem', raw); } },
  '2.3': conditionExtension('lf-Condition-profile', 'lf-ClassOfCase-extension', 'lf-ClassOfCase-codesystem'),
  '2.3.1': conditionExtension('lf-Condition-profile', 'lf-ClassOfDiaSta-extension', 'lf-ClassOfDiaSta-codesystem'),
  '2.3.2': conditionExtension('lf-Condition-profile', 'lf-ClassOfTreatSta-extension', 'lf-ClassOfTreatSta-codesystem'),
  '2.5': { type: 'Condition', profile: 'lf-DateOfDiaCondition-profile', section: 'confirmation',
    apply: (r, raw) => { r.onsetPeriod = {}; setDate(r.onsetPeriod, 'start', raw); } },
  '2.6': primaryCancer(setPrimarySite),
  '2.7': primaryCancer(setLaterality),
  '2.8': primaryCancer((r, raw) => setMorphology(r, 'histology', raw)),
  '2.9': primaryCancer((r, raw) => setMorphology(r, 'behavior', raw)),
  '2.10.1': observationCode('lf-GradeCli-profile', 'confirmation', '21858-6', 'lf-GradeCli-codesystem'),
  '2.10.2': observationCode('lf-GradePath-profile', 'confirmation', '59542-1', 'lf-GradePath-codesystem'),
  '2.11': { type: 'Condition', profile: 'lf-Condition-profile', section: 'confirmation',
    apply: (r, raw) => { r.evidence = [{ code: [concept('lf-DiaConfirm-codesystem', raw)] }]; } },
  '2.12': { type: 'Condition', profile: 'lf-DateOfFirMicroConfirm-profile', section: 'confirmation',
    apply: (r, raw) => { setDate(r, 'onsetDateTime', raw); } },
  '2.13': observationNumber('lf-TumorSize-profile', 'confirmation', '33728-7', 'lf-TumorSize-codesystem',
    ['000', '989', '990', '991', '992', '993', '994', '995', '998', '999'], 1, MM),
  '2.13.1': observationCode('lf-PerInv-profile', 'confirmation', '92837-4', 'lf-PerInv-codesystem'),
  '2.13.2': observationCode('lf-LymVasInv-profile', 'confirmation', '59544-7', 'lf-LymVasInv-codesystem'),
  '2.14': observationNumber('lf-RegLymNodesExa-profile', 'confirmation', '21894-1', 'lf-RegLymNodesExa-codesystem',
    ['00', '90', '95', '96', '97', '98', '99'], 1, {}),
  '2.15': observationNumber('lf-RegLymNodesPos-profile', 'confirmation', '21893-3', 'lf-RegLymNodesPos-codesystem',
    ['00', '90', '95', '97', '98', '99'], 1, {}),

  '3.1': procedureDate('lf-SurDiaAndStagingProc-profile', 'stage', 'dateTime'),
  '3.2': procedureCode('lf-SurDiaAndStagingProcAtOthFac-profile', 'stage', 'lf-OthSurDiaAndStaging-codesystem'),
  '3.3': procedureCode('lf-SurDiaAndStagingProc-profile', 'stage', 'lf-SurDiaAndStagingProc-codesystem'),
  '3.4': TNM('lf-CliT-profile', '21905-5', 'lf-CliT-codesystem'),
  '3.5': TNM('lf-CliN-profile', '21906-3', 'lf-CliN-codesystem'),
  '3.6': TNM('lf-CliM-profile', '21907-1', 'lf-CliM-codesystem'),
  '3.7': TNM('lf-CliStage-profile', '21908-9', 'lf-CliStageGroup-codesystem'),
  '3.8': TNM('lf-CliStageDes-profile', '21909-7', 'lf-CliStageDes-codesystem'),
  '3.10': TNM('lf-PathT-profile', '21899-0', 'lf-PathT-codesystem'),
  '3.11': TNM('lf-PathN-profile', '21900-6', 'lf-PathN-codesystem'),
  '3.12': TNM('lf-PathM-profile', '21901-4', 'lf-PathM-codesystem'),
  '3.13': TNM('lf-PathStage-profile', '21902-2', 'lf-PathStageGroup-codesystem'),
  '3.14': TNM('lf-PathStageDes-profile', '21903-0', 'lf-PathStageDes-codesystem'),
  '3.17': { type: 'Observation', profile: 'lf-CliOthStaging-profile', section: 'stage', loinc: '21908-9',
    apply: (r, raw) => { r.method = concept('lf-OthStagingSys-codesystem', raw); } },
  // 其他分期系統期別的代碼系統依分期系統而定，profile 允許只填 text。
  '3.19': { type: 'Observation', profile: 'lf-CliOthStaging-profile', section: 'stage', loinc: '21908-9',
    apply: (r, raw) => { r.valueCodeableConcept = { text: raw }; } },
  '3.21': { type: 'Observation', profile: 'lf-PathOthStaging-profile', section: 'stage', loinc: '21902-2',
    apply: (r, raw) => { r.valueCodeableConcept = { text: raw }; } },

  '4.1': procedureDate('lf-FirCouOfTreatment-profile', 'treatment', 'start'),
  '4.1.1': procedureDate('lf-FirSurProc-profile', 'treatment', 'dateTime'),
  '4.1.2': procedureDate('lf-SurProcOfPriSite-profile', 'treatment', 'dateTime'),
  '4.1.3': procedureCode('lf-SurProcOfPriSiteAtOthFac-profile', 'treatment', 'lf-OthSurProcOfPriSite-codesystem'),
  '4.1.4': procedureCode('lf-SurProcOfPriSite-profile', 'treatment', 'lf-SurProcOfPriSite-codesystem'),
  '4.1.4.1': procedureCode('lf-MiniInvSur-profile', 'treatment', 'lf-MiniInvSur-codesystem'),
  '4.1.5': observationCode('lf-SurMarOfPriSite-profile', 'treatment', '21939-4', 'lf-SurMarOfPriSite-codesystem'),
  // 長表單位 0.1 mm，valueQuantity 單位 mm。
  '4.1.5.1': observationNumber('lf-SurMarDisOfPriSite-profile', 'treatment', '81184-4', 'lf-SurMarDisOfPriSite-codesystem',
    ['000', '980', '987', '988', '990', '991', '999'], 10, MM),
  '4.1.6': procedureCode('lf-ScoOfRegLymNodeSurAtOthFac-profile', 'treatment', 'lf-OthScoOfRegLymNodeSur-codesystem'),
  '4.1.7': procedureCode('lf-ScoOfRegLymNodeSur-profile', 'treatment', 'lf-ScoOfRegLymNodeSur-codesystem'),
  '4.1.8': procedureCode('lf-SurProcOthSiteAtOthFac-profile', 'treatment', 'lf-OthSurProcOthSite-codesystem'),
  '4.1.9': procedureCode('lf-SurProcOthSite-profile', 'treatment', 'lf-SurProcOthSite-codesystem'),
  '4.1.10': { type: 'Procedure', profile: 'lf-ReaForNoSurOfPriSite-profile', section: 'treatment',
    apply: (r, raw) => { r.reasonCode = [concept('lf-ReaForNoSurOfPriSite-codesystem', raw)]; } },

  '4.2.1.1': procedureExtension('lf-RT-profile', 'treatment', 'lf-RTTarSum-extension', 'lf-RTTarSum-codesystem', true),
  '4.2.1.2': procedureBits('lf-RT-profile', 'treatment', 'lf-RTModality-codesystem'),
  '4.2.1.3': procedureDate('lf-RT-profile', 'treatment', 'start'),
  '4.2.1.4': procedureDate('lf-RT-profile', 'treatment', 'end'),
  '4.2.1.5': procedureBits('lf-SeqOfRadAndSur-profile', 'treatment', 'lf-SeqOfRadAndSur-codesystem'),
  '4.2.1.6': procedureBits('lf-SeqOfLocTherAndSysTher-profile', 'treatment', 'lf-SeqOfLocTherAndSysTher-codesystem'),
  '4.2.1.8': procedureExtension('lf-RT-profile', 'treatment', 'lf-RTSta-extension', 'lf-RTStatus-codesystem', false),
  '4.2.2.1': procedureBits('lf-EBRTTech-profile', 'treatment', 'lf-EBRTTech-codesystem'),
  '4.2.2.2.1': nestedExtension('lf-EBRTTech-profile', 'lf-CTVH-extension', 'lf-TarOfCTVH-extension', 'lf-TarOfCTVH-codesystem', 'bits'),
  '4.2.2.2.2': nestedExtension('lf-EBRTTech-profile', 'lf-CTVH-extension', 'lf-DoseToCTVH-extension', 'lf-DoseToCTVH-codesystem', 'dose', ['00000', '99997', '99998', '99999']),
  '4.2.2.2.3': nestedExtension('lf-EBRTTech-profile', 'lf-CTVH-extension', 'lf-NumOfFracToCTVH-extension', 'lf-NumOfFracToCTVH-codesystem', 'count', ['00', '97', '98', '99']),
  '4.2.2.3.1': nestedExtension('lf-EBRTTech-profile', 'lf-CTVL-extension', 'lf-TarOfCTVL-extension', 'lf-TarOfCTVL-codesystem', 'bits'),
  '4.2.2.3.2': nestedExtension('lf-EBRTTech-profile', 'lf-CTVL-extension', 'lf-DoseToCTVL-extension', 'lf-DoseToCTVL-codesystem', 'dose', ['00000', '99997', '99998', '99999']),
  '4.2.2.3.3': nestedExtension('lf-EBRTTech-profile', 'lf-CTVL-extension', 'lf-NumOfFracToCTVL-extension', 'lf-NumOfFracToCTVL-codesystem', 'count', ['00', '97', '98', '99']),
  '4.2.3.1': procedureBits('lf-OthRT-profile', 'treatment', 'lf-OthRTModality-codesystem'),
  '4.2.3.3.1': nestedExtension('lf-OthRT-profile', 'lf-OtherRT-extension', 'lf-TarOfOthRT-extension', 'lf-TarOfOthRT-codesystem', 'bits'),
  '4.2.3.3.2': nestedExtension('lf-OthRT-profile', 'lf-OtherRT-extension', 'lf-DoseToOthRT-extension', 'lf-DoseToOthRT-codesystem', 'dose', ['00000', '99997', '99998', '99999']),
  '4.2.3.3.3': nestedExtension('lf-OthRT-profile', 'lf-OtherRT-extension', 'lf-NumOfFracToOthRT-extension', 'lf-NumOfFracToOthRT-codesystem', 'count', ['00', '97', '98', '99']),

  '4.3.1': procedureDate('lf-SysTherapy-profile', 'treatment', 'start'),
  '4.3.2': procedureCode('lf-ChemAtOthFac-profile', 'treatment', 'lf-OthChem-codesystem'),
  '4.3.3': procedureCode('lf-Chem-profile', 'treatment', 'lf-Chem-codesystem'),
  '4.3.4': procedureDate('lf-Chem-profile', 'treatment', 'start'),
  '4.3.5': procedureCode('lf-HorSteTherapyAtOthFac-profile', 'treatment', 'lf-OthHorSteTherapy-codesystem'),
  '4.3.6': procedureCode('lf-HorSteTherapy-profile', 'treatment', 'lf-HorSteTherapy-codesystem'),
  '4.3.7': procedureDate('lf-HorSteTherapy-profile', 'treatment', 'start'),
  '4.3.8': procedureCode('lf-ImmuAtOthFac-profile', 'treatment', 'lf-OthImmu-codesystem'),
  '4.3.9': procedureCode('lf-Immu-profile', 'treatment', 'lf-Immu-codesystem'),
  '4.3.10': procedureDate('lf-Immu-profile', 'treatment', 'start'),
  '4.3.11': procedureCode('lf-HemTransEndProcedure-profile', 'treatment', 'lf-HemTransEndProcedure-codesystem'),
  '4.3.12': procedureDate('lf-HemTransEndProcedure-profile', 'treatment', 'start'),
  '4.3.13': procedureCode('lf-TarTherapyAtOthFac-profile', 'treatment', 'lf-OthTarTherapy-codesystem'),
  '4.3.14': procedureCode('lf-TarTherapy-profile', 'treatment', 'lf-TarTherapy-codesystem'),
  '4.3.15': procedureDate('lf-TarTherapy-profile', 'treatment', 'start'),
  '4.4': procedureCode('lf-PalCare-profile', 'treatment', 'lf-PalCare-codesystem'),
  '4.5.1': procedureCode('lf-OthTreatment-profile', 'treatment', 'lf-OthTreatment-codesystem'),
  '4.5.2': procedureDate('lf-OthTreatment-profile', 'treatment', 'start'),

  '5.2': observationCode('lf-FirRecur-profile', 'outcome', { system: 'http://snomed.info/sct', code: '246455001' }, 'lf-TypeOfFirRecur-codesystem'),

  SSF1: ssf(1, '42086-9'), SSF2: ssf(2, '42087-7'), SSF3: ssf(3, '42088-5'), SSF4: ssf(4, '42089-3'),
  SSF5: ssf(5, '42090-1'), SSF6: ssf(6, '42091-9'), SSF7: ssf(7, '59489-5'), SSF8: ssf(8, '59490-3'),
  SSF9: ssf(9, '59491-1'), SSF10: ssf(10, '59492-9')
};

// 這三個欄位不在 Composition 的 section 裡：1.1 由 Organization、5.3 與 5.4 由 Patient 承載。
const NON_ENTRY_FIELDS = ['1.1', '5.3', '5.4'];
const SUPPORTED_FIELDS = [...NON_ENTRY_FIELDS, ...Object.keys(FIELDS)];

// ---------------------------------------------------------------------------
// 資源產生
// ---------------------------------------------------------------------------

// 病人。vitalStatus 與 lastContactOrDeath 是長表 5.4、5.3 的原始值。
function buildPatient({ id, vitalStatus, lastContactOrDeath, organizationId, organizationName }) {
  const patient = {
    resourceType: 'Patient',
    id,
    meta: { profile: [`${PROFILE}lf-Patient-profile`] },
    identifier: [{ system: 'http://www.moi.gov.tw', value: `SYN${id}`.toUpperCase().slice(0, 10) }],
    name: [{ text: `合成病人 ${id}` }]
  };
  if (organizationId) patient.managingOrganization = organizationReference(organizationId, organizationName);
  // 5.4：長表 0 = 死亡 → true，1 = 存活 → false。
  if (vitalStatus === '0') patient.deceasedBoolean = true;
  else if (vitalStatus === '1') patient.deceasedBoolean = false;
  else if (vitalStatus !== undefined && vitalStatus !== null) {
    throw new Error(`5.4 生存狀態只能是 '0' 或 '1'，收到 ${JSON.stringify(vitalStatus)}`);
  }
  if (lastContactOrDeath !== undefined && lastContactOrDeath !== null) {
    const ext = { url: `${PROFILE}lf-LastContactOrDeath-extension` };
    setDate(ext, 'valueDateTime', lastContactOrDeath);
    patient.extension = [ext];
  }
  return patient;
}

// 測試用到的醫事機構代碼與名稱，名稱依健保署的醫事機構代碼表。個案內容都是合成資料，
// 不代表這些機構的任何實際資料。
const HOSPITAL_NAMES = {
  '0401020013': '國立臺灣大學醫學院附設醫院癌醫中心分院',
  '0601160016': '臺北榮民總醫院'
};

// 代碼對應的機構名稱，前後空白與大小寫不影響。查不到回傳 undefined。
function hospitalName(code) {
  return typeof code === 'string' ? HOSPITAL_NAMES[code.trim().toUpperCase()] : undefined;
}

// 指向申報醫院的 Reference，知道機構名稱時一併寫 display。
function organizationReference(organizationId, organizationName) {
  const reference = { reference: `Organization/${organizationId}` };
  if (organizationName) reference.display = organizationName;
  return reference;
}

// 申報醫院。code 是長表 1.1 的原始值。
function buildOrganization({ id, code }) {
  const organization = {
    resourceType: 'Organization',
    id,
    meta: { profile: [`${PROFILE}lf-Organization-profile`] },
    // 已知代碼寫機構名稱，其他值（空白、格式不對的測試值）用合成名稱。
    name: hospitalName(code) || `合成醫院 ${id}`
  };
  if (code !== undefined && code !== null) {
    organization.identifier = [{ system: HOSPITAL_SYSTEM, value: code }];
  }
  return organization;
}

// 一個長表個案。回傳 { composition, resources, byProfile }：
//   composition  lf-Composition-profile 的 Composition
//   resources    Composition 加上它的欄位資源（不含 Patient、Organization）
//   byProfile    profile id → 欄位資源，測試要改寫個別元素時使用
//
// 參數：
//   id              Composition.id，也是欄位資源 id 的前綴
//   patientId       Patient.id
//   organizationId  申報醫院 Organization.id（1.1）
//   fields          { 欄位序號: 長表原始值 }，不含 1.1、5.3、5.4
//   status          Composition.status，預設 final
//   ssfCodeSystems  例如 { SSF7: 'ssf-7-breast-codesystem' }
function buildCase({ id, patientId, organizationId, organizationName, fields = {}, status = 'final', ssfCodeSystems = {} }) {
  const byProfile = {};
  const sectionEntries = Object.fromEntries(Object.keys(SECTIONS).map(key => [key, []]));
  for (const [fieldNo, raw] of Object.entries(fields)) {
    if (raw === undefined || raw === null) continue;
    const spec = FIELDS[fieldNo];
    if (!spec) {
      throw new Error(NON_ENTRY_FIELDS.includes(fieldNo)
        ? `欄位 ${fieldNo} 不屬於個案資源：1.1 用 buildOrganization，5.3、5.4 用 buildPatient`
        : `case-builder 不支援欄位 ${fieldNo}`);
    }
    if (typeof raw !== 'string') throw new Error(`欄位 ${fieldNo} 的原始值必須是字串`);
    let resource = byProfile[spec.profile];
    if (!resource) {
      resource = {
        resourceType: spec.type,
        id: `${id}-${spec.profile.replace(/^lf-/, '').replace(/-profile$/, '')}`,
        meta: { profile: [`${PROFILE}${spec.profile}`] },
        subject: { reference: `Patient/${patientId}` }
      };
      if (spec.type === 'Observation') {
        resource.status = 'final';
        resource.code = { coding: [typeof spec.loinc === 'string' ? { system: 'http://loinc.org', code: spec.loinc } : spec.loinc] };
      } else if (spec.type === 'Procedure') {
        resource.status = 'completed';
      }
      byProfile[spec.profile] = resource;
      sectionEntries[spec.section].push({ reference: `${spec.type}/${resource.id}` });
    }
    spec.apply(resource, raw, { ssfCodeSystems });
  }
  const composition = {
    resourceType: 'Composition',
    id,
    meta: { profile: [`${PROFILE}lf-Composition-profile`] },
    status,
    type: { coding: [{ system: 'http://loinc.org', code: '72134-0', display: 'Cancer event report' }] },
    subject: { reference: `Patient/${patientId}` },
    date: '2026-01-15T10:00:00+08:00',
    author: organizationId ? [organizationReference(organizationId, organizationName)] : [],
    title: '癌症登記長表（合成測試個案）',
    section: Object.entries(SECTIONS).map(([key, section]) => ({
      title: section.title,
      code: { coding: [{ system: section.system, code: section.code }] },
      entry: sectionEntries[key]
    })).map(section => {
      if (section.entry.length === 0) delete section.entry;
      return section;
    })
  };
  return { composition, resources: [composition, ...Object.values(byProfile)], byProfile };
}

// 把資源包成 collection Bundle。cql-exec-fhir 以 Bundle 內的 Patient 作為 context。
function buildBundle(resources) {
  return {
    resourceType: 'Bundle',
    type: 'collection',
    entry: resources.map(resource => ({
      fullUrl: `https://example.org/fhir/${resource.resourceType}/${resource.id}`,
      resource
    }))
  };
}

// 一位病人、一家醫院、一到多個個案的常用組合。
//   patient        { id, vitalStatus, lastContactOrDeath }
//   hospitalCode   長表 1.1（所有個案共用）。個案可用 case.hospitalCode 另外指定
//   cases          [{ id, fields, status, ssfCodeSystems, hospitalCode }]
function buildPatientBundle({ patient, hospitalCode = '0401020013', cases }) {
  const organizations = new Map();
  const organizationFor = code => {
    if (!organizations.has(code)) {
      organizations.set(code, buildOrganization({ id: `${patient.id}-org${organizations.size + 1}`, code }));
    }
    return organizations.get(code);
  };
  const resources = [];
  for (const spec of cases) {
    const code = Object.prototype.hasOwnProperty.call(spec, 'hospitalCode') ? spec.hospitalCode : hospitalCode;
    const organization = organizationFor(code);
    resources.push(...buildCase({
      ...spec, patientId: patient.id, organizationId: organization.id, organizationName: hospitalName(code)
    }).resources);
  }
  const first = organizations.values().next().value;
  return buildBundle([
    buildPatient({ ...patient, organizationId: first && first.id, organizationName: first && hospitalName(first.identifier && first.identifier[0].value) }),
    ...organizations.values(),
    ...resources
  ]);
}

module.exports = {
  BASE, PROFILE, CS, RAW_EXT, DAR_EXT, HOSPITAL_SYSTEM, HOSPITAL_NAMES, hospitalName,
  FIELDS, SUPPORTED_FIELDS,
  dateParts, setDate, concept,
  buildPatient, buildOrganization, buildCase, buildBundle, buildPatientBundle
};
