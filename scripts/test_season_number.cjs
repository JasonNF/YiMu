const assert = require('node:assert/strict');
const { seasonNumber, assignSeasons } = require('../core/season-number.cjs');

for (const [title, album, expected] of [
  ['绝地生还', '绝地生还', 1],
  ['绝地生还第二季', '绝地生还', 2],
  ['极品皇太子第2季', '极品皇太子', 2],
  ['十八岁太奶奶驾到，重整家族荣耀第五部', '十八岁太奶奶驾到，重整家族荣耀', 5],
  ['少夫人来自东北3', '少夫人来自东北', 3],
  ['胭脂刃2之宫锁未央', '胭脂刃', 2],
  ['贴地武夫，谁教他练剑起飞的！第一季', '贴地武夫，谁教他练剑起飞的！', 1],
  ['某剧第十二季', '某剧', 12],
  ['某剧第二十季', '某剧', 20],
  ['山河烬：将女为凰', '山河烬', 0],
  ['少夫人来自东北3', '', 3],
  ['绝地生还第三季', '', 3],
  ['重生1998', '', 0],
  ['重生1998', '重生', 0],
  ['绝地生还', '', 0],
]) assert.equal(seasonNumber(title, album), expected, `${title} / ${album}`);

const row = (id, title, plays = 0, index = 0) => ({ id, title, plays, index });
const numbered = (rows, album, keep) => assignSeasons(rows, album, keep).map(s => `${s.season}:${s.row.id}`);

assert.deepEqual(numbered([row('30', '少夫人来自东北3'), row('10', '少夫人来自东北'), row('20', '少夫人来自东北2')], '少夫人来自东北'),
  ['1:10', '2:20', '3:30']);
// 同一季重传过：留播放多的；正在看的是旧版本就留它，选季条才对得上当前这一季
const reuploaded = [row('10', '绝地生还', 5), row('11', '绝地生还', 900), row('20', '绝地生还第二季', 1)];
assert.deepEqual(numbered(reuploaded, '绝地生还'), ['1:11', '2:20']);
assert.deepEqual(numbered(reuploaded, '绝地生还', '10'), ['1:10', '2:20']);
assert.deepEqual(numbered([...reuploaded].reverse(), '绝地生还', '10'), ['1:10', '2:20']);
// 只有副标题：按上线先后（编号小的先上线）排；编号位数不同也按数值比
assert.deepEqual(numbered([row('7541292868422339646', '山河烬：将女归途'), row('7517571802709625881', '山河烬：将女为凰')], '山河烬'),
  ['1:7517571802709625881', '2:7541292868422339646']);
assert.deepEqual(numbered([row('100', '某剧：下'), row('99', '某剧：上'), row('5', '某剧第二季')], '某剧'), ['1:99', '2:5', '3:100']);
// 服务端给了季号就用服务端的
assert.deepEqual(numbered([row('1', '某剧', 0, 4)], '某剧'), ['4:1']);
