// Gives Claude the studio's functions (MCP over stdio). It only talks to the running studio.
import readline from 'node:readline'; const U = process.env.STUDIO_URL || 'http://127.0.0.1:4777', H = { 'content-type': 'application/json', 'x-by': 'claude', authorization: 'Bearer ' + (process.env.STUDIO_KEY || '') };
const out = (id, result, error) => process.stdout.write(JSON.stringify({ jsonrpc: '2.0', id, ...(error ? { error } : { result }) }) + '\n');
readline.createInterface({ input: process.stdin }).on('line', async (l) => { let m; try { m = JSON.parse(l); } catch { return; } if (m.id === undefined) return; try {
  if (m.method === 'initialize') return out(m.id, { protocolVersion: m.params?.protocolVersion || '2025-06-18', capabilities: { tools: {} }, serverInfo: { name: 'studio', version: '1' } });
  if (m.method === 'tools/list') { const a = await (await fetch(U + '/api/actions', { headers: H })).json(); return out(m.id, { tools: a.filter((x) => !x.ui).map((x) => ({ name: x.name, description: x.about, inputSchema: x.schema })) }); }
  if (m.method === 'tools/call') { const r = await fetch(U + '/api/do/' + m.params.name, { method: 'POST', headers: H, body: JSON.stringify(m.params.arguments || {}) }), j = await r.json(); return out(m.id, { content: [{ type: 'text', text: r.ok ? JSON.stringify(j.result) : j.error }], isError: !r.ok }); }
  if (m.method === 'ping') return out(m.id, {}); out(m.id, null, { code: -32601, message: 'Not supported' }); } catch (e) { out(m.id, null, { code: -32000, message: e.message }); } });
