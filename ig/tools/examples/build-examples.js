// 產生本 IG 的合成範例個案：ig/input/examples/Bundle-<個案代號>.json。
// 沿用肺癌診療核心測量指標 IG 的範例產生器，改成大腸癌的個案與代碼。
//
// TWCR_LF 的 Composition profile 要求長表的每個欄位資源都要出現，所以範例不從零寫起，
// 而是以 TWCR_LF 套件裡的完整範例（examples/Bundle-LFBundleExample.json，一份文件 Bundle）
// 為底，再用 tools/cql-test/lib/case-builder.js 的欄位定義，把指標用到的
// 欄位改寫成各個案的長表原始值。與指標無關的欄位沿用 TWCR_LF 範例的值，沒有臨床意義。
//
// 另外為 ig/input/fsh/examples.fsh 的範例產生它們參照的獨立資源，內容取自同一個案的 Bundle：
// 惡性息肉個案的病人、申報醫院與原發腫瘤（Patient、Organization、Condition），給指標 1 的臨床事實
// 與 dMMR 組的蛋白檢驗參照，以及個案 A 的病人（Patient），給 pMMR 組的蛋白檢驗參照。
//
// 用法：node ig/tools/examples/build-examples.js
//
// 底稿與代碼的 display 都從 TWCR_LF 套件讀取。底稿不複製進本 repo，因為上游範例帶有
// 上游自己的機構名稱與識別碼系統，本腳本會把病人、醫院名稱與摘錄者換成合成值，
// 並在最後檢查輸出不含底稿的這些字串。套件目錄預設依序找
// ~/.fhir/packages/fhir.twcrlf#current/package 與 fhir.twcrlf#dev/package，
// 也可以用環境變數 TWCRLF_PACKAGE 指定。只讀取，不會寫入套件快取。
//
// TWCR_LF 改版後的更新步驟：重新複製 tools/cql-test/lib 與 vendor/twcrlf 的兩個 CQL 檔，
// 重跑本腳本，再跑 ig/tools/cql-test/run.sh。
'use strict';

const HOSPITAL_CODE = '0401020013';
const HOSPITAL_NAME = '國立臺灣大學醫學院附設醫院癌醫中心分院';

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const ROOT = path.resolve(__dirname, '../..');
const builder = require(path.join(ROOT, 'tools/cql-test/lib/case-builder'));
const CASES = require('./cases');

const OUT_DIR = path.join(ROOT, 'input/examples');
const FULL_URL_BASE = 'https://example.org/fhir';
const LF_CODE_SYSTEM_BASE = 'https://ig.fhir.tw/twcrlf/CodeSystem/';

// ---------------------------------------------------------------------------
// TWCR_LF 代碼的 display
// ---------------------------------------------------------------------------

function packageDir() {
  const candidates = [
    process.env.TWCRLF_PACKAGE,
    path.join(os.homedir(), '.fhir/packages/fhir.twcrlf#current/package'),
    path.join(os.homedir(), '.fhir/packages/fhir.twcrlf#dev/package')
  ].filter(Boolean);
  const found = candidates.find(dir => fs.existsSync(dir));
  if (!found) throw new Error(`找不到 TWCR_LF 套件目錄，請設定 TWCRLF_PACKAGE。已嘗試：${candidates.join('、')}`);
  return found;
}

const BASE_BUNDLE = path.join(packageDir(), 'examples/Bundle-LFBundleExample.json');

// TWCR_LF 以外的代碼系統（ICD-O-3、SNOMED CT）只列出範例個案實際用到的代碼。
// 個案用到這裡沒有的代碼時會直接報錯，補上後再產生。
const OTHER_DISPLAYS = {
  'http://terminology.hl7.org/CodeSystem/icd-o-3': {
    'C18.2': 'Ascending colon',
    'C18.7': 'Sigmoid colon',
    'C20.9': 'Rectum, NOS',
    '8140/3': 'Adenocarcinoma, NOS'
  },
  'http://snomed.info/sct': {
    '385432009': 'Not applicable'
  }
};

