// 系列剧分季。已上线的各季详情里没有 season_index（只有未上线的那季才带），季号要从剧名里认：
// 「绝地生还」「绝地生还第二季」「极品皇太子第2季」「十八岁太奶奶…第三部」「少夫人来自东北3」「胭脂刃2之宫锁未央」。
const DIGITS = '一二三四五六七八九';

function chineseNumber(text) {
  if (/^\d+$/.test(text)) return Number(text);
  const match = /^([一二两三四五六七八九])?(十)?([一二三四五六七八九])?$/.exec(text);
  if (!match || !match[0]) return 0;
  const digit = c => (c === '两' ? 2 : DIGITS.indexOf(c) + 1);
  const [, high, ten, low] = match;
  if (!ten) return high && !low ? digit(high) : 0;
  return (high ? digit(high) : 1) * 10 + (low ? digit(low) : 0);
}

/** 剧名里的季号；认不出回 0。album 是系列名：剧名就是系列名本身算第 1 季 */
function seasonNumber(title, album = '') {
  const name = String(title ?? '').trim(), series = String(album ?? '').trim();
  const inSeries = Boolean(series) && name.startsWith(series);
  const rest = inSeries ? name.slice(series.length).replace(/^[\s:：·\-—]+/, '') : name;
  const marked = /第(\d{1,2}|[一二两三四五六七八九十]{1,3})[季部]/.exec(rest);
  if (marked) return chineseNumber(marked[1]);
  if (inSeries) {
    if (!rest) return 1;
    const leading = /^([1-9]\d?)(?!\d)/.exec(rest);
    return leading ? Number(leading[1]) : 0;
  }
  const trailing = /(?<!\d)([2-9])$/.exec(name);
  return trailing ? Number(trailing[1]) : 0;
}

const olderFirst = (a, b) => a.id.length - b.id.length || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0);

/**
 * 给一个系列里已上线的各部排季号。rows: [{ id, title, index（服务端季号，没有为 0）, plays }]。
 * 同一季有多条（重传的旧版本）留正在看的那条（keep），不然留播放多的；
 * 认不出季号的（「山河烬：将女为凰 / 将女归途」这种只有副标题的）按上线先后补进空着的季号。
 */
function assignSeasons(rows, album = '', keep = '') {
  const bySeason = new Map(), unknown = [];
  for (const row of rows) {
    const number = Number(row.index) || seasonNumber(row.title, album);
    if (!number) { unknown.push(row); continue; }
    const current = bySeason.get(number);
    if (!current || row.id === keep || (current.id !== keep && row.plays > current.plays)) bySeason.set(number, row);
  }
  let next = 1;
  for (const row of unknown.sort(olderFirst)) {
    while (bySeason.has(next)) next++;
    bySeason.set(next, row);
  }
  return [...bySeason.entries()].sort((a, b) => a[0] - b[0]).map(([season, row]) => ({ season, row }));
}

module.exports = { seasonNumber, assignSeasons };
