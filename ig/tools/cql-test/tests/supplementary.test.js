// ColorectalCancerSupplementaryRules 的測試：MMR、RAS、BRAF、HER2、PD-L1 的判讀與多專科團隊會議。
//
// 預期值依「臨床醫師提供的院內品質指標與判讀規則」手寫，不從執行結果複製：
//   MMR：任一蛋白 Loss 即 dMMR
//   RAS、BRAF：Mutation detected 為突變
//   HER2：0、1+ 陰性，3+ 陽性，2+ 看 FISH
//   PD-L1：取 CPS 數值
//   多專科團隊：團隊別為大腸癌，而且討論日期在該年度
// 判讀邏輯在 TW Oncology Core 的 TWOncoCommon（vendor/oncology-core 的副本），這裡驗證的是
// 本 IG 的取用範圍、團隊別代碼與年度的接法，以及上游規則對大腸癌的資料寫法成立。
'use strict';

const { buildPatient, buildBundle } = require('../lib/case-builder');

const CORE = 'https://ig.fhir.tw/oncology-core';
const LOINC = 'http://loinc.org';
const SNOMED = 'http://snomed.info/sct';
const HGNC = 'http://www.genenames.org/geneId';
const PRESENT = { system: SNOMED, code: '52101004' };
const ABSENT = { system: SNOMED, code: '2667000' };
const MMR = { MLH1: '81691-8', MSH2: '81692-6', MSH6: '81693-4', PMS2: '81694-2' };
const GENE = { KRAS: 'HGNC:6407', NRAS: 'HGNC:7989', BRAF: 'HGNC:1097' };

let serial = 0;
function observation(profile, code, rest, { date = '2025-03-20', status = 'final' } = {}) {
  serial += 1;
  return {
    resourceType: 'Observation',
    id: `obs-${serial}`,
    meta: { profile: [`${CORE}/StructureDefinition/${profile}`] },
    status,
    category: [{ coding: [{ system: 'http://terminology.hl7.org/CodeSystem/observation-category', code: 'laboratory' }] }],
    code: { coding: [code] },
    subject: { reference: 'Patient/pat' },
    effectiveDateTime: date,
    ...rest
  };
}
const marker = (code, rest, options) => observation('Observation-tumor-marker-twonco', code, rest, options);
const mmr = (protein, lost, options) => marker({ system: LOINC, code: MMR[protein] }, { valueCodeableConcept: { coding: [lost ? ABSENT : PRESENT] } }, options);
const her2Ihc = (score, options) => marker({ system: LOINC, code: '18474-7' }, { valueCodeableConcept: { coding: [{ system: `${CORE}/CodeSystem/ihc-score`, code: score }] } }, options);
const her2Fish = (positive, options) => marker({ system: LOINC, code: '31150-6' }, { valueCodeableConcept: { coding: [{ system: SNOMED, code: positive ? '10828004' : '260385009' }] } }, options);
const pdl1 = (quantity, options) => marker({ system: `${CORE}/CodeSystem/oncology-biomarker-code`, code: 'PDL1-CPS' }, { valueQuantity: quantity }, options);
// result：'present'、'absent'、'indeterminate'
const variant = (gene, result, options) => observation('Observation-genomic-variant-twonco', { system: LOINC, code: '69548-6' }, {
  valueCodeableConcept: { coding: [{ system: LOINC, code: { present: 'LA9633-4', absent: 'LA9634-2', indeterminate: 'LA11884-6' }[result] }] },
  component: [{ code: { coding: [{ system: LOINC, code: '48018-6' }] }, valueCodeableConcept: { coding: [{ system: HGNC, code: GENE[gene] }] } }]
}, options);

