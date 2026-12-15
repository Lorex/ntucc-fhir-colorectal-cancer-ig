// 大腸癌指標 library 的測試。
//
// 測試個案沿用 tests/fixtures/synthetic-cases.json（腫瘤層級的抽象個案，預期值依指標原文手寫，
// Python 參考實作 reference/ 也用同一份）。這裡把每個個案轉成 0.2.0 起的資料形狀：
// 一顆腫瘤 = 一份 TWCR_LF Composition（id 沿用腫瘤 id）加上它的欄位資源，
// 指標 1 的臨床事實與第五點宣告連到個案的原發腫瘤 Condition。
// 預期值讀 tests/fixtures/cql/expected.json（scripts/build_fixtures.py 由參考實作產生，
// 並已核對與手寫預期一致）。每個個案比對全部 13 個群體。
//
// 改版前的模型是「一個欄位一筆 Observation」。少數個案測的是舊模型才有的資料形狀，
// 在新模型沒有對等的寫法，處理方式記在 tests/fixtures/cql/model-notes.json。
'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { PROFILE, buildPatient, buildOrganization, buildCase, buildBundle } = require('../lib/case-builder');

const ROOT = path.resolve(__dirname, '../../../..');
const CANON = 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig';
const CONCEPT_CS = `${CANON}/CodeSystem/crc-indicator-concept`;
const OUTSIDE_CS = `${CANON}/CodeSystem/crc-outside-data`;
const LOINC = 'http://loinc.org';
const SNOMED = 'http://snomed.info/sct';

const readJson = file => JSON.parse(fs.readFileSync(path.join(ROOT, file), 'utf8'));
const synthetic = readJson('tests/fixtures/synthetic-cases.json');
const expected = readJson('tests/fixtures/cql/expected.json');
const valueSets = readJson('tests/fixtures/cql/value-sets.json');

// 模型差異表（手寫維護）：adapted 是轉換時改用新模型對等寫法的個案，skipped 是新模型無法表示
// 而不執行的個案，differs 是新舊模型結果不同的個案與新模型的預期值。
const notes = readJson('tests/fixtures/cql/model-notes.json');
const ADAPTED = notes.adapted;
const SKIPPED = notes.skipped;
const DIFFERS = notes.differs;

// 舊規則的現行值：status 為 final、amended、corrected，issued 最晚者，沒有 issued 的排最後，相同時取 id 較大者。
function currentValue(versions) {
  const usable = versions.filter(v => ['final', 'amended', 'corrected'].includes(v.status));
  if (usable.length === 0) return null;
  const rank = v => (v.issued ? Date.parse(v.issued) : -Infinity);
  usable.sort((a, b) => rank(a) - rank(b) || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
  return usable[usable.length - 1].value;
}

const PATHOLOGY_FINDINGS = {
  B: { question: '85290-5', met: [LOINC, 'LA27251-0'], notMet: [LOINC, 'LA27250-2'], translation: [SNOMED, '370109009'] },
  C: { question: '59544-7', met: [LOINC, 'LA13328-2'], notMet: [LOINC, 'LA13327-4'], translation: [SNOMED, '395717001'] },
  D: { question: '33732-9', met: [SNOMED, '1155704001'], notMet: [SNOMED, '1155703007'], translation: [SNOMED, '369718005'] }
};

const coding = ([system, code]) => ({ system, code });
const category = code => [{ coding: [{ system: 'http://terminology.hl7.org/CodeSystem/observation-category', code }] }];

function minusDays(isoDate, days) {
  const d = new Date(`${isoDate}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() - days);
  return d.toISOString().slice(0, 10);
}

// 指標 1 的臨床事實，全部連到個案的原發腫瘤 Condition。
function polypResources(tumour, primary, subject) {
  const polyp = tumour.polyp;
  const out = [];
  if (!polyp) return out;
  const tumourRef = { reference: `Condition/${primary.id}` };
  if (polyp.malignant_polyp) {
    primary.code = { coding: [{ system: CONCEPT_CS, code: 'malignant-polyp-t1' }] };
    primary.verificationStatus = { coding: [{ system: 'http://terminology.hl7.org/CodeSystem/condition-ver-status', code: polyp.malignant_polyp }] };
  }
  if (polyp.report_issued) {
    const reportId = `${tumour.id}-report`;
    out.push({
      resourceType: 'DiagnosticReport', id: reportId, status: 'final', subject,
      category: [{ coding: [{ system: 'http://terminology.hl7.org/CodeSystem/v2-0074', code: 'SP' }] }],
      code: { coding: [{ system: LOINC, code: '11529-5' }] },
      issued: polyp.report_issued_at || `${polyp.report_issued}T10:00:00+08:00`
    });
    if (polyp.report_linked !== false) primary.evidence = [{ detail: [{ reference: `DiagnosticReport/${reportId}` }] }];
  }
  for (const [letter, present] of Object.entries(polyp.features || {})) {
    const finding = {
      resourceType: 'Observation', id: `${tumour.id}-feature-${letter.toLowerCase()}`, status: 'final',
      subject, focus: [tumourRef]
    };
    if (letter === 'A') {
      Object.assign(finding, {
        category: category('procedure'), effectiveDateTime: minusDays(polyp.report_issued, 4),
        code: { coding: [{ system: CONCEPT_CS, code: 'criterion-a-polyp-incompletely-excised' }] },
        valueBoolean: present
      });
    } else {
      const spec = PATHOLOGY_FINDINGS[letter];
      const answers = present === true ? [spec.met]
        : present === false ? [spec.notMet]
        : present === 'contradictory' ? [spec.met, spec.notMet]
        : present === 'met-with-translation' ? [spec.met, spec.translation]
        : null;
      if (!answers) throw new Error(`${tumour.id}: 不認得的條件 ${letter} 設定 ${JSON.stringify(present)}`);
      Object.assign(finding, {
        category: category('laboratory'), effectiveDateTime: polyp.report_issued,
        code: { coding: [{ system: LOINC, code: spec.question }] },
        valueCodeableConcept: { coding: answers.map(coding) }
      });
    }
    out.push(finding);
  }
  (polyp.resections || []).forEach((resection, index) => {
    out.push({
      resourceType: 'Procedure', id: `${tumour.id}-resection-${index}`, status: resection.status,
      code: { coding: [{ system: CONCEPT_CS, code: 'curative-resection' }] },
      subject, reasonReference: [tumourRef],
      performedDateTime: resection.at || `${resection.date}T09:00:00+08:00`
    });
  });
  return out;
}

function rewriteEntryReferences(composition, style) {
  for (const section of composition.section) {
    for (const entry of section.entry || []) {
      if (style === 'versioned') entry.reference = `${entry.reference}/_history/1`;
      else if (style === 'absolute') entry.reference = `https://hospital.example.org/fhir/${entry.reference}`;
    }
  }
}

