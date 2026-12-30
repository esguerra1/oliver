"""Relevo MQTT 3.1.1 mínimo sobre WebSocket para las pruebas (solo QoS 0).   python3 tests/mqtt_stub.py [puerto]"""
import base64
import hashlib
import socketserver
import struct
import sys
import threading

clients, lock = {}, threading.Lock()


class Peer(socketserver.BaseRequestHandler):
    def exact(self, n):
        data = b''
        while len(data) < n:
            part = self.request.recv(n - len(data))
            if not part:
                raise ConnectionError
            data += part
        return data

    def frame(self):
        a, b = self.exact(2)
        n = b & 127
        n = struct.unpack('>H', self.exact(2))[0] if n == 126 else struct.unpack('>Q', self.exact(8))[0] if n == 127 else n
        mask = self.exact(4) if b & 128 else b'\0' * 4
        return a & 15, bytes(v ^ mask[i % 4] for i, v in enumerate(self.exact(n)))

    def push(self, data):
        n = len(data)
        with self.guard:
            self.request.sendall(b'\x82' + (bytes([n]) if n < 126 else b'\x7e' + struct.pack('>H', n)) + data)

    def handle(self):
        head = b''
        while b'\r\n\r\n' not in head:
            head += self.request.recv(4096)
        key = next(line.split(b': ')[1] for line in head.split(b'\r\n') if line.lower().startswith(b'sec-websocket-key'))
        accept = base64.b64encode(hashlib.sha1(key.strip() + b'258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest())
        self.request.sendall(b'HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Protocol: mqtt\r\nSec-WebSocket-Accept: ' + accept + b'\r\n\r\n')
        self.guard, topics, data = threading.Lock(), set(), b''
        with lock:
            clients[self] = topics
        try:
            while True:
                op, part = self.frame()
                if op == 8:
                    break
                if op == 9:
                    continue
                data += part
                while len(data) >= 2:
                    n = at = shift = 0
                    while True:
                        at += 1
                        n |= (data[at] & 127) << shift
                        shift += 7
                        if data[at] < 128:
                            break
                    if len(data) < at + 1 + n:
                        break
                    whole, kind, body, data = data[:at + 1 + n], data[0] >> 4, data[at + 1:at + 1 + n], data[at + 1 + n:]
                    if kind == 1:
                        self.push(b'\x20\x02\0\0')
                    elif kind == 12:
                        self.push(b'\xd0\0')
                    elif kind in (8, 10):
                        i = 2
                        while i < len(body):
                            size = struct.unpack('>H', body[i:i + 2])[0]
                            name = body[i + 2:i + 2 + size]
                            topics.add(name) if kind == 8 else topics.discard(name)
                            i += 2 + size + (kind == 8)
                        self.push(b'\x90\x03' + body[:2] + b'\0' if kind == 8 else b'\xb0\x02' + body[:2])
                    elif kind == 3:
                        name = body[2:2 + struct.unpack('>H', body[:2])[0]]
                        with lock:
                            to = [c for c, t in clients.items() if name in t]
                        for c in to:
                            try:
                                c.push(whole)
                            except OSError:
                                pass
        except (ConnectionError, OSError):
            pass
        with lock:
            clients.pop(self, None)


class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address = daemon_threads = True


if __name__ == '__main__':
    Server(('127.0.0.1', int(sys.argv[1]) if len(sys.argv) > 1 else 9101), Peer).serve_forever()