function mdt(team, discussionDate, { status = 'final', typeCode = '85231-9', date = '2025-06-30T09:00:00+08:00' } = {}) {
  serial += 1;
  return {
    resourceType: 'Composition',
    id: `mdt-${serial}`,
    meta: { profile: [`${CORE}/StructureDefinition/Composition-tumor-board-twonco`] },
    status,
    type: { coding: [{ system: LOINC, code: typeCode }] },
    subject: { reference: 'Patient/pat' },
    date,
    author: [{ display: '合成多專科團隊' }],
    title: '多專科團隊討論紀錄（合成）',
    event: [{
      code: [{ coding: [{ system: `${CORE}/CodeSystem/tumor-board-team`, code: team }] }],
      ...(discussionDate === null ? {} : { period: { start: discussionDate } })
    }]
  };
}

const cases = [];
function check(id, title, resources, expected, options = {}) {
  cases.push({
    id, title,
    ...(options.measurementPeriod ? { measurementPeriod: options.measurementPeriod } : {}),
    bundle: buildBundle([buildPatient({ id: 'pat', vitalStatus: '1', lastContactOrDeath: '20251201' }), ...resources]),
    expected
  });
}

// ---------------------------------------------------------------------------
// MMR：任一蛋白 Loss 即 dMMR
// ---------------------------------------------------------------------------
const intact = ['MLH1', 'MSH2', 'MSH6', 'PMS2'].map(protein => () => mmr(protein, false));
check('mmr-none', '沒有任何 MMR 蛋白結果', [], { 'MMR Status': null });
check('mmr-all-intact', '四個蛋白都保留：pMMR', intact.map(make => make()), { 'MMR Status': 'pMMR' });
for (const protein of ['MLH1', 'MSH2', 'MSH6', 'PMS2']) {
  check(`mmr-${protein.toLowerCase()}-loss`, `只有 ${protein} 缺失，其餘保留：dMMR`,
    ['MLH1', 'MSH2', 'MSH6', 'PMS2'].map(p => mmr(p, p === protein)), { 'MMR Status': 'dMMR' });
}
check('mmr-two-loss', 'MLH1 與 PMS2 缺失：dMMR', [mmr('MLH1', true), mmr('PMS2', true), mmr('MSH2', false), mmr('MSH6', false)], { 'MMR Status': 'dMMR' });
check('mmr-loss-preliminary', '缺失的那一筆還是初步報告（preliminary），不採計，其餘三筆保留：pMMR',
  [mmr('MLH1', true, { status: 'preliminary' }), mmr('MSH2', false), mmr('MSH6', false), mmr('PMS2', false)], { 'MMR Status': 'pMMR' });
check('mmr-loss-entered-in-error', '缺失的那一筆已標為登錄錯誤，只剩這一筆：無結果',
  [mmr('MSH6', true, { status: 'entered-in-error' })], { 'MMR Status': null });

// ---------------------------------------------------------------------------
// RAS（KRAS、NRAS）與 BRAF：Mutation detected 為突變
// ---------------------------------------------------------------------------
check('ras-none', '沒有基因檢測結果', [], { 'RAS Status': null, 'BRAF Status': null });
check('ras-kras-mutated', 'KRAS 偵測到變異', [variant('KRAS', 'present'), variant('NRAS', 'absent')], { 'RAS Status': 'mutated' });
check('ras-nras-mutated', 'NRAS 偵測到變異', [variant('KRAS', 'absent'), variant('NRAS', 'present')], { 'RAS Status': 'mutated' });
check('ras-kras-mutated-only', '只檢測 KRAS 而且偵測到變異：已足以判為突變', [variant('KRAS', 'present')], { 'RAS Status': 'mutated' });
check('ras-wild-type', 'KRAS 與 NRAS 都沒有變異', [variant('KRAS', 'absent'), variant('NRAS', 'absent')], { 'RAS Status': 'wild-type' });
check('ras-kras-only-absent', '只檢測 KRAS 而且沒有變異：NRAS 未知，不能判為 wild-type', [variant('KRAS', 'absent')], { 'RAS Status': null });
check('ras-braf-does-not-count', 'BRAF 的變異不算 RAS', [variant('BRAF', 'present'), variant('KRAS', 'absent'), variant('NRAS', 'absent')],
  { 'RAS Status': 'wild-type', 'BRAF Status': 'mutated' });
