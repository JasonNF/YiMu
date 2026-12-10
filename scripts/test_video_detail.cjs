const assert = require('node:assert/strict');

// 签名和网络换成假的：设备号是个计数器，bad 里的号固定回 110001
const source = require.resolve('../core/upstream/app-source.js');
let device = 0, bad = new Set(), requests = [];
let respond = url => (bad.has(url) ? { Code: 110001, Message: '未知异常' } : { code: 0, device: url });
require.cache[source] = { id: source, filename: source, loaded: true, exports: {
  signedMetadataRequest: () => ({ url: String(device), headers: {}, body: null }),
  requestJson: async url => { requests.push(url); return respond(url); },
  renewMetadataDevice: () => { device += 1; },
} };
const { videoDetail } = require('../core/video-detail.cjs');

(async () => {
  // 好的设备号：只要一次，不换号
  assert.deepEqual(await videoDetail({}), { code: 0, device: '0' });
  assert.deepEqual(requests, ['0']);

  // 连着两个号被拒：换到第三个，之后一直用它
  bad = new Set(['0', '1']); requests = [];
  assert.equal((await videoDetail({})).device, '2');
  assert.equal((await videoDetail({})).device, '2');
  assert.deepEqual(requests, ['0', '1', '2', '2']);

  // 选季同时查好几部，一起被拒：只换一次号
  bad = new Set(['2']); requests = [];
  const all = await Promise.all([1, 2, 3, 4, 5].map(() => videoDetail({})));
  assert.deepEqual(all.map(j => j.device), ['3', '3', '3', '3', '3']);
  assert.equal(device, 3);

  // 别的错误（下架 101001）不换号、不重试
  bad = new Set(); requests = [];
  respond = () => ({ code: 101001 });
  assert.deepEqual(await videoDetail({}), { code: 101001 });
  assert.deepEqual(requests, ['3']);

  // 一直被拒：试 6 次后把服务端的回应原样交回去
  respond = () => ({ Code: 110001 });
  requests = [];
  assert.deepEqual(await videoDetail({}), { Code: 110001 });
  assert.equal(requests.length, 6);
  console.log('ok');
})();
