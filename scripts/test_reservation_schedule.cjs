const assert = require('node:assert/strict');
const { reservationSchedule } = require('../core/reservation-schedule.cjs');

const evening = Date.parse('2026-12-18T10:05:00Z');
for (const timestamp of [evening, String(evening / 1000)]) {
  assert.equal(reservationSchedule(timestamp), '12月18日 18:05 上线');
}
assert.equal(reservationSchedule('2026-12-18'), '12月18日上线');
assert.equal(reservationSchedule(Date.parse('2026-12-17T16:00:00Z')), '12月18日上线');
assert.equal(reservationSchedule('2026-12-18 00:00'), '12月18日 00:00 上线');
assert.equal(reservationSchedule('2026-12-18', evening), '12月18日 18:05 上线');
assert.equal(reservationSchedule('2026-12-19', evening), '12月19日上线');
assert.equal(reservationSchedule('0', evening), '12月18日 18:05 上线');
assert.equal(reservationSchedule('2026-12-31T17:09:00Z'), '1月1日 01:09 上线');
for (const absent of [null, '', 0, 'unknown', '2026-02-30', '2026-12-18 25:00']) {
  assert.equal(reservationSchedule(absent), undefined);
}
