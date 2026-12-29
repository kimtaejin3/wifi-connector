const assert = require('node:assert/strict');
const check = require('../web/api/ad-region');

function request(country, method = 'GET') {
  const headers = {};
  const res = { setHeader: (key, value) => { headers[key] = value; }, end() {} };
  check({method, headers: {'x-vercel-ip-country': country}}, res);
  assert.match(headers['Cache-Control'], /no-store/);
  return [res.statusCode, headers['X-Ad-Region']];
}

const blocked = 'AT BE BG HR CY CZ DK EE FI FR DE GR HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE IS LI NO GB CH';
for (const code of [...blocked.split(' '), 'UK', 'ZZ', 'fr', undefined, '', 'KR,GB']) {
  assert.deepEqual(request(code), [403, undefined]);
}
for (const code of ['KR', 'JP', 'US']) assert.deepEqual(request(code), [204, 'allowed']);
assert.deepEqual(request('KR', 'POST'), [403, undefined]);
