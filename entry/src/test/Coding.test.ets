import { describe, it, expect } from '@ohos/hypium';
import { utf8Encode, utf8Decode, b64encode, b64decode, stripNonB64, parseJsonKeepBigIds } from 'common';

export default function codingTest() {
  describe('CodingTest', () => {
    it('utf8_roundtrip_chinese', 0, () => {
      const s = '测试订阅站┃不卡';
      expect(utf8Decode(utf8Encode(s))).assertEqual(s);
    });
    it('b64_roundtrip', 0, () => {
      const bytes = utf8Encode('{"sites":[]}');
      const enc = b64encode(bytes);
      expect(enc).assertEqual('eyJzaXRlcyI6W119');
      const dec = b64decode(enc);
      expect(utf8Decode(dec)).assertEqual('{"sites":[]}');
    });
    it('b64decode_tolerant', 0, () => {
      const dec = b64decode('eyJza\r\nXRlc\nyI 6W119');
      expect(utf8Decode(dec)).assertEqual('{"sites":[]}');
    });
    it('b64decode_salt_padding', 0, () => {
      // 盐为纯非字母表字符会被剔除；合法字母表字符组成的盐由 ConfigDecoder 的偏移探测处理，不在此测；另验证无 padding 也可解
      const dec = b64decode(stripNonB64('!!**盐**!!') + 'eyJzaXRlcyI6W119');
      expect(utf8Decode(dec)).assertEqual('{"sites":[]}');
    });
    it('stripNonB64', 0, () => {
      expect(stripNonB64('ab\r\nc\n d*e=')).assertEqual('abcde=');
    });
    it('parse_json_keep_big_ids', 0, () => {
      // 雪花 id 超出安全整数：转成字符串保真；小整数/小数/科学计数/字符串内的数字不动
      const obj: Record<string, Object> = parseJsonKeepBigIds(
        '{"vod_id":641202725693948348,"n":123,"f":1.5,"e":1e16,"neg":-641202725693948348,' +
        '"s":"id=641202725693948348","esc":"a\\"641202725693948348","a":[641202725693948348]}');
      expect(obj['vod_id']).assertEqual('641202725693948348');
      expect(obj['neg']).assertEqual('-641202725693948348');
      const arr: Object[] = obj['a'] as Object[];
      expect(arr[0]).assertEqual('641202725693948348');
      expect(obj['n']).assertEqual(123);
      expect(obj['f']).assertEqual(1.5);
      expect(obj['e']).assertEqual(1e16);
      expect(obj['s']).assertEqual('id=641202725693948348');
      expect(obj['esc']).assertEqual('a"641202725693948348');
    });
  });
}
