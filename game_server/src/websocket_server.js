import http from 'node:http';
import crypto from 'node:crypto';
import { EventEmitter } from 'node:events';

const WS_MAGIC_STRING = '258EAFA5-E914-47DA-95CA-C5AB0DC85B11';

/**
 * Hard ceiling for a single client message (including reassembled fragments).
 * Gameplay packets are < 4 KB, so this protects against memory exhaustion.
 */
const MAX_MESSAGE_BYTES = 256 * 1024;

export class WebSocketClient extends EventEmitter {
  constructor(socket) {
    super();
    this.socket = socket;
    this.buffer = Buffer.alloc(0);
    this.isClosed = false;
    this._fragmentChunks = [];
    this._fragmentBytes = 0;

    this.socket.on('data', (chunk) => this._onData(chunk));
    this.socket.on('close', () => this._onClose());
    this.socket.on('error', (err) => this.emit('error', err));
  }

  get remoteAddress() {
    return this.socket.remoteAddress;
  }

  send(data) {
    if (this.isClosed || !this.socket.writable) return;

    const payload = Buffer.from(data, 'utf8');
    const length = payload.length;

    let header;
    if (length <= 125) {
      header = Buffer.alloc(2);
      header[0] = 0x81; // FIN + text opcode
      header[1] = length;
    } else if (length <= 65535) {
      header = Buffer.alloc(4);
      header[0] = 0x81;
      header[1] = 126;
      header.writeUInt16BE(length, 2);
    } else {
      header = Buffer.alloc(10);
      header[0] = 0x81;
      header[1] = 127;
      header.writeBigUInt64BE(BigInt(length), 2);
    }

    try {
      this.socket.write(Buffer.concat([header, payload]));
    } catch (err) {
      this.emit('error', err);
    }
  }

  close() {
    if (this.isClosed) return;
    this.isClosed = true;
    try {
      const frame = Buffer.from([0x88, 0x00]);
      this.socket.write(frame);
      this.socket.end();
    } catch {
      this.socket.destroy();
    }
  }

  _onClose() {
    if (!this.isClosed) {
      this.isClosed = true;
      this._fragmentChunks = [];
      this._fragmentBytes = 0;
      this.emit('close');
    }
  }

  _onData(chunk) {
    this.buffer = Buffer.concat([this.buffer, chunk]);
    if (this.buffer.length > MAX_MESSAGE_BYTES + 14) {
      this.close();
      return;
    }
    this._parseFrames();
  }

  _parseFrames() {
    while (this.buffer.length >= 2) {
      const firstByte = this.buffer[0];
      const secondByte = this.buffer[1];

      const fin = (firstByte & 0x80) !== 0;
      const opcode = firstByte & 0x0F;
      const isMasked = (secondByte & 0x80) !== 0;
      let payloadLength = secondByte & 0x7F;

      let offset = 2;

      if (payloadLength === 126) {
        if (this.buffer.length < offset + 2) return;
        payloadLength = this.buffer.readUInt16BE(offset);
        offset += 2;
      } else if (payloadLength === 127) {
        if (this.buffer.length < offset + 8) return;
        payloadLength = Number(this.buffer.readBigUInt64BE(offset));
        offset += 8;
      }

      if (payloadLength > MAX_MESSAGE_BYTES) {
        this.close();
        return;
      }

      let maskKey = null;
      if (isMasked) {
        if (this.buffer.length < offset + 4) return;
        maskKey = this.buffer.subarray(offset, offset + 4);
        offset += 4;
      }

      if (this.buffer.length < offset + payloadLength) {
        return; // Wait for complete payload
      }

      const payload = Buffer.from(this.buffer.subarray(offset, offset + payloadLength));
      this.buffer = this.buffer.subarray(offset + payloadLength);

      // Unmask
      if (isMasked && maskKey) {
        for (let i = 0; i < payload.length; i++) {
          payload[i] ^= maskKey[i % 4];
        }
      }

      // Control frames (may arrive interleaved between fragments)
      if (opcode === 0x8) {
        this.close();
        return;
      } else if (opcode === 0x9) { // Ping -> Pong
        if (payload.length <= 125 && !this.isClosed && this.socket.writable) {
          try {
            const pong = Buffer.concat([Buffer.from([0x8A, payload.length]), payload]);
            this.socket.write(pong);
          } catch (err) {
            this.emit('error', err);
          }
        }
        continue;
      } else if (opcode === 0xA) { // Pong (ignore)
        continue;
      }

      // Data frames (Text 0x1 + Continuation 0x0)
      if (opcode === 0x1) {
        if (fin && this._fragmentChunks.length === 0) {
          this.emit('message', payload.toString('utf8'));
        } else {
          this._fragmentChunks = [payload];
          this._fragmentBytes = payload.length;
        }
      } else if (opcode === 0x0 && this._fragmentChunks.length > 0) {
        this._fragmentBytes += payload.length;
        if (this._fragmentBytes > MAX_MESSAGE_BYTES) {
          this.close();
          return;
        }
        this._fragmentChunks.push(payload);
        if (fin) {
          const fullText = Buffer.concat(this._fragmentChunks).toString('utf8');
          this._fragmentChunks = [];
          this._fragmentBytes = 0;
          this.emit('message', fullText);
        }
      }
    }
  }
}

export class NativeWebSocketServer extends EventEmitter {
  constructor(port = 8080, host = '0.0.0.0') {
    super();
    this.port = port;
    this.host = host;
    this.clients = new Set();
    this.healthProvider = null;

    this.httpServer = http.createServer((req, res) => {
      if (req.url === '/health' || req.url === '/api/health') {
        const snapshot = this.healthProvider
          ? this.healthProvider()
          : { status: 'ok', clients: this.clients.size };
        res.writeHead(200, {
          'Content-Type': 'application/json; charset=utf-8',
          'Access-Control-Allow-Origin': '*'
        });
        res.end(JSON.stringify(snapshot));
        return;
      }
      res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Aetheria MMORPG Authoritative Server is Running.');
    });

    this.httpServer.on('upgrade', (req, socket, head) => {
      this._handleUpgrade(req, socket, head);
    });
  }

  setHealthProvider(fn) {
    this.healthProvider = typeof fn === 'function' ? fn : null;
  }

  _handleUpgrade(req, socket, head) {
    const key = req.headers['sec-websocket-key'];
    if (!key) {
      socket.destroy();
      return;
    }

    const acceptValue = crypto
      .createHash('sha1')
      .update(key + WS_MAGIC_STRING)
      .digest('base64');

    const responseHeaders = [
      'HTTP/1.1 101 Switching Protocols',
      'Upgrade: websocket',
      'Connection: Upgrade',
      `Sec-WebSocket-Accept: ${acceptValue}`,
      '\r\n'
    ].join('\r\n');

    socket.write(responseHeaders);

    const wsClient = new WebSocketClient(socket);
    this.clients.add(wsClient);

    wsClient.on('close', () => {
      this.clients.delete(wsClient);
    });

    wsClient.on('error', () => {
      this.clients.delete(wsClient);
    });

    this.emit('connection', wsClient, req);

    if (head && head.length > 0) {
      wsClient._onData(head);
    }
  }

  listen(callback) {
    this.httpServer.listen(this.port, this.host, () => {
      if (callback) callback();
    });
  }

  close(callback) {
    for (const client of this.clients) {
      client.close();
    }
    this.clients.clear();
    this.httpServer.close(() => {
      if (callback) callback();
    });
  }
}
