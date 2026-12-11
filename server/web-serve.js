const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = 5050;
const ROOT = path.join(__dirname, '..', 'exports', 'web');

const MIME = {
  '.html': 'text/html',
  '.js':   'application/javascript',
  '.wasm': 'application/wasm',
  '.pck':  'application/octet-stream',
  '.png':  'image/png',
  '.ico':  'image/x-icon',
  '.css':  'text/css',
};

http.createServer((req, res) => {
  let filePath = path.join(ROOT, req.url === '/' ? 'index.html' : req.url);

  // Security: prevent path traversal
  if (!filePath.startsWith(ROOT)) {
    res.writeHead(403);
    res.end('Forbidden');
    return;
  }

  const ext = path.extname(filePath).toLowerCase();
  const contentType = MIME[ext] || 'application/octet-stream';

  fs.readFile(filePath, (err, data) => {
    if (err) {
      res.writeHead(404);
      res.end('Not found');
      return;
    }

    res.writeHead(200, {
      'Content-Type': contentType,
      // Required for Godot HTML export (SharedArrayBuffer / Atomics)
      'Cross-Origin-Opener-Policy': 'same-origin',
      'Cross-Origin-Embedder-Policy': 'require-corp',
    });
    res.end(data);
  });
}).listen(PORT, () => {
  console.log(`Bataz web server: http://localhost:${PORT}`);
  console.log(`Serving: ${ROOT}`);
});
