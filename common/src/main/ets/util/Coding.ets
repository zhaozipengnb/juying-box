/**
 * 纯编码工具：UTF-8 与 Base64（M1 Task 3）
 * 纯逻辑实现，零 @ohos/@kit 依赖，可在 host 本地单测。
 * 函数签名与 M1 计划 Interfaces 块一字不差，供 ConfigDecoder 解码链依赖。
 */

const B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

export function utf8Encode(s: string): Uint8Array {
  const out: number[] = [];
  for (let i = 0; i < s.length; i++) {
    let cp = s.charCodeAt(i);
    if (cp >= 0xd800 && cp <= 0xdbff && i + 1 < s.length) { // 代理对
      const lo = s.charCodeAt(i + 1);
      if (lo >= 0xdc00 && lo <= 0xdfff) { cp = 0x10000 + ((cp - 0xd800) << 10) + (lo - 0xdc00); i++; }
    }
    if (cp < 0x80) { out.push(cp); }
    else if (cp < 0x800) { out.push(0xc0 | (cp >> 6), 0x80 | (cp & 0x3f)); }
    else if (cp < 0x10000) { out.push(0xe0 | (cp >> 12), 0x80 | ((cp >> 6) & 0x3f), 0x80 | (cp & 0x3f)); }
    else { out.push(0xf0 | (cp >> 18), 0x80 | ((cp >> 12) & 0x3f), 0x80 | ((cp >> 6) & 0x3f), 0x80 | (cp & 0x3f)); }
  }
  return new Uint8Array(out);
}

export function utf8Decode(b: Uint8Array): string {
  let out = '';
  let i = 0;
  while (i < b.length) {
    const b0 = b[i];
    let cp = b0;
    if (b0 >= 0xf0) { cp = ((b0 & 0x07) << 18) | ((b[i + 1] & 0x3f) << 12) | ((b[i + 2] & 0x3f) << 6) | (b[i + 3] & 0x3f); i += 4; }
    else if (b0 >= 0xe0) { cp = ((b0 & 0x0f) << 12) | ((b[i + 1] & 0x3f) << 6) | (b[i + 2] & 0x3f); i += 3; }
    else if (b0 >= 0xc0) { cp = ((b0 & 0x1f) << 6) | (b[i + 1] & 0x3f); i += 2; }
    else { i += 1; }
    if (cp >= 0x10000) {
      cp -= 0x10000;
      out += String.fromCharCode(0xd800 + (cp >> 10), 0xdc00 + (cp & 0x3ff));
    } else { out += String.fromCharCode(cp); }
  }
  return out;
}

export function stripNonB64(s: string): string {
  let out = '';
  for (const ch of s) { if (B64.indexOf(ch) >= 0 || ch === '=') { out += ch; } }
  return out;
}

export function b64encode(b: Uint8Array): string {
  let out = '';
  for (let i = 0; i < b.length; i += 3) {
    const b0 = b[i];
    const b1 = i + 1 < b.length ? b[i + 1] : 0;
    const b2 = i + 2 < b.length ? b[i + 2] : 0;
    out += B64.charAt(b0 >> 2);
    out += B64.charAt(((b0 & 0x03) << 4) | (b1 >> 4));
    out += i + 1 < b.length ? B64.charAt(((b1 & 0x0f) << 2) | (b2 >> 6)) : '=';
    out += i + 2 < b.length ? B64.charAt(b2 & 0x3f) : '=';
  }
  return out;
}

export function b64decode(s: string): Uint8Array {
  const clean = stripNonB64(s).replace(/=+$/, '');
  const out: number[] = [];
  let acc = 0;
  let bits = 0;
  for (const ch of clean) {
    const v = B64.indexOf(ch);
    if (v < 0) { continue; }
    acc = (acc << 6) | v;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      out.push((acc >> bits) & 0xff);
    }
  }
  return new Uint8Array(out);
}

// 安全整数上限的位数（2^53 ≈ 9.007e15，16 位起可能丢精度）
const BIG_ID_DIGITS = 16;

// JSON 解析（保住超大整数 id）：部分 CMS 用雪花 id（如 641202725693948348），超出 JS 安全整数，
// JSON.parse 会把它读成丢精度的浮点数，拼进详情请求后查不到数据（表现为"详情为空"）。
// 解析前做一次字符串扫描：把字符串外连续 16 位以上的整数字面量加引号转成字符串，其余原样交给 JSON.parse。
export function parseJsonKeepBigIds(text: string): Record<string, Object> {
  const n = text.length;
  const parts: string[] = [];
  let segStart = 0;   // 当前未复制的片段起点（只在改写处切段，避免逐字符拼接）
  let inStr = false;
  let i = 0;
  while (i < n) {
    const c = text.charCodeAt(i);
    if (inStr) {
      if (c === 92) { i += 2; continue; }   // 反斜杠转义对整体跳过（\" 不能当串结束）
      if (c === 34) { inStr = false; }
      i++;
      continue;
    }
    if (c === 34) { inStr = true; i++; continue; }
    // 字符串外的数字只可能是字面量；负号仅作数字的一部分处理
    if ((c >= 48 && c <= 57) || c === 45) {
      let j = i;
      if (text.charCodeAt(j) === 45) { j++; }
      let digits = 0;
      while (j < n) {
        const d = text.charCodeAt(j);
        if (d < 48 || d > 57) { break; }
        digits++;
        j++;
      }
      // 其后紧跟 . e E 的是小数/科学计数，保持原样
      const nx = j < n ? text.charCodeAt(j) : 0;
      if (digits >= BIG_ID_DIGITS && nx !== 46 && nx !== 101 && nx !== 69) {
        parts.push(text.substring(segStart, i));
        parts.push('"');
        parts.push(text.substring(i, j));
        parts.push('"');
        segStart = j;
      }
      i = j;
      continue;
    }
    i++;
  }
  if (parts.length === 0) { return JSON.parse(text) as Record<string, Object>; }
  parts.push(text.substring(segStart));
  return JSON.parse(parts.join('')) as Record<string, Object>;
}
