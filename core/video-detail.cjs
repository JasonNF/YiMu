// App 的剧集详情接口（video_detail）：全集列表、每集评论数、详情补充信息、选季都走它。
// 服务端按设备号分流：每次启动随机生成的设备号里有一部分固定回 110001「未知异常」
// （2026-12-10 实测 26 个号里 13 个；同一个号每次都失败，只跟 device_id 有关，换个号就好）。
// 碰到就换设备号再要，换到能用的这次启动里一直用它。
const { signedMetadataRequest, requestJson, renewMetadataDevice } = require('./upstream/app-source.js');

const API = '/novel/player/video_detail/v1/';
const REJECTED_DEVICE = 110001;
const ATTEMPTS = 6;
let generation = 0;

async function videoDetail(body, options = {}, signal) {
  let json;
  for (let attempt = 0; attempt < ATTEMPTS; attempt++) {
    const used = generation;
    const signed = signedMetadataRequest(API, {}, body);
    json = await requestJson(signed.url, { method: 'POST', headers: signed.headers, data: signed.body, ...options }, Date.now() + 10000, signal);
    if (Number(json?.Code ?? json?.code) !== REJECTED_DEVICE) break;
    // 同时发出去的几条（选季一次查好几部）会一起失败：只换一次号
    if (used === generation) { generation += 1; renewMetadataDevice(); }
  }
  return json;
}

module.exports = { videoDetail };
