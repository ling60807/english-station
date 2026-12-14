/* 英语跃迁站 · Service Worker
   策略：
   - 框架核心（HTML/JS/CSS/图标/数据）：install 时预缓存，离线秒开
   - 媒体（视频/音频/PDF）：按需缓存，用户点「⬇离线」才存
   - 导航请求：网络优先，失败回退缓存
*/
const CORE = 'eng-station-core-v1';
const MEDIA = 'eng-station-media-v1';

// 安装：缓存核心框架
self.addEventListener('install', e => {
  e.waitUntil(
    caches.open(CORE).then(c => c.addAll([
      './index.html',
      './data.json',
      './manifest.webmanifest',
      './icons/icon-192.png',
      './icons/icon-512.png'
    ])).then(() => self.skipWaiting())
  );
});

// 激活：清理旧版本缓存
self.addEventListener('activate', e => {
  e.waitUntil(
    caches.keys().then(keys => Promise.all(
      keys.filter(k => k.startsWith('eng-station-') && k !== CORE && k !== MEDIA)
          .map(k => caches.delete(k))
    )).then(() => self.clients.claim())
  );
});

// 请求拦截
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);

  // 只处理同源
  if (url.origin !== self.location.origin) return;

  // 媒体文件：缓存优先（有缓存就用，没有走网络）
  // 注意：iOS Safari 与 <video>/<audio> 会发 Range 请求，而缓存里存的是完整 200 响应。
  // 用不带 Range 的 Request 再匹配一次，避免离线时命中失败导致播不了。
  if (/\.(mp4|mp3|pdf)$/i.test(url.pathname)) {
    e.respondWith(
      caches.match(req).then(hit => {
        if (hit) return hit;
        return caches.match(new Request(url.href)).then(h2 => h2 || fetch(req));
      })
    );
    return;
  }

  // 框架文件：网络优先，失败回退缓存（保证更新及时）
  e.respondWith(
    fetch(req).then(res => {
      if (res && res.status === 200) {
        const copy = res.clone();
        caches.open(CORE).then(c => c.put(req, copy));
      }
      return res;
    }).catch(() => caches.match(req).then(hit => hit || caches.match('./index.html')))
  );
});

// 接收页面消息：缓存/删除单个媒体
self.addEventListener('message', e => {
  const {type, url, done} = e.data || {};
  if (type === 'CACHE_MEDIA') {
    caches.open(MEDIA).then(c => c.add(url))
      .then(() => self.clients.matchAll())
      .then(clients => clients.forEach(cl => cl.postMessage({type:'CACHED', url})))
      .catch(err => self.clients.matchAll().then(clients =>
        clients.forEach(cl => cl.postMessage({type:'CACHE_FAIL', url, err:String(err)}))));
  }
  if (type === 'DELETE_MEDIA') {
    caches.open(MEDIA).then(c => c.delete(url))
      .then(() => self.clients.matchAll())
      .then(clients => clients.forEach(cl => cl.postMessage({type:'DELETED', url})));
  }
  if (type === 'CACHE_MEDIA_BATCH') {
    const urls = e.data.urls || [];
    caches.open(MEDIA).then(async c => {
      let ok=0, fail=0;
      for (const u of urls) {
        try { await c.add(u); ok++; }
        catch(err) { fail++; }
        // 每存一个就汇报进度，界面能显示「3/12」
        self.clients.matchAll().then(clients =>
          clients.forEach(cl => cl.postMessage({type:'BATCH_PROGRESS', ok, done:ok+fail, total:urls.length})));
      }
      return {ok, fail};
    }).then(r => self.clients.matchAll().then(clients =>
      clients.forEach(cl => cl.postMessage({type:'BATCH_DONE', ok:r.ok, fail:r.fail, total:urls.length}))));
  }
  if (type === 'CLEAR_ALL_MEDIA') {
    caches.delete(MEDIA).then(() => self.clients.matchAll())
      .then(clients => clients.forEach(cl => cl.postMessage({type:'CLEARED'})));
  }
});