check('braf-wild-type', 'BRAF 沒有變異', [variant('BRAF', 'absent')], { 'BRAF Status': 'wild-type', 'RAS Status': null });
check('braf-indeterminate', 'BRAF 檢測結果無法判定', [variant('BRAF', 'indeterminate')], { 'BRAF Status': null });
check('braf-preliminary', 'BRAF 變異的報告還是 preliminary：不採計', [variant('BRAF', 'present', { status: 'preliminary' })], { 'BRAF Status': null });

// ---------------------------------------------------------------------------
// HER2：0、1+ 陰性，3+ 陽性，2+ 看 FISH
// ---------------------------------------------------------------------------
check('her2-none', '沒有 HER2 結果', [], { 'HER2 Status': null });
check('her2-0', 'IHC 0：陰性', [her2Ihc('0')], { 'HER2 Status': 'negative' });
check('her2-1', 'IHC 1+：陰性', [her2Ihc('1+')], { 'HER2 Status': 'negative' });
check('her2-3', 'IHC 3+：陽性', [her2Ihc('3+')], { 'HER2 Status': 'positive' });
check('her2-2-fish-positive', 'IHC 2+、FISH 陽性：陽性', [her2Ihc('2+'), her2Fish(true)], { 'HER2 Status': 'positive' });
check('her2-2-fish-negative', 'IHC 2+、FISH 陰性：陰性', [her2Ihc('2+'), her2Fish(false)], { 'HER2 Status': 'negative' });
check('her2-2-no-fish', 'IHC 2+、沒有 FISH：未定', [her2Ihc('2+')], { 'HER2 Status': 'equivocal' });
check('her2-3-fish-negative', 'IHC 3+ 時不看 FISH', [her2Ihc('3+'), her2Fish(false)], { 'HER2 Status': 'positive' });
check('her2-fish-only', '只有 FISH、沒有 IHC 分數：無法依規則判讀', [her2Fish(true)], { 'HER2 Status': null });
check('her2-latest-wins', '先 1+ 後 3+：取最新一筆', [her2Ihc('1+', { date: '2025-02-01' }), her2Ihc('3+', { date: '2025-04-01' })], { 'HER2 Status': 'positive' });

// ---------------------------------------------------------------------------
// PD-L1：取 CPS 數值
// ---------------------------------------------------------------------------
check('pdl1-none', '沒有 PD-L1 結果', [], { 'PD-L1 CPS Value': null });
check('pdl1-15', 'CPS 15', [pdl1({ value: 15 })], { 'PD-L1 CPS Value': 15 });
check('pdl1-0', 'CPS 0 是有效數值', [pdl1({ value: 0 })], { 'PD-L1 CPS Value': 0 });
check('pdl1-latest', '先 5 後 20：取最新一筆', [pdl1({ value: 5 }, { date: '2025-02-01' }), pdl1({ value: 20 }, { date: '2025-05-01' })], { 'PD-L1 CPS Value': 20 });
check('pdl1-preliminary', '初步報告不採計', [pdl1({ value: 30 }, { status: 'preliminary' })], { 'PD-L1 CPS Value': null });

