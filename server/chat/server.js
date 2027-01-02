'use strict';

const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { WebSocketServer } = require('ws');

const PORT = Number(process.env.PORT || 8080);
const DATA_FILE = process.env.DATA_FILE || path.join(__dirname, 'data.json');
const ADMIN_TOKEN = process.env.CHAT_ADMIN_TOKEN || '';
const USERNAME_RE = /^[A-Za-z0-9._-]{3,24}$/;

let data = loadData();
const clients = new Set();

function loadData() {
  try {
    const raw = fs.readFileSync(DATA_FILE, 'utf8');
    const parsed = JSON.parse(raw);
    return {
      users: parsed.users || [],
      channels: parsed.channels || [],
      messages: parsed.messages || [],
      blocks: parsed.blocks || [],
      reports: parsed.reports || [],
    };
  } catch (error) {
    return { users: [], channels: [], messages: [], blocks: [], reports: [] };
  }
}

function saveData() {
  fs.mkdirSync(path.dirname(DATA_FILE), { recursive: true });
  const temp = DATA_FILE + '.tmp';
  fs.writeFileSync(temp, JSON.stringify(data, null, 2));
  fs.renameSync(temp, DATA_FILE);
}

function id() {
  return crypto.randomBytes(8).toString('hex');
}

function token() {
  return crypto.randomBytes(24).toString('hex');
}

function json(res, status, body) {
  const raw = JSON.stringify(body);
  res.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'content-length': Buffer.byteLength(raw),
    'access-control-allow-origin': '*',
    'access-control-allow-headers': 'authorization, content-type, x-admin-token',
    'access-control-allow-methods': 'GET, POST, DELETE, OPTIONS',
  });
  res.end(raw);
}

function readBody(req) {
  return new Promise((resolve) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 2000000) req.destroy();
    });
    req.on('end', () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch (error) {
        resolve({});
      }
    });
  });
}

function publicUser(user) {
  return { id: user.id, username: user.username };
}

function findUserByToken(req) {
  const header = req.headers.authorization || '';
  const raw = header.startsWith('Bearer ') ? header.slice(7) : '';
  return data.users.find((user) => user.token === raw);
}

function channelView(channel, user) {
  const memberIds = channel.members || [];
  const memberUsers = memberIds
    .map((memberId) => data.users.find((u) => u.id === memberId))
    .filter(Boolean)
    .map(publicUser);
  const view = {
    id: channel.id,
    name: channel.name,
    kind: channel.kind,
    description: channel.description || '',
    ownerId: channel.ownerId || null,
    members: memberIds,
    memberUsers,
    memberCount: memberIds.length,
    joined: memberIds.includes(user.id),
    createdAt: channel.createdAt,
  };
  if (channel.kind === 'dm') {
    const otherId = (channel.members || []).find((memberId) => memberId !== user.id);
    const Other = data.users.find((u) => u.id === otherId);
    view.name = Other ? Other.username : 'Conversation';
    view.peerId = Other ? Other.id : null;
    view.peerUsername = Other ? Other.username : null;
  }
  return view;
}

function isBlocked(a, b) {
  return data.blocks.some((block) => block.userId === a && block.blockedUserId === b);
}

function blockedBetween(a, b) {
  return isBlocked(a, b) || isBlocked(b, a);
}

function canAccess(channel, user) {
  return channel.kind === 'public' || (channel.members || []).includes(user.id);
}

function cleanBook(raw) {
  if (!raw || typeof raw !== 'object') return null;
  const text = (value, max) => (typeof value === 'string' ? value.slice(0, max) : '');
  const cover = typeof raw.coverBase64 === 'string' ? raw.coverBase64.slice(0, 600000) : '';
  return {
    bookId: text(raw.bookId, 64),
    title: text(raw.title, 300) || 'Untitled',
    author: text(raw.author, 200),
    format: text(raw.format, 24),
    year: typeof raw.year === 'number' ? raw.year : null,
    series: text(raw.series, 200),
    sourceName: text(raw.sourceName, 200),
    sourceUrl: text(raw.sourceUrl, 500),
    description: text(raw.description, 800),
    coverBase64: cover,
  };
}

function messageView(message) {
  return {
    id: message.id,
    channelId: message.channelId,
    userId: message.userId,
    username: message.username,
    text: message.text,
    book: message.book || null,
    createdAt: message.createdAt,
  };
}

function saveMessage(user, channel, body) {
  const text = typeof body.text === 'string' ? body.text.trim().slice(0, 2000) : '';
  const book = cleanBook(body.book);
  if (!text && !book) return { error: 'Write a message first.' };
  const message = {
    id: id(),
    channelId: channel.id,
    userId: user.id,
    username: user.username,
    text,
    book,
    createdAt: new Date().toISOString(),
  };
  data.messages.push(message);
  saveData();
  return { message };
}

