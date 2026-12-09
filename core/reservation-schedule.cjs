// 红果按北京时间发布排期。纯日期不能随设备时区换算到前一天。
function scheduleParts(value) {
  const raw = String(value ?? '').trim();
  let date, showTime;
  if (/^\d{10}$|^\d{13}$/.test(raw)) {
    const epoch = Number(raw) * (raw.length === 10 ? 1000 : 1);
    if (!epoch) return null;
    date = new Date(epoch + 8 * 3600_000);
    // 数字时间戳没有精度标记，北京时间零点可能只是日期的占位值。
    showTime = date.getUTCHours() !== 0 || date.getUTCMinutes() !== 0;
  } else {
    const match = /^(\d{4}-\d{2}-\d{2})(?:[ T]((?:[01]\d|2[0-3]):[0-5]\d)(:[0-5]\d(?:\.\d+)?)?(Z|[+-]\d{2}:\d{2})?)?$/.exec(raw);
    if (!match) return null;
    const [, day, clock, seconds, zone] = match;
    const calendar = new Date(day + 'T00:00:00Z');
    if (!Number.isFinite(calendar.getTime()) || calendar.toISOString().slice(0, 10) !== day) return null;
    date = clock ? new Date(Date.parse(day + 'T' + clock + (seconds || ':00') + (zone || '+08:00')) + 8 * 3600_000) : calendar;
    if (!Number.isFinite(date.getTime())) return null;
    showTime = Boolean(clock);
  }
  const iso = date.toISOString();
  return { day: iso.slice(0, 10), clock: showTime ? iso.slice(11, 16) : '' };
}

function reservationSchedule(expected, scheduled) {
  const first = scheduleParts(expected);
  const second = scheduleParts(scheduled);
  let value = first ?? second;
  if (first && !first.clock && second?.day === first.day && second.clock) value = second;
  if (!value) return undefined;
  const [, month, day] = value.day.split('-');
  return Number(month) + '月' + Number(day) + '日' + (value.clock ? ' ' + value.clock + ' ' : '') + '上线';
}

module.exports = { reservationSchedule };
