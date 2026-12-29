// Vercel이 요청 IP로 판정한 ISO 3166-1 국가만 사용한다. 함수에서 요청 내역은 저장하지 않는다.
// EEA 30개국, 영국, 스위스와 관련 특별 지역을 뺀 허용 목록. 미지정·알 수 없는 코드는 거부한다.
const allowed = new Set(`
AD AE AF AG AI AL AM AO AQ AR AS AU AW AZ BA BB BD BF BH BI BJ BL BM BN BO BQ BR BS
BT BV BW BY BZ CA CC CD CF CG CI CK CL CM CN CO CR CU CV CW CX DJ DM DO DZ EC EG EH
ER ET FJ FK FM FO GA GD GE GH GL GM GN GQ GS GT GU GW GY HK HM HN HT ID IL IN IO IQ
IR JM JO JP KE KG KH KI KM KN KP KR KW KY KZ LA LB LC LK LR LS LY MA MC MD ME MG MH
MK ML MM MN MO MP MR MS MU MV MW MX MY MZ NA NC NE NF NG NI NP NR NU NZ OM PA PE PF
PG PH PK PM PN PR PS PW PY QA RS RU RW SA SB SC SD SG SH SL SM SN SO SR SS ST SV SX
SY SZ TC TD TF TG TH TJ TK TL TM TN TO TR TT TV TW TZ UA UG UM US UY UZ VA VC VE VG
VI VN VU WF WS YE ZA ZM ZW
`.trim().split(/\s+/));

module.exports = (req, res) => {
  res.setHeader('Cache-Control', 'private, no-store');
  if (req.method !== 'GET' || !allowed.has(req.headers['x-vercel-ip-country'])) {
    res.statusCode = 403;
  } else {
    res.statusCode = 204;
    res.setHeader('X-Ad-Region', 'allowed');
  }
  res.end();
};