function toBundle(item) {
  const patientId = item.id;
  const subject = { reference: `Patient/${patientId}` };
  // 5.3、5.4 在 TWCR_LF 由 Patient 承載，同一病人的各腫瘤必須一致。
  const perTumour = item.tumours.map(t => ({
    vital: t.fields['5.4'] ? currentValue(t.fields['5.4']) : null,
    last: t.fields['5.3'] ? currentValue(t.fields['5.3']) : null
  }));
  const distinct = new Set(perTumour.map(v => JSON.stringify(v)));
  if (distinct.size > 1) throw new Error(`${item.id}: 同一病人的腫瘤 5.3、5.4 不一致，無法轉成 TWCR_LF 形狀`);
  let { vital, last } = perTumour[0];
  if (vital !== null && !['0', '1'].includes(vital)) {
    if (!ADAPTED[item.id]) throw new Error(`${item.id}: 5.4 = ${JSON.stringify(vital)} 需要列入 ADAPTED`);
    vital = vital.trim() === '0' && /^[ \t]*0[ \t]*$/.test(vital) ? '0' : null;
  }

  const organizations = new Map();
  const organizationFor = code => {
    const key = code === null ? '\u0000none' : code;
    if (!organizations.has(key)) {
      organizations.set(key, buildOrganization({ id: `${patientId}-org${organizations.size + 1}`, code }));
    }
    return organizations.get(key);
  };

  const resources = [];
  const primaryIds = {};
  for (const tumour of item.tumours) {
    const fields = {};
    let hospital = null;
    for (const [fieldNo, versions] of Object.entries(tumour.fields)) {
      if (versions.length > 1 && !ADAPTED[item.id]) throw new Error(`${item.id}: 欄位 ${fieldNo} 有多個版本，需要列入 ADAPTED`);
      const value = currentValue(versions);
      if (value === null) continue;
      if (fieldNo === '1.1') hospital = value;
      else if (fieldNo !== '5.3' && fieldNo !== '5.4') fields[fieldNo] = value;
    }
    const organization = organizationFor(hospital);
    const built = buildCase({
      id: tumour.id, patientId, organizationId: organization.id, organizationName: organization.name, fields,
      status: tumour.verification === 'entered-in-error' ? 'entered-in-error' : 'final'
    });
    const primary = built.byProfile['lf-PrimaryCancer-profile'];
    if (!primary) throw new Error(`${tumour.id}: 沒有原發腫瘤資源（缺 2.6、2.8、2.9）`);
    primaryIds[tumour.id] = primary.id;
    if (tumour.reference && tumour.reference !== 'relative') rewriteEntryReferences(built.composition, tumour.reference);
    if (tumour.foreign_subject) {
      for (const resource of built.resources) resource.subject = { reference: 'Patient/someone-else' };
    }
    resources.push(...built.resources, ...polypResources(tumour, primary, subject));
  }

  // 第五點：每個個案、每項指標一筆 CRCOutsideDataExclusion，focus 指向個案的原發腫瘤。
  const declarations = Object.entries(item.outside_excluded || {})
    .flatMap(([measure, ids]) => ids.map(id => [measure, id, 'final']))
    .concat(item.outside_ignored || []);
  declarations.forEach(([measure, tumourId, status, override], index) => {
    const declaration = {
      resourceType: 'Observation', id: `${patientId}-outside-${index}`, status,
      code: { coding: [{ system: OUTSIDE_CS, code: `excluded-qi0${measure}` }] },
      subject, focus: [{ reference: `Condition/${primaryIds[tumourId]}` }],
      valueCodeableConcept: { coding: [{ system: OUTSIDE_CS, code: 'numerator-outside-not-obtained' }] },
      issued: '2026-01-15T10:00:00+08:00'
    };
    for (const [key, value] of Object.entries(override || {})) {
      if (value === null) delete declaration[key]; else declaration[key] = value;
    }
    resources.push(declaration);
  });

  const first = organizations.values().next().value;
  const patient = buildPatient({
    id: patientId, organizationId: first && first.id, organizationName: first && first.name,
    ...(vital === null ? {} : { vitalStatus: vital }),
    ...(last === null ? {} : { lastContactOrDeath: last })
  });
  return buildBundle([patient, ...organizations.values(), ...resources]);
}

