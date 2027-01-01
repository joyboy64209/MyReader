import 'package:flutter/material.dart';

/// Values entered for the optional WebDAV sync server.
class WebdavConfig {
  const WebdavConfig({required this.url, required this.user, required this.password});

  final String url;
  final String user;
  final String password;
}

/// Asks for one text value, such as the DeepL proxy URL.
Future<String?> showTextSettingDialog(BuildContext context, {required String title, required String label, String initial = ''}) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext context) => _TextSettingDialog(title: title, label: label, initial: initial),
  );
}

class _TextSettingDialog extends StatefulWidget {
  const _TextSettingDialog({required this.title, required this.label, required this.initial});

  final String title;
  final String label;
  final String initial;

  @override
  State<_TextSettingDialog> createState() => _TextSettingDialogState();
}

class _TextSettingDialogState extends State<_TextSettingDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: widget.label, hintText: 'https://'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Asks for WebDAV server URL, username and password.
Future<WebdavConfig?> showWebdavDialog(BuildContext context, {String url = '', String user = '', String password = ''}) {
  return showDialog<WebdavConfig>(
    context: context,
    builder: (BuildContext context) => _WebdavDialog(url: url, user: user, password: password),
  );
}

class _WebdavDialog extends StatefulWidget {
  const _WebdavDialog({required this.url, required this.user, required this.password});

  final String url;
  final String user;
  final String password;

  @override
  State<_WebdavDialog> createState() => _WebdavDialogState();
}

class _WebdavDialogState extends State<_WebdavDialog> {
  late final TextEditingController _url = TextEditingController(text: widget.url);
  late final TextEditingController _user = TextEditingController(text: widget.user);
  late final TextEditingController _password = TextEditingController(text: widget.password);

  @override
  void dispose() {
    _url.dispose();
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('WebDAV sync server'),
      content: SingleChildScrollView(child: _fields()),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          key: const Key('webdav_save'),
          onPressed: () => Navigator.of(context).pop(WebdavConfig(url: _url.text.trim(), user: _user.text.trim(), password: _password.text)),
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _fields() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(controller: _url, decoration: const InputDecoration(labelText: 'Folder URL', hintText: 'https://cloud.example.com/remote.php/dav/files/me/MyReader')),
        TextField(controller: _user, decoration: const InputDecoration(labelText: 'Username')),
        TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Password or app password')),
      ],
    );
  }
}