function broadcast(channelId, payload) {
  const raw = JSON.stringify(payload);
  for (const client of clients) {
    if (!client.channelIds.has(channelId)) continue;
    if (client.socket.readyState !== 1) continue;
    client.socket.send(raw);
  }
}

function findChannel(channelId) {
  return data.channels.find((channel) => channel.id === channelId);
}

function createChannel(user, body) {
  const name = typeof body.name === 'string' ? body.name.trim().slice(0, 60) : '';
  if (name.length < 2) return { error: 'Enter a channel name with 2 or more characters.' };
  const kind = body.kind === 'group' ? 'group' : 'public';
  const channel = {
    id: id(),
    name,
    kind,
    description: typeof body.description === 'string' ? body.description.trim().slice(0, 300) : '',
    ownerId: user.id,
    members: kind === 'group' ? [user.id] : [],
    createdAt: new Date().toISOString(),
  };
  data.channels.push(channel);
  saveData();
  return { channel };
}

function requireUser(req, res) {
  const user = findUserByToken(req);
  if (!user) {
    json(res, 401, { error: 'Session not found. Reconnect in Community settings.' });
    return null;
  }
  return user;
}

async function handleRoute(req, res, url) {
  const parts = url.pathname.split('/').filter(Boolean);
  if (req.method === 'OPTIONS') return json(res, 204, {});
  if (url.pathname === '/api/health') return json(res, 200, { ok: true, name: 'myreader-chat' });
  if (req.method === 'POST' && url.pathname === '/api/session') return sessionRoute(req, res);
  if (req.method === 'GET' && url.pathname === '/api/reports') return reportsRoute(req, res);
  const user = requireUser(req, res);
  if (!user) return;
  if (url.pathname === '/api/me') return json(res, 200, { user: publicUser(user) });
  const body = req.method === 'POST' ? await readBody(req) : {};
  return routeWithUser(req, res, url, parts, user, body);
}

function sessionRoute(req, res) {
  return readBody(req).then((body) => {
    const username = typeof body.username === 'string' ? body.username.trim() : '';
    const deviceId = typeof body.deviceId === 'string' ? body.deviceId.trim() : '';
    if (!USERNAME_RE.test(username)) return json(res, 400, { error: 'Username must be 3 to 24 letters, numbers, dots, dashes or underscores.' });
    if (deviceId.length < 8) return json(res, 400, { error: 'Device id is missing.' });
    const existing = data.users.find((u) => u.username.toLowerCase() === username.toLowerCase());
    if (existing && existing.deviceId !== deviceId) {
      return json(res, 409, { error: 'That username is already used on this server. Choose another username.' });
    }
    let user = existing;
    if (!user) {
      user = { id: id(), username, deviceId, token: token(), createdAt: new Date().toISOString() };
      data.users.push(user);
    } else {
      user.token = token();
    }
    saveData();
    return json(res, 200, { token: user.token, user: publicUser(user) });
  });
}

function reportsRoute(req, res) {
  if (!ADMIN_TOKEN) return json(res, 503, { error: 'Admin token is not configured on the server.' });
  if (req.headers['x-admin-token'] !== ADMIN_TOKEN) return json(res, 403, { error: 'Forbidden.' });
  return json(res, 200, { reports: data.reports });
}

function routeWithUser(req, res, url, parts, user, body) {
  if (parts[1] !== 'api') return json(res, 404, { error: 'Not found.' });
  if (req.method === 'GET' && parts[2] === 'channels' && parts.length === 3) return json(res, 200, { channels: channelsFor(user) });
  if (req.method === 'POST' && parts[2] === 'channels' && parts.length === 3) return createChannelRoute(res, user, body);
  if (parts[2] === 'channels' && parts.length >= 4) return channelRoute(req, res, parts, user, body);
  if (req.method === 'GET' && parts[2] === 'users') return json(res, 200, { users: usersFor(user, url.searchParams.get('q') || '') });
  if (req.method === 'POST' && parts[2] === 'dm') return dmRoute(res, user, body);
  if (parts[2] === 'blocks') return blocksRoute(req, res, parts, user, body);
  if (req.method === 'POST' && parts[2] === 'reports') return reportRoute(res, user, body);
  return json(res, 404, { error: 'Not found.' });
}

function channelsFor(user) {
  const list = data.channels.filter((channel) => canAccess(channel, user));
  return list.map((channel) => channelView(channel, user));
}

