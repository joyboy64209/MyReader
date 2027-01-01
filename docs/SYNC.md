# WebDAV sync

MyReader supports Android only. Sync lets several Android devices share one
library through a WebDAV folder that you already own. There is no MyReader
server and no MyReader account.

## Setup

1. Pick a WebDAV provider (for example Nextcloud, ownCloud or a self-hosted
   WebDAV server).
2. Create a folder for MyReader. Nextcloud example:
   `https://cloud.example.com/remote.php/dav/files/<username>/MyReader`
3. Create an app password in your provider. Do not use your main password.
4. In MyReader open **Settings > WebDAV sync server** and enter:
   - Folder URL
   - Username
   - App password
5. Tap **Sync now**.

The server URL, username and password are saved in the app's local preferences
on the device. They are not in source control and not in logs.

## What sync does

- Uploads the merged `library.json` and `annotations.json`.
- Uploads book files (`files/`) and covers (`covers/`) that are missing on the
  server.
- Downloads items and files from the server that are missing on the device.
- For the same book, the progress with the newer `lastReadAt` wins.
- Bookmark, highlight and note entries are combined by id.

## Limits

- Two devices must run Sync now to exchange changes. Sync is manual.
- There is no automatic conflict merge for two edits on different devices at
  the same time: the newer reading progress and the union of notes win.
- Large book libraries may take a long time to upload on a slow connection.
- Without a configured server, sync is off and local reading works normally.
