// 兩組測試：
//
// 1. IG 範例個案（ig/input/examples/Bundle-crc-case-*.json）的指標結果。這些 Bundle 由
//    ig/tools/examples/build-examples.js 產生，是完整的 TWCR_LF 文件 Bundle，與 crc-qi.test.js 用的
//    精簡個案不同，所以另外驗證一次，確認範例實際落在頁面所寫的群體內。
// 2. 指標 1 輔助函式 "Registry Candidate Malignant Polyps"（從癌登欄位找可能符合分母的個案）。
//
// 預期結果依指標原文與代碼表手寫，不是從 CQL 的輸出抄回來。
'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { buildPatientBundle } = require('../lib/case-builder');

const EXAMPLES = path.resolve(__dirname, '../../../input/examples');

const POPULATIONS = {
  IP: 'Initial Population',
  D1: 'Denominator 1', X1: 'Denominator 1 Exclusion', N1: 'Numerator 1',
  D2: 'Denominator 2', X2: 'Denominator 2 Exclusion', N2: 'Numerator 2',
  D3: 'Denominator 3', X3: 'Denominator 3 Exclusion', N3: 'Numerator 3',
  RC: 'Registry Candidate Malignant Polyps'
};

function expectedFor(memberships) {
  const expected = Object.fromEntries(Object.values(POPULATIONS).map(name => [name, []]));
  for (const [id, membership] of Object.entries(memberships)) {
    for (const key of membership.split(/\s+/).filter(Boolean)) {
      if (!POPULATIONS[key]) throw new Error(`不認得的群體代號 ${key}`);
      expected[POPULATIONS[key]].push(id);
    }
  }
  for (const name of Object.keys(expected)) expected[name].sort();
  return expected;
}

function example(id, title, membership) {
  const file = path.join(EXAMPLES, `Bundle-${id}.json`);
  if (!fs.existsSync(file)) throw new Error(`找不到 ${file}，請先執行 node ig/tools/examples/build-examples.js`);
  return { id, title, bundle: JSON.parse(fs.readFileSync(file, 'utf8')), expected: expectedFor({ [id]: membership }) };
}

// 一個會被收錄的乙狀結腸 T1 個案，各測試只改要測的欄位。
const POLYP = {
  '2.3': '1', '2.3.1': '1', '2.3.2': '1',
  '2.5': '20250301', '2.6': 'C187', '2.8': '8140', '2.9': '3', '2.12': '20250301',
  '3.7': '1', '3.10': '1', '3.13': '1',
  '4.1': '20250301', '4.1.4': '27'
};

function candidate(id, title, overrides, membership) {
  const fields = { ...POLYP, ...overrides };
  for (const key of Object.keys(fields)) if (fields[key] === null) delete fields[key];
  return {
    id, title,
    bundle: buildPatientBundle({
      patient: { id: `pat-${id}`, vitalStatus: '1', lastContactOrDeath: '20251201' },
      cases: [{ id, fields }]
    }),
    expected: expectedFor({ [id]: membership })
  };
}

const cases = [
  // 2.6 = C187、4.1.4 = 30、3.13 = 3B、2.14 = 15。
  example('crc-case-colon-iii-15-nodes', '個案 A：指標 2 分母與分子', 'IP D2 N2'),
  // 2.6 = C182、4.1.4 = 40、3.13 = 2A、2.14 = 08 不在 12~90。
  example('crc-case-colon-ii-8-nodes', '個案 B：指標 2 分母，未達分子', 'IP D2'),
  // 2.6 = C209、2.3 = 1、3.7 = 2A、4.1 減 2.12 = 28 天。
  example('crc-case-rectum-ii-28-days', '個案 C：指標 3 分母與分子', 'IP D3 N3'),
  // 2.6 = C209、2.3 = 1、3.7 = 3B、4.1 減 2.12 = 60 天。
  example('crc-case-rectum-iii-60-days', '個案 D：指標 3 分母，未達分子', 'IP D3'),
  // 4.1.4 = 27 小於 30，不在指標 2 分母。Bundle 內沒有指標 1 的臨床事實，所以不在指標 1 分母。
  // 3.10 = 1、4.1.5 = 2（顯微鏡下有殘存的侵襲性癌細胞），癌登欄位顯示可能符合指標 1 分母。
  example('crc-case-polyp-t1', '個案 E：收錄，癌登欄位顯示可能是指標 1 的對象', 'IP RC'),
  // 2.3 = 3，不是 class 1、2。
  example('crc-case-class-3', '個案 F：個案分類 3，不收錄', ''),

  candidate('rc-b-margin-1', '3.10 = 1、4.1.5 = 1：條件 B', { '4.1.5': '1' }, 'IP RC'),
  candidate('rc-b-margin-b', '4.1.5 = B（手術紀錄及病理報告皆有殘存侵襲性癌細胞）', { '4.1.5': 'B' }, 'IP RC'),
  candidate('rc-b-margin-0', '4.1.5 = 0（無殘存癌細胞）：不是條件 B', { '4.1.5': '0' }, 'IP'),
  candidate('rc-b-margin-5', '4.1.5 = 5（very close）：原文是「呈陽性」，不算', { '4.1.5': '5' }, 'IP'),
  candidate('rc-c-lvi-1', '2.13.2 = 1：條件 C', { '2.13.2': '1' }, 'IP RC'),
  candidate('rc-c-lvi-0', '2.13.2 = 0：不是條件 C', { '2.13.2': '0' }, 'IP'),
  candidate('rc-d-grade-3', '2.10.2 = 3：條件 D', { '2.10.2': '3' }, 'IP RC'),
  candidate('rc-d-grade-c', '2.10.2 = C（Poorly differentiated）：條件 D', { '2.10.2': 'C' }, 'IP RC'),
  candidate('rc-d-grade-2', '2.10.2 = 2：不是條件 D', { '2.10.2': '2' }, 'IP'),
  candidate('rc-t1a', '3.10 = 1A 也是 T1', { '3.10': '1A', '4.1.5': '1' }, 'IP RC'),
  candidate('rc-tis', '3.10 = IS（Tis）不算惡性息肉', { '3.10': 'IS', '4.1.5': '1' }, 'IP'),
  candidate('rc-t2', '3.10 = 2 不是 T1', { '3.10': '2', '4.1.5': '1' }, 'IP'),
  candidate('rc-no-pt', '沒有申報 3.10', { '3.10': null, '4.1.5': '1' }, 'IP'),
  candidate('rc-class-3', '個案分類 3 不收錄，也不列為候選', { '2.3': '3', '4.1.5': '1' }, '')
];

const valueSets = JSON.parse(fs.readFileSync(path.resolve(__dirname, '../../../../tests/fixtures/cql/value-sets.json'), 'utf8'));

module.exports = { library: 'ColorectalCancerCoreIndicators', valueSets, cases };
