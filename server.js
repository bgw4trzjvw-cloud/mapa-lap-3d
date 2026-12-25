// Serve the existing LAP 3D static application and its PWA assets on Railway.
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const files = {
  '/': ['index.html', 'text/html; charset=utf-8'],
  '/index.html': ['index.html', 'text/html; charset=utf-8'],
  '/manifest.webmanifest': ['manifest.webmanifest', 'application/manifest+json; charset=utf-8'],
  '/lap-icon-180.jpg': ['lap-icon-180.jpg', 'image/jpeg'],
  '/lap-icon-512.jpg': ['lap-icon-512.jpg', 'image/jpeg'],
  '/favicon.ico': ['lap-icon-180.jpg', 'image/jpeg'],
};
const port = Number(process.env.PORT || 3000);
http.createServer((req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.writeHead(405, { Allow: 'GET, HEAD' }); return res.end();
  }
  let pathname;
  try { pathname = new URL(req.url, 'http://localhost').pathname; }
  catch { res.writeHead(400); return res.end(); }
  const entry = Object.hasOwn(files, pathname) ? files[pathname] : null;
  if (!entry) { res.writeHead(404); return res.end('Not found'); }
  const [name, type] = entry;
  const filename = path.join(__dirname, name);
  fs.stat(filename, (error, stats) => {
    if (error || !stats.isFile()) { res.writeHead(404); return res.end('Not found'); }
    res.writeHead(200, {
      'Content-Type': type,
      'Content-Length': stats.size,
      'Cache-Control': type.startsWith('image/') ? 'public, max-age=3600' : 'no-cache',
      'X-Content-Type-Options': 'nosniff',
    });
    if (req.method === 'HEAD') return res.end();
    const stream = fs.createReadStream(filename);
    stream.on('error', () => res.destroy());
    stream.pipe(res);
  });
}).listen(port, '0.0.0.0');
