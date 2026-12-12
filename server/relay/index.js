const WebSocket = require('ws');

const PORT = process.env.PORT || 5000;

// In-memory state
const rooms = new Map();    // code -> { p1: WebSocket | null, p2: WebSocket | null }
const connRoom = new Map(); // WebSocket -> code

// Generate a unique 4-char uppercase alphanumeric code (no ambiguous chars O/0/I/1)
const CODE_CHARS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

function genCode() {
  for (let attempts = 0; attempts < 1000; attempts++) {
    let code = '';
    for (let i = 0; i < 4; i++) {
      code += CODE_CHARS[Math.floor(Math.random() * CODE_CHARS.length)];
    }
    if (!rooms.has(code)) return code;
  }
  throw new Error('Could not generate unique room code');
}

// Send helper — only sends if ws exists and is open
function send(ws, data) {
  if (ws && ws.readyState === ws.OPEN) {
    ws.send(JSON.stringify(data));
  }
}

const wss = new WebSocket.Server({ port: PORT });

wss.on('connection', (ws) => {
  ws.on('message', (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch (e) {
      // Ignore malformed JSON
      return;
    }

    switch (msg.type) {
      case 'CREATE_ROOM': {
        if (connRoom.has(ws)) {
          send(ws, { type: 'ERROR', message: 'Already in a room' });
          return;
        }
        const code = genCode();
        rooms.set(code, { p1: ws, p2: null });
        connRoom.set(ws, code);
        send(ws, { type: 'ROOM_CREATED', code, slot: 1 });
        break;
      }

      case 'JOIN_ROOM': {
        const code = (msg.code || '').toString().trim().toUpperCase();
        const room = rooms.get(code);
        if (!room) {
          send(ws, { type: 'ERROR', message: 'Room not found' });
          break;
        }
        if (room.p2 !== null) {
          send(ws, { type: 'ERROR', message: 'Room full' });
          break;
        }
        if (room.p1 === ws) {
          send(ws, { type: 'ERROR', message: 'Cannot join your own room' });
          break;
        }
        room.p2 = ws;
        connRoom.set(ws, code);
        send(ws, { type: 'GAME_START', slot: 2 });
        send(room.p1, { type: 'GAME_START', slot: 1 });
        break;
      }

      case 'GAME_ACTION': {
        const code = connRoom.get(ws);
        if (!code) return;
        const room = rooms.get(code);
        if (!room) return;
        const other = room.p1 === ws ? room.p2 : room.p1;
        if (other && other.readyState === other.OPEN) {
          other.send(raw.toString());
        }
        break;
      }

      default:
        // Unknown message type — ignore
        break;
    }
  });

  ws.on('close', () => {
    const code = connRoom.get(ws);
    if (code) {
      const room = rooms.get(code);
      if (room) {
        const other = room.p1 === ws ? room.p2 : room.p1;
        send(other, { type: 'OPPONENT_DISCONNECTED' });
        rooms.delete(code);
      }
      connRoom.delete(ws);
    }
  });
});

console.log(`Bataz relay listening on ws://localhost:${PORT}`);
