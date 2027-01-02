# Community chat server

Community chat uses a small self-hosted Node.js server in `server/chat/`.
The app has no built-in chat provider. If the app is built without a server
address, the Community tab shows a setup message and the rest of the app still
works.

## Requirements

- Node.js 20 or newer.
- A host that can run the server and keep `DATA_FILE` on persistent storage.
- HTTPS in front of the server for phones on the internet. The app uses `wss`
  when the server URL starts with `https://`.

## Server setup

```bash
cd server/chat
cp .env.example .env
# Edit .env and replace the placeholder values.
npm install
npm start
```

Server environment variables:

| Variable | Purpose |
| --- | --- |
| `PORT` | Port for the HTTP and WebSocket server. Default: `8080`. |
| `DATA_FILE` | Path to the JSON data file. Keep it on persistent storage. |
| `CHAT_ADMIN_TOKEN` | Optional admin token for `GET /api/reports`. Use a long random value. |

Never commit a real `.env` or `CHAT_ADMIN_TOKEN`. The example file uses
placeholders only.

The server stores users, channels, messages, blocks and reports in the JSON
file. Put it behind a reverse proxy with HTTPS before you share it with other
people.

## App build

Set the server URL at build time:

```bash
flutter build apk --release --dart-define=CHAT_SERVER_URL=https://chat.example.org
```

The value is compiled into the app. No secret key is stored in the app.

## What the app supports

- 1:1 chats, public channels and private groups.
- Book cards with title, author, cover, format and source link.
- Blocking and reporting users or messages.
- Loading, empty, offline and error states.
- Server reports for the admin at `GET /api/reports` with the
  `x-admin-token` header.

## Moderation notes

- Reports are in-memory data in the JSON file. Review them with the admin
  token and remove data as your host allows.
- A username is tied to a device id. If another device tries to use the same
  username, the server rejects it. Choose another username.
- Direct messages and private groups are visible only to their members.