// 結腸與直腸在 AJCC 第八版是第 20 章。期別與 TNM 的 Observation.method 一律改成這個代碼。
const AJCC_SYSTEM = `${LF_CODE_SYSTEM_BASE}lf-EditAndChapOfAJCC-codesystem`;
const AJCC_COLORECTAL = '08020';

const displayCache = {};
function displayOf(system, code) {
  if (OTHER_DISPLAYS[system]) {
    if (!(code in OTHER_DISPLAYS[system])) throw new Error(`build-examples.js 的 OTHER_DISPLAYS 沒有 ${system} 的代碼 ${code}`);
    return OTHER_DISPLAYS[system][code];
  }
  if (!system.startsWith(LF_CODE_SYSTEM_BASE)) return undefined;
  const id = system.slice(LF_CODE_SYSTEM_BASE.length);
  if (!(id in displayCache)) {
    const file = path.join(packageDir(), `CodeSystem-${id}.json`);
    if (!fs.existsSync(file)) throw new Error(`TWCR_LF 套件內沒有代碼系統 ${id}`);
    const map = {};
    const walk = concepts => { for (const c of concepts || []) { map[c.code] = c.display; walk(c.concept); } };
    walk(JSON.parse(fs.readFileSync(file, 'utf8')).concept);
    displayCache[id] = map;
  }
  if (!(code in displayCache[id])) throw new Error(`代碼系統 ${id} 沒有代碼 ${code}`);
  return displayCache[id][code];
}

// 補上 coding.display。原本有 text 的 CodeableConcept 保留 text（必填的 profile 才不會缺）。
function finishConcept(concept, previous) {
  for (const coding of concept.coding || []) {
    const display = displayOf(coding.system, coding.code);
    if (display) coding.display = display;
  }
  if (concept.text === undefined && previous && previous.text !== undefined) {
    concept.text = (concept.coding && concept.coding[0] && (concept.coding[0].display || concept.coding[0].code)) || previous.text;
  }
  return concept;
}

// ---------------------------------------------------------------------------
// 把 case-builder 產生的欄位資源合併到底稿資源
// ---------------------------------------------------------------------------

function isConcept(value) {
  return value && typeof value === 'object' && !Array.isArray(value) && ('coding' in value || 'text' in value);
}

function mergeExtensions(target, built) {
  target.extension = target.extension || [];
  for (const ext of built) {
    const existing = target.extension.find(e => e.url === ext.url);
    if (!existing) { target.extension.push(finishExtension(ext, undefined)); continue; }
    if (ext.extension) { mergeExtensions(existing, ext.extension); continue; }
    const previous = Object.keys(existing).filter(k => /^_?value/.test(k)).map(k => existing[k])[0];
    for (const key of Object.keys(existing)) if (/^_?value/.test(key)) delete existing[key];
    Object.assign(existing, finishExtension(ext, previous));
  }
}

function finishExtension(ext, previous) {
  const result = { ...ext };
  for (const key of Object.keys(result)) {
    if (key === 'valueCodeableConcept') result[key] = finishConcept(result[key], previous);
  }
  if (result.extension) result.extension = result.extension.map(e => finishExtension(e, undefined));
  return result;
}

const GROUPS = [/^_?value/, /^_?performed/, /^_?onset/];