const cases = [];
for (const item of synthetic.cases) {
  if (SKIPPED[item.id]) continue;
  const reference = expected[item.id];
  if (!reference) throw new Error(`${item.id}: tests/fixtures/cql/expected.json 沒有這個個案，請重跑 scripts/build_fixtures.py`);
  cases.push({
    id: item.id,
    title: item.description,
    ...(item.measurement_period ? { measurementPeriod: item.measurement_period } : {}),
    bundle: toBundle(item),
    expected: { ...reference, ...(DIFFERS[item.id] ? DIFFERS[item.id].expected : {}) }
  });
}

for (const id of [...Object.keys(ADAPTED), ...Object.keys(SKIPPED), ...Object.keys(DIFFERS)]) {
  if (!synthetic.cases.some(item => item.id === id)) throw new Error(`模型差異表列了不存在的個案 ${id}`);
}

// MeasureReport 範例（ig/input/fsh/measure-reports.fsh，由 scripts/build_fixtures.py 以參考實作產生）的
// 各群體數量必須等於同一批個案的預期值加總。計入的個案：使用預設量測期間，且不在 skipped、differs。
{
  const fsh = fs.readFileSync(path.join(ROOT, 'ig/input/fsh/measure-reports.fsh'), 'utf8');
  const counted = cases.filter(c => !c.measurementPeriod && !DIFFERS[c.id]);
  // 彙總方式與摘要 MeasureReport 相同（參考實作的 proportion）：分母排除只計在分母內者，
  // 分子只計在分母內而且沒有被排除者。
  const members = name => new Set(counted.flatMap(c => c.expected[name].map(id => `${c.id}/${id}`)));
  for (const n of [1, 2, 3]) {
    const start = fsh.indexOf(`Instance: SyntheticSummaryReport0${n}`);
    if (start < 0) throw new Error(`measure-reports.fsh 沒有 SyntheticSummaryReport0${n}`);
    const next = fsh.indexOf('\nInstance:', start + 1);
    const block = fsh.slice(start, next < 0 ? undefined : next);
    const actual = [...block.matchAll(/population\[\d\]\.count = (\d+)/g)].map(m => Number(m[1]));
    const denominator = members(`Denominator ${n}`);
    const exclusion = members(`Denominator ${n} Exclusion`);
    const numerator = members(`Numerator ${n}`);
    const want = [
      members('Initial Population').size,
      denominator.size,
      [...exclusion].filter(id => denominator.has(id)).length,
      [...numerator].filter(id => denominator.has(id) && !exclusion.has(id)).length
    ];
    if (JSON.stringify(actual) !== JSON.stringify(want)) {
      throw new Error(`MeasureReport 範例指標 ${n} 的群體數量 ${actual.join('、')} 與測試個案預期值的加總 ${want.join('、')} 不一致，請重跑 scripts/build_fixtures.py`);
    }
  }
}

module.exports = { library: 'ColorectalCancerCoreIndicators', valueSets, cases, ADAPTED, SKIPPED, DIFFERS, PROFILE };