// ---------------------------------------------------------------------------
// 多專科團隊：團隊別為大腸癌，而且討論日期在該年度（預設量測期間為 2025 年）
// ---------------------------------------------------------------------------
check('mdt-none', '沒有任何討論紀錄', [], { 'Has MDT Discussion': false });
check('mdt-crc-2025', '大腸直腸癌團隊、2025-06-12 討論', [mdt('CRC', '2025-06-12')], { 'Has MDT Discussion': true });
check('mdt-other-team', '胃癌團隊的討論不算', [mdt('GAS', '2025-06-12')], { 'Has MDT Discussion': false });
check('mdt-previous-year', '大腸直腸癌團隊、但討論日期在前一年', [mdt('CRC', '2024-12-30')], { 'Has MDT Discussion': false });
check('mdt-next-year', '大腸直腸癌團隊、但討論日期在次年', [mdt('CRC', '2026-01-05')], { 'Has MDT Discussion': false });
check('mdt-first-day', '年度第一天', [mdt('CRC', '2025-01-01')], { 'Has MDT Discussion': true });
check('mdt-last-day', '年度最後一天', [mdt('CRC', '2025-12-31')], { 'Has MDT Discussion': true });
check('mdt-no-event-date', '沒有討論日期時用紀錄日期（2025-06-30）', [mdt('CRC', null)], { 'Has MDT Discussion': true });
check('mdt-preliminary', '紀錄還是 preliminary：不採計', [mdt('CRC', '2025-06-12', { status: 'preliminary' })], { 'Has MDT Discussion': false });
check('mdt-not-tumor-board', '文件類型不是多專科團隊討論紀錄', [mdt('CRC', '2025-06-12', { typeCode: '11488-4' })], { 'Has MDT Discussion': false });
check('mdt-other-and-crc', '同年有胃癌團隊與大腸直腸癌團隊各一次', [mdt('GAS', '2025-03-01'), mdt('CRC', '2025-09-01')], { 'Has MDT Discussion': true });
check('mdt-period-2026', '量測期間為 2026 年時，2025 年的討論不算', [mdt('CRC', '2025-06-12')], { 'Has MDT Discussion': false },
  { measurementPeriod: ['2026-01-01', '2026-12-31'] });

// ---------------------------------------------------------------------------
// IG 的範例資源（ig/input/fsh/examples.fsh，由 SUSHI 產生到 ig/fsh-generated/resources）
// 判讀結果必須與範例頁所寫的相同。
// ---------------------------------------------------------------------------
{
  const fs = require('node:fs');
  const path = require('node:path');
  const IG = path.resolve(__dirname, '../../..');
  const read = file => {
    const full = path.join(IG, file);
    if (!fs.existsSync(full)) throw new Error(`找不到 ${full}，請先在 ig 目錄執行 sushi，並執行 node ig/tools/examples/build-examples.js`);
    return JSON.parse(fs.readFileSync(full, 'utf8'));
  };
  const generated = names => names.map(name => read(`fsh-generated/resources/${name}.json`));
  const PROTEINS = ['mlh1', 'pms2', 'msh2', 'msh6'];
  cases.push({
    id: 'example-case-e',
    title: 'IG 範例，個案 E 的病人：dMMR、RAS mutated、BRAF wild-type、HER2 negative、CPS 15、2025 年有大腸直腸癌團隊討論',
    bundle: buildBundle([
      read('input/examples/Patient-crc-patient-polyp.json'),
      ...generated(PROTEINS.map(protein => `Observation-crc-mmr-dmmr-${protein}`)),
      ...generated(['Observation-crc-kras-mutated', 'Observation-crc-nras-wild-type', 'Observation-crc-braf-wild-type',
        'Observation-crc-her2-ihc-2plus', 'Observation-crc-her2-fish-negative', 'Observation-crc-pdl1-cps-15', 'Composition-crc-mdt-note'])
    ]),
    expected: { 'MMR Status': 'dMMR', 'RAS Status': 'mutated', 'BRAF Status': 'wild-type', 'HER2 Status': 'negative', 'PD-L1 CPS Value': 15, 'Has MDT Discussion': true }
  });
  cases.push({
    id: 'example-case-a',
    title: 'IG 範例，個案 A 的病人：pMMR，沒有其他檢驗與討論紀錄',
    bundle: buildBundle([
      read('input/examples/Patient-crc-patient-colon.json'),
      ...generated(PROTEINS.map(protein => `Observation-crc-mmr-pmmr-${protein}`))
    ]),
    expected: { 'MMR Status': 'pMMR', 'RAS Status': null, 'BRAF Status': null, 'HER2 Status': null, 'PD-L1 CPS Value': null, 'Has MDT Discussion': false }
  });
}

module.exports = { library: 'ColorectalCancerSupplementaryRules', cases };