function mergeResource(target, built) {
  const keys = Object.keys(built).filter(k => !['resourceType', 'id', 'meta', 'subject', 'status'].includes(k));
  // 同一組 choice 元素（value[x]、performed[x]、onset[x]）先清掉底稿的值再寫入
  for (const group of GROUPS) {
    if (keys.some(k => group.test(k))) {
      for (const key of Object.keys(target)) if (group.test(key)) delete target[key];
    }
  }
  for (const key of keys) {
    const value = built[key];
    if (target.resourceType === 'Observation' && key === 'code') continue; // 保留底稿的 LOINC 代碼與 display
    if (key === 'extension') { mergeExtensions(target, value); continue; }
    if (key === 'bodySite') {
      for (const site of value) {
        const system = site.coding[0].system;
        const index = (target.bodySite || []).findIndex(b => b.coding && b.coding[0].system === system);
        const finished = finishConcept(site, index >= 0 ? target.bodySite[index] : undefined);
        if (index >= 0) target.bodySite[index] = finished; else (target.bodySite = target.bodySite || []).push(finished);
      }
      continue;
    }
    if (isConcept(value)) { target[key] = finishConcept(value, target[key]); continue; }
    if (Array.isArray(value) && value.every(isConcept)) {
      target[key] = value.map((item, i) => finishConcept(item, (target[key] || [])[i]));
      continue;
    }
    if (key === 'evidence') {
      target[key] = value.map((item, i) => ({ ...item, code: item.code.map((c, j) => finishConcept(c, (((target[key] || [])[i] || {}).code || [])[j])) }));
      continue;
    }
    target[key] = value;
  }
}

// ---------------------------------------------------------------------------
// 個案
// ---------------------------------------------------------------------------

function profileId(resource) {
  const profile = (resource.meta && resource.meta.profile && resource.meta.profile[0]) || '';
  return profile.split('|')[0].split('/').pop();
}

function isoDate(raw) {
  return `${raw.slice(0, 4)}-${raw.slice(4, 6)}-${raw.slice(6, 8)}`;
}

// 合成的身分證字號。格式與真實字號相同（英文字母、性別碼、七碼流水號、檢查碼），
// 但檢查碼刻意比正確值多 1，所以不可能是任何人的真實字號。
function syntheticNationalId(gender, serial) {
  const body = `${gender === 'female' ? 2 : 1}${String(serial).padStart(7, '0')}`;
  const weights = [1, 9, 8, 7, 6, 5, 4, 3, 2, 1];
  const digits = [1, 0, ...body.split('').map(Number)]; // 字母 A 換算為 10
  const sum = digits.reduce((total, digit, i) => total + digit * weights[i], 0);
  const valid = (10 - (sum % 10)) % 10;
  return `A${body}${(valid + 1) % 10}`;
}