function usersFor(user, query) {
  const q = query.trim().toLowerCase();
  const list = data.users.filter((other) => {
    if (other.id === user.id) return false;
    if (isBlocked(user.id, other.id)) return false;
    return q === '' || other.username.toLowerCase().includes(q);
  });
  return list.slice(0, 30).map(publicUser);
}

function createChannelRoute(res, user, body) {
  const result = createChannel(user, body);
  if (result.error) return json(res, 400, { error: result.error });
  return json(res, 200, { channel: channelView(result.channel, user) });
}

function channelRoute(req, res, parts, user, body) {
  const channel = findChannel(parts[3]);
  if (!channel) return json(res, 404, { error: 'Channel not found.' });
  const action = parts[4] || '';
  if (req.method === 'GET' && action === 'messages') return messagesRoute(res, channel, user);
  if (req.method === 'POST' && action === 'messages') return postMessageRoute(res, channel, user, body);
  if (req.method === 'POST' && action === 'join') return joinRoute(res, channel, user);
  if (req.method === 'POST' && action === 'leave') return leaveRoute(res, channel, user);
  if (req.method === 'POST' && action === 'members') return addMemberRoute(res, channel, user, body);
  if (req.method === 'POST' && action === 'remove-member') return removeMemberRoute(res, channel, user, body);
  return json(res, 404, { error: 'Not found.' });
}

function messagesRoute(res, channel, user) {
  if (!canAccess(channel, user)) return json(res, 403, { error: 'Join this channel first.' });
  const visible = data.messages
    .filter((message) => message.channelId === channel.id)
    .filter((message) => !blockedBetween(user.id, message.userId))
    .slice(-200)
    .map(messageView);
  return json(res, 200, { messages: visible });
}

function postMessageRoute(res, channel, user, body) {
  if (!canAccess(channel, user)) return json(res, 403, { error: 'Join this channel first.' });
  if (channel.kind === 'dm') {
    const otherId = (channel.members || []).find((memberId) => memberId !== user.id);
    if (otherId && blockedBetween(user.id, otherId)) return json(res, 403, { error: 'Messaging is blocked.' });
  }
  const result = saveMessage(user, channel, body);
  if (result.error) return json(res, 400, { error: result.error });
  broadcast(channel.id, { type: 'message', channelId: channel.id, message: messageView(result.message) });
  return json(res, 200, { message: messageView(result.message) });
}

function joinRoute(res, channel, user) {
  if (channel.kind === 'dm') return json(res, 400, { error: 'Direct messages are opened from a profile.' });
  if (channel.kind === 'group') return json(res, 403, { error: 'Ask the group owner to add you.' });
  if (!channel.members.includes(user.id)) channel.members.push(user.id);
  saveData();
  return json(res, 200, { channel: channelView(channel, user) });
}

function leaveRoute(res, channel, user) {
  channel.members = (channel.members || []).filter((memberId) => memberId !== user.id);
  saveData();
  return json(res, 200, { ok: true });
}

function addMemberRoute(res, channel, user, body) {
  if (channel.kind !== 'group') return json(res, 400, { error: 'Only private groups have invitations.' });
  if (channel.ownerId !== user.id) return json(res, 403, { error: 'Only the group owner can add members.' });
  const username = typeof body.username === 'string' ? body.username.trim().toLowerCase() : '';
  const target = data.users.find((u) => u.username.toLowerCase() === username);
  if (!target) return json(res, 404, { error: 'No user with that username.' });
  if (blockedBetween(user.id, target.id)) return json(res, 403, { error: 'This user is blocked.' });
  if (!channel.members.includes(target.id)) channel.members.push(target.id);
  saveData();
  return json(res, 200, { channel: channelView(channel, user) });
}

function removeMemberRoute(res, channel, user, body) {
  if (channel.kind !== 'group') return json(res, 400, { error: 'Only private groups have members.' });
  if (channel.ownerId !== user.id) return json(res, 403, { error: 'Only the group owner can remove members.' });
  const targetId = typeof body.userId === 'string' ? body.userId : '';
  if (targetId === user.id) return json(res, 400, { error: 'Use Leave group to leave.' });
  channel.members = channel.members.filter((memberId) => memberId !== targetId);
  saveData();
  return json(res, 200, { channel: channelView(channel, user) });
}

