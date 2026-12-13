import { describe, it, expect } from '@ohos/hypium';
import { FetchText, SiteConfig, XbpqDriver } from 'common';

// fixture：合成 mxone 模板（非真实站点数据）。规则残缺——只有 分类/分类url，没有数组/播放列表规则，
// 全靠引擎按模板候选现场验证。海报墙条目是 <a href title class="module-poster-item …">。
const SITE: SiteConfig = {
  key: 'mx', name: 'mxone站', type: 1, api: 'https://mx.demo.com/',
  searchable: 1, quickSearch: 1, filterable: 0, timeout: 10000, playerType: 0,
  jar: '', ext: '{"分类url":"https://mx.demo.com/show/{cateId}-{catePg}.html","分类":"电影$1#剧集$2"}', header: {}
};
const LIST_HTML: string = '<div class="module-items module-poster-items-base ">' +
  '<a href="/vod/detail/id/1.html" title="片甲" class="module-poster-item module-item">' +
  '<div class="module-item-cover"><div class="module-item-pic"><img data-original="https://p/a.jpg" alt="片甲"></div></div></a>' +
  '<a href="/vod/detail/id/2.html" title="片乙" class="module-poster-item module-item">' +
  '<div class="module-item-pic"><img data-original="https://p/b.jpg" alt="片乙"></div></a></div>';
const DETAIL_HTML: string = '<a href="/vod/detail/id/1.html" title="片甲"><img data-original="https://p/a.jpg"></a>' +
  '<div class="module-tab-item tab-item" data-dropdown-value="蓝光线路6"><span>蓝光线路6</span></div>' +
  '<div class="module-play-list"><div class="module-play-list-content module-play-list-base">' +
  '<a class="module-play-list-link" href="https://v.demo.com/1/index.m3u8" title="播放片甲第01集"><span>第01集</span></a>' +
  '<a class="module-play-list-link" href="https://v.demo.com/2/index.m3u8" title="播放片甲第02集"><span>第02集</span></a>' +
  '</div></div>';

const fetchText: FetchText = (url: string): Promise<string> => {
  return Promise.resolve(url.indexOf('/vod/detail/') >= 0 ? DETAIL_HTML : LIST_HTML);
};

export default function xbpqDriverTest() {
  describe('XbpqDriverTest', () => {
    it('list_without_array_rule_falls_back_to_anchor', 0, async () => {
      // module-item-pic 起切会把 href/title 切在外面，切得出切片却出不了条目；
      // 须继续换候选落到 <a class="module-poster-item"> 整段，而不是直接报「未找到列表结构」
      const drv = new XbpqDriver(SITE, fetchText);
      const home = await drv.getHomeContent();
      expect(home.categories.length).assertEqual(2);
      expect(home.items.length).assertEqual(2);
      expect(home.items[0].name).assertEqual('片甲');
      expect(home.items[0].vodId).assertEqual('https://mx.demo.com/vod/detail/id/1.html');
      expect(home.items[1].pic).assertEqual('https://p/b.jpg');
    });

    it('detail_mxone_play_list_and_line_name', 0, async () => {
      const drv = new XbpqDriver(SITE, fetchText);
      const d = await drv.detailContent(['https://mx.demo.com/vod/detail/id/1.html']);
      expect(d.lines.length).assertEqual(1);
      expect(d.lines[0].from).assertEqual('蓝光线路6');
      expect(d.lines[0].episodes.length).assertEqual(2);
      expect(d.lines[0].episodes[0].name).assertEqual('第01集');
      expect(d.lines[0].episodes[1].url).assertEqual('https://v.demo.com/2/index.m3u8');
    });
  });
}