function buildExample(spec) {
  const bundle = JSON.parse(fs.readFileSync(BASE_BUNDLE, 'utf8'));
  const resources = bundle.entry.map(entry => entry.resource);

  // 1. 重新編 id，並改寫所有參照
  const renames = [];
  for (const resource of resources) {
    delete resource.text;
    const stem = resource.id.replace(/^LF/, '').replace(/Example$/, '');
    const newId = resource.resourceType === 'Composition' ? spec.id : `${spec.id}-${stem}`;
    if (newId.length > 64) throw new Error(`id 太長：${newId}`);
    renames.push([`${resource.resourceType}/${resource.id}`, `${resource.resourceType}/${newId}`]);
    resource.id = newId;
  }
  let text = JSON.stringify(resources);
  for (const [from, to] of renames) text = text.split(`"${from}"`).join(`"${to}"`);
  const renamed = JSON.parse(text);
  const byProfile = {};
  for (const resource of renamed) {
    const id = profileId(resource);
    if (byProfile[id]) throw new Error(`底稿有兩個資源宣告 ${id}`);
    byProfile[id] = resource;
  }

  // 2. 病人（含長表 5.3、5.4）
  const patient = byProfile['lf-Patient-profile'];
  const builtPatient = builder.buildPatient({ id: patient.id, vitalStatus: spec.patient.vitalStatus, lastContactOrDeath: spec.patient.lastContactOrDeath });
  // lf-Patient-profile 要求身分證字號與病歷號各一筆。身分證字號沿用底稿的型別寫法，值改成合成值。
  const nationalId = patient.identifier.find(i => i.type.coding.some(c => c.code === 'NNxxx'));
  if (!nationalId) throw new Error('底稿的病人沒有身分證字號');
  nationalId.value = syntheticNationalId(spec.patient.gender, CASES.indexOf(spec) + 1);
  patient.identifier = [nationalId, {
    type: { coding: [{ system: 'http://terminology.hl7.org/CodeSystem/v2-0203', code: 'MR', display: 'Medical record number' }] },
    system: 'https://example.org/fhir/sid/medical-record-number',
    value: spec.patient.medicalRecordNumber
  }];
  patient.name = [{ use: 'official', text: spec.patient.name }];
  patient.gender = spec.patient.gender;
  patient.birthDate = spec.patient.birthDate;
  for (const key of Object.keys(patient)) if (/^_?deceased/.test(key)) delete patient[key];
  patient.deceasedBoolean = builtPatient.deceasedBoolean;
  mergeExtensions(patient, builtPatient.extension || []);

  // 2b. 申報醫院與摘錄者。profile 要求醫事機構代碼必須在 TW Core 的醫事機構代碼值集內，
  //     系列 IG 的範例一律使用同一個代碼。個案內容是合成資料，與該機構的實際病人無關。
  for (const identifier of byProfile['lf-Organization-profile'].identifier || []) {
    if (/organization-identifier-tw/.test(identifier.system || '')) identifier.value = HOSPITAL_CODE;
  }
  byProfile['lf-Organization-profile'].name = HOSPITAL_NAME;
  byProfile['lf-Practitioner-profile'].identifier = [{ system: 'https://example.org/fhir/sid/registrar-number', value: 'SYN-REG-001' }];

  // 3. 指標用到的欄位
  const built = builder.buildCase({
    id: 'tmp', patientId: patient.id, organizationId: byProfile['lf-Organization-profile'].id,
    fields: spec.fields, ssfCodeSystems: spec.ssfCodeSystems || {}
  });
  for (const [id, resource] of Object.entries(built.byProfile)) {
    if (!byProfile[id]) throw new Error(`底稿沒有 ${id} 的資源`);
    mergeResource(byProfile[id], resource);
  }

  // 4. 文件層的日期、標題與識別碼
  const diagnosisDate = isoDate(spec.fields['2.5']);
  const composition = byProfile['lf-Composition-profile'];
  composition.title = `癌症登記長表（${spec.title}）`;
  composition.date = `${spec.reportDate}T10:00:00+08:00`;
  byProfile['lf-Encounter-profile'].period = { start: diagnosisDate };
  for (const resource of renamed) {
    if (resource.resourceType === 'Observation' && resource.effectiveDateTime) resource.effectiveDateTime = diagnosisDate;
    const method = resource.method && resource.method.coding && resource.method.coding.find(c => c.system === AJCC_SYSTEM);
    if (method) {
      method.code = AJCC_COLORECTAL;
      method.display = displayOf(AJCC_SYSTEM, AJCC_COLORECTAL);
      resource.method.text = method.display;
    }
  }

  return {
    resourceType: 'Bundle',
    id: spec.id,
    meta: bundle.meta,
    identifier: { system: 'https://example.org/fhir/sid/registry-document', value: spec.id },
    type: 'document',
    timestamp: `${spec.reportDate}T10:00:00+08:00`,
    entry: renamed.map(resource => ({ fullUrl: `${FULL_URL_BASE}/${resource.resourceType}/${resource.id}`, resource }))
  };
}

const BASE_LEAK_PATTERNS = [/A123456789/, /vghtpe/i, /榮民/, /Wang Amy/];

const CANON = 'https://healthymind-tech.github.io/ntucc-fhir-colorectal-cancer-ig';