function dmRoute(res, user, body) {
  const username = typeof body.username === 'string' ? body.username.trim().toLowerCase() : '';
  const target = data.users.find((u) => u.username.toLowerCase() === username);
  if (!target) return json(res, 404, { error: 'No user with that username.' });
  if (target.id === user.id) return json(res, 400, { error: 'You cannot message yourself.' });
  if (blockedBetween(user.id, target.id)) return json(res, 403, { error: 'Messaging is blocked.' });
  let channel = data.channels.find((c) => c.kind === 'dm' && c.members.includes(user.id) && c.members.includes(target.id));
  if (!channel) {
    channel = { id: id(), name: 'Direct message', kind: 'dm', description: '', ownerId: null, members: [user.id, target.id], createdAt: new Date().toISOString() };
    data.channels.push(channel);
    saveData();
  }
  return json(res, 200, { channel: channelView(channel, user) });
}

function blocksRoute(req, res, parts, user, body) {
  if (req.method === 'GET' && parts.length === 3) {
    const list = data.blocks.filter((b) => b.userId === user.id).map((b) => {
      const target = data.users.find((u) => u.id === b.blockedUserId);
      return target ? publicUser(target) : null;
    }).filter(Boolean);
    return json(res, 200, { users: list });
  }
  if (req.method === 'POST' && parts.length === 3) return blockRoute(res, user, body);
  if (req.method === 'DELETE' && parts.length === 4) return unblockRoute(res, user, parts[3]);
  return json(res, 404, { error: 'Not found.' });
}

function blockRoute(res, user, body) {
  const targetId = typeof body.userId === 'string' ? body.userId : '';
  if (!targetId || targetId === user.id) return json(res, 400, { error: 'Choose a user to block.' });
  if (!data.users.some((u) => u.id === targetId)) return json(res, 404, { error: 'User not found.' });
  if (!isBlocked(user.id, targetId)) {
    data.blocks.push({ userId: user.id, blockedUserId: targetId, createdAt: new Date().toISOString() });
    saveData();
  }
  return json(res, 200, { ok: true });
}

function unblockRoute(res, user, targetId) {
  const before = data.blocks.length;
  data.blocks = data.blocks.filter((b) => !(b.userId === user.id && b.blockedUserId === targetId));
  if (data.blocks.length !== before) saveData();
  return json(res, 200, { ok: true });
}

function reportRoute(res, user, body) {
  const reason = typeof body.reason === 'string' ? body.reason.trim().slice(0, 300) : '';
  if (!reason) return json(res, 400, { error: 'Choose a reason for the report.' });
  const message = typeof body.messageId === 'string' ? data.messages.find((m) => m.id === body.messageId) : null;
  const report = {
    id: id(),
    reporterId: user.id,
    reporterUsername: user.username,
    messageId: message ? message.id : null,
    messageText: message ? message.text : '',
    targetUserId: message ? message.userId : (typeof body.userId === 'string' ? body.userId : null),
    targetUsername: message ? message.username : '',
    channelId: message ? message.channelId : (typeof body.channelId === 'string' ? body.channelId : null),
    reason,
    createdAt: new Date().toISOString(),
  };
  data.reports.push(report);
  saveData();
  return json(res, 200, { id: report.id });
}

function setupWebSocket(server) {
  const wss = new WebSocketServer({ server, path: '/ws' });
  wss.on('connection', (socket, req) => {
    const url = new URL(req.url, 'http://localhost');
    const tokenValue = url.searchParams.get('token') || '';
    const user = data.users.find((u) => u.token === tokenValue);
    if (!user) {
      socket.close(4001, 'Unauthorized');
      return;
    }
    const client = { socket, user, channelIds: new Set() };
    clients.add(client);
    socket.send(JSON.stringify({ type: 'ready', user: publicUser(user) }));
    socket.on('message', (raw) => onSocketMessage(client, raw));
    socket.on('close', () => clients.delete(client));
    socket.on('error', () => clients.delete(client));
  });
}

function onSocketMessage(client, raw) {
  let payload;
  try {
    payload = JSON.parse(raw.toString());
  } catch (error) {
    return;
  }
  if (!payload || typeof payload !== 'object') return;
  if (payload.type === 'subscribe' && typeof payload.channelId === 'string') {
    const channel = findChannel(payload.channelId);
    if (channel && canAccess(channel, client.user)) {
      client.channelIds.add(channel.id);
      client.socket.send(JSON.stringify({ type: 'subscribed', channelId: channel.id }));
    }
  }
  if (payload.type === 'unsubscribe' && typeof payload.channelId === 'string') {
    client.channelIds.delete(payload.channelId);
  }
}

const server = http.createServer((req, res) => {
  const url = new URL(req.url, 'http://localhost');
  handleRoute(req, res, url).catch(() => json(res, 500, { error: 'Server error.' }));
});
setupWebSocket(server);
server.listen(PORT, () => {
  console.log(`MyReader chat server listening on port ${PORT}`);
});
