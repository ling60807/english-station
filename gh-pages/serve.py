#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""英语跃迁站 · 离线随身版本地服务器

比 python -m http.server 多了 Range(206) 支持，
视频/音频可以正常拖动进度条、反复听某一句。
仅用 Python 标准库，不联网、不传数据。
"""
import os
import re
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer


class _LimitedReader:
    """只读指定字节数，配合 copyfile 实现 206 分段响应。"""
    def __init__(self, f, length):
        self.f = f
        self.left = length

    def read(self, n=-1):
        if self.left <= 0:
            return b''
        if n < 0 or n > self.left:
            n = self.left
        data = self.f.read(n)
        self.left -= len(data)
        return data

    def close(self):
        self.f.close()


class RangeHandler(SimpleHTTPRequestHandler):
    def send_head(self):
        path = self.translate_path(self.path)
        if os.path.isdir(path):
            return super().send_head()

        rng = self.headers.get('Range')
        if not rng:
            return super().send_head()
        m = re.match(r'bytes=(\d+)-(\d*)$', rng.strip())
        if not m:
            return super().send_head()

        try:
            f = open(path, 'rb')
        except OSError:
            return super().send_head()

        size = os.fstat(f.fileno()).st_size
        start = int(m.group(1))
        end = int(m.group(2)) if m.group(2) else size - 1
        end = min(end, size - 1)

        if start >= size or start > end:
            f.close()
            self.send_response(416)
            self.send_header('Content-Range', 'bytes */%d' % size)
            self.send_header('Accept-Ranges', 'bytes')
            self.end_headers()
            return None

        length = end - start + 1
        self.send_response(206)
        self.send_header('Content-Type', self.guess_type(path))
        self.send_header('Accept-Ranges', 'bytes')
        self.send_header('Content-Range', 'bytes %d-%d/%d' % (start, end, size))
        self.send_header('Content-Length', str(length))
        self.end_headers()
        f.seek(start)
        return _LimitedReader(f, length)


if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8123
    os.chdir(os.path.dirname(os.path.abspath(__file__)))
    print('英语跃迁站服务已启动: http://localhost:%d/index.html' % port)
    print('保持此窗口打开；关闭窗口即停止服务。')
    ThreadingHTTPServer(('0.0.0.0', port), RangeHandler).serve_forever()