// 指標 1 臨床事實範例參照的獨立資源，取自惡性息肉個案的 Bundle。
// 原發腫瘤另外標示為惡性息肉（code、verificationStatus、evidence），並同時宣告
// lf-PrimaryCancer-profile 與本 IG 的 crc-malignant-polyp-condition。
function standaloneResources(bundle, standalone) {
  const find = profile => bundle.entry.map(e => e.resource).find(r => profileId(r) === profile);
  const patient = JSON.parse(JSON.stringify(find('lf-Patient-profile')));
  if (standalone.patientOnly) {
    patient.id = standalone.patientId;
    patient.managingOrganization = { reference: 'Organization/crc-organization-synthetic' };
    return [patient];
  }
  const organization = JSON.parse(JSON.stringify(find('lf-Organization-profile')));
  const tumour = JSON.parse(JSON.stringify(find('lf-PrimaryCancer-profile')));
  organization.id = 'crc-organization-synthetic';
  patient.id = 'crc-patient-polyp';
  patient.managingOrganization = { reference: `Organization/${organization.id}` };
  tumour.id = 'crc-malignant-polyp';
  tumour.meta.profile = [...tumour.meta.profile, `${CANON}/StructureDefinition/crc-malignant-polyp-condition`];
  tumour.subject = { reference: `Patient/${patient.id}` };
  delete tumour.encounter;
  tumour.verificationStatus = { coding: [{ system: 'http://terminology.hl7.org/CodeSystem/condition-ver-status', code: 'confirmed', display: 'Confirmed' }] };
  tumour.code = { coding: [{ system: `${CANON}/CodeSystem/crc-indicator-concept`, code: 'malignant-polyp-t1', display: 'Malignant polyp（含 T1 腺癌之息肉）' }], text: '惡性息肉（T1）' };
  tumour.evidence = [{ detail: [{ reference: 'DiagnosticReport/crc-polyp-pathology-report' }] }];
  const serialized = JSON.stringify([patient, organization, tumour]);
  const dangling = serialized.match(/"reference":"(?!Patient\/crc-patient-polyp|Organization\/crc-organization-synthetic|DiagnosticReport\/crc-polyp-pathology-report)[^"]*"/g);
  if (dangling) throw new Error(`獨立範例資源仍參照 Bundle 內的資源：${dangling.join('、')}`);
  return [patient, organization, tumour];
}

// 指向申報醫院的參照一律帶出醫院名稱（display），資料裡看到代碼或參照時就知道是哪一家。
function addOrganizationDisplay(node) {
  if (Array.isArray(node)) { node.forEach(addOrganizationDisplay); return; }
  if (!node || typeof node !== 'object') return;
  if (typeof node.reference === 'string' && /(^|\/)Organization\//.test(node.reference)) node.display = HOSPITAL_NAME;
  Object.values(node).forEach(addOrganizationDisplay);
}

function write(file, resource) {
  addOrganizationDisplay(resource);
  const text = `${JSON.stringify(resource, null, 2)}\n`;
  // 底稿的病人識別值、機構名稱與機構網域不得留在輸出。
  const leaked = BASE_LEAK_PATTERNS.filter(pattern => pattern.test(text));
  if (leaked.length > 0) throw new Error(`${file} 仍含有底稿的字串：${leaked.join('、')}`);
  fs.writeFileSync(file, text);
}

function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });
  for (const spec of CASES) {
    const bundle = buildExample(spec);
    const file = path.join(OUT_DIR, `Bundle-${spec.id}.json`);
    write(file, bundle);
    process.stdout.write(`${path.relative(ROOT, file)}：${bundle.entry.length} 個資源\n`);
    if (spec.standalone) {
      for (const resource of standaloneResources(bundle, spec.standalone)) {
        const standaloneFile = path.join(OUT_DIR, `${resource.resourceType}-${resource.id}.json`);
        write(standaloneFile, resource);
        process.stdout.write(`${path.relative(ROOT, standaloneFile)}\n`);
      }
    }
  }
}

main();
