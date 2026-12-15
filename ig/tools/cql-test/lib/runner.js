// 以 cql-execution 執行 ELM，逐一比對測試個案的預期值。
//
// 用法：node lib/runner.js <elm 目錄> <測試檔>...
//
// 測試檔是 CommonJS 模組，匯出：
//   {
//     library: 'TWCRLFCommonTests',          // 要執行的 library 名稱（ELM 檔名去掉 .json）
//     cases: [{
//       id: 'date-leap-day',                 // 測試個案代號，必須唯一
//       title: '...',                        // 說明（選填）
//       bundle: { resourceType: 'Bundle' },  // 一位病人的全部資源，必須恰有一個 Patient
//       measurementPeriod: ['2025-01-01', '2025-12-31'],  // 選填，預設見 DEFAULT_PERIOD
//       parameters: { },                     // 選填，其他 CQL 參數
//       expected: { 'Define 名稱': 預期值 }   // 至少一項
//     }]
//   }
//
// 結果的正規化：FHIR 資源變成 id，資源清單依 id 排序，Date／DateTime 變成字串，
// Tuple 變成物件，其他清單保留順序。
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const cql = require('cql-execution');
const cqlfhir = require('cql-exec-fhir');

const DEFAULT_PERIOD = ['2025-01-01', '2025-12-31'];
const TIMEZONE_OFFSET = 8; // 臺灣時間

function readJson(file) {
  return JSON.parse(fs.readFileSync(file, 'utf8'));
}

function loadRepository(elmDir) {
  const libraries = {};
  for (const file of fs.readdirSync(elmDir).filter(name => name.endsWith('.json')).sort()) {
    libraries[path.basename(file, '.json')] = readJson(path.join(elmDir, file));
  }
  assert.ok(Object.keys(libraries).length > 0, `${elmDir} 內沒有 ELM`);
  return { libraries, repository: new cql.Repository(libraries) };
}

function measurementPeriod([start, end]) {
  const [sy, sm, sd] = start.split('-').map(Number);
  const [ey, em, ed] = end.split('-').map(Number);
  return new cql.Interval(
    new cql.DateTime(sy, sm, sd, 0, 0, 0, 0, TIMEZONE_OFFSET),
    new cql.DateTime(ey, em, ed, 23, 59, 59, 999, TIMEZONE_OFFSET),
    true, true);
}

function resourceId(value) {
  if (value && typeof value === 'object' && typeof value.getTypeInfo === 'function' && value._json && value._json.resourceType) {
    return value._json.id;
  }
  return undefined;
}

function normalize(value) {
  if (value === null || value === undefined) return null;
  if (Array.isArray(value)) {
    const ids = value.map(resourceId);
    if (value.length > 0 && ids.every(id => typeof id === 'string')) return ids.sort();
    return value.map(normalize);
  }
  if (typeof value !== 'object') return value;
  const id = resourceId(value);
  if (id !== undefined) return id;
  if (value.isDate || value.isDateTime || value.isTime) return value.toString();
  if (value.isInterval) return { low: normalize(value.low), high: normalize(value.high) };
  if (typeof value.getTypeInfo === 'function' && 'value' in value) return normalize(value.value);
  const result = {};
  for (const [key, item] of Object.entries(value)) result[key] = normalize(item);
  return result;
}

function patientId(testCase) {
  const patients = testCase.bundle.entry.map(entry => entry.resource).filter(resource => resource.resourceType === 'Patient');
  assert.equal(patients.length, 1, `${testCase.id}: Bundle 必須恰有一個 Patient`);
  return patients[0].id;
}

async function runSuite(suite, file, loaded) {
  const elm = loaded.libraries[suite.library];
  assert.ok(elm, `${file}: 找不到 library ${suite.library} 的 ELM`);
  const library = new cql.Library(elm, loaded.repository);
  const defines = new Set(elm.library.statements.def.map(def => def.name));
  const codeService = new cql.CodeService(suite.valueSets || {});
  const failures = [];
  let assertions = 0;
  const seen = new Set();
  for (const testCase of suite.cases) {
    assert.ok(testCase.id && !seen.has(testCase.id), `${file}: 測試個案代號重複或空白：${testCase.id}`);
    seen.add(testCase.id);
    assert.ok(testCase.expected && Object.keys(testCase.expected).length > 0, `${testCase.id}: 沒有任何預期值`);
    const parameters = {
      'Measurement Period': measurementPeriod(testCase.measurementPeriod || DEFAULT_PERIOD),
      ...(testCase.parameters || {})
    };
    const executor = new cql.Executor(library, codeService, parameters);
    const id = patientId(testCase);
    // 與 TWCR_LF 原版的差別：一個測試個案只執行一次（executor.exec 一次算出全部 define），
    // 不是每個預期值各執行一次。本 IG 每個個案比對 13 個群體，逐一執行要多花十幾倍時間。
    // 整體執行出錯時退回逐一執行，才看得出是哪一個 define 出錯。
    let all = null;
    try {
      const source = cqlfhir.PatientSource.FHIRv401();
      source.loadBundles([testCase.bundle]);
      all = (await executor.exec(source)).patientResults[id];
    } catch (error) {
      all = null;
    }
    for (const [expression, expected] of Object.entries(testCase.expected)) {
      assertions += 1;
      if (!defines.has(expression)) {
        failures.push(`${testCase.id}: library ${suite.library} 沒有 define "${expression}"`);
        continue;
      }
      let actual;
      try {
        if (all) {
          actual = normalize(all[expression]);
        } else {
          const source = cqlfhir.PatientSource.FHIRv401();
          source.loadBundles([testCase.bundle]);
          const execution = await executor.exec_expression(expression, source);
          actual = normalize(execution.patientResults[id][expression]);
        }
      } catch (error) {
        failures.push(`${testCase.id}: "${expression}" 執行錯誤：${error.message}`);
        continue;
      }
      try {
        assert.deepEqual(actual, expected);
      } catch (error) {
        failures.push(`${testCase.id}: "${expression}"\n    預期 ${JSON.stringify(expected)}\n    實際 ${JSON.stringify(actual)}`);
      }
    }
  }
  return { cases: suite.cases.length, assertions, failures };
}

async function main() {
  const [elmDir, ...testFiles] = process.argv.slice(2);
  if (!elmDir || testFiles.length === 0) {
    throw new Error('用法：node lib/runner.js <elm 目錄> <測試檔>...');
  }
  const loaded = loadRepository(elmDir);
  let cases = 0, assertions = 0;
  const failures = [];
  for (const file of testFiles) {
    const suite = require(path.resolve(file));
    const result = await runSuite(suite, file, loaded);
    cases += result.cases;
    assertions += result.assertions;
    failures.push(...result.failures);
    process.stdout.write(`${path.basename(file)}: ${result.cases} 個測試個案，${result.assertions} 項比對，${result.failures.length} 項失敗\n`);
  }
  if (failures.length > 0) {
    process.stderr.write(`\n${failures.join('\n')}\n\n失敗 ${failures.length} 項（共 ${cases} 個測試個案、${assertions} 項比對）\n`);
    process.exitCode = 1;
    return;
  }
  process.stdout.write(`全部通過：${cases} 個測試個案、${assertions} 項比對\n`);
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
