import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:myreader/core/router/app_router.dart';
import 'package:myreader/features/updates/domain/app_release.dart';
import 'package:myreader/features/updates/presentation/update_service.dart';

/// Checks for a newer release when the app opens and offers a one-tap update.
class AppUpdateGate extends ConsumerStatefulWidget {
  const AppUpdateGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppUpdateGate> createState() => _AppUpdateGateState();
}

class _AppUpdateGateState extends ConsumerState<AppUpdateGate> {
  bool _prompted = false;

  void _showOffer(UpdateOffer offer) {
    if (_prompted) return;
    _prompted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? navigatorContext = appNavigatorKey.currentContext;
      if (navigatorContext == null || !navigatorContext.mounted) return;
      showDialog<void>(context: navigatorContext, builder: (BuildContext context) => UpdateDialog(offer: offer));
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<UpdateOffer?>>(updateOfferProvider, (AsyncValue<UpdateOffer?>? previous, AsyncValue<UpdateOffer?> next) {
      final UpdateOffer? offer = next.value;
      if (offer != null) _showOffer(offer);
    });
    return widget.child;
  }
}

/// Asks the user to update. "Update now" opens the APK download directly.
class UpdateDialog extends StatefulWidget {
  const UpdateDialog({required this.offer, super.key});

  final UpdateOffer offer;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _opening = false;
  String? _error;

  Future<void> _openUpdate() async {
    final String? url = widget.offer.release.apkUrl;
    if (url == null) return;
    setState(() {
      _opening = true;
      _error = null;
    });
    bool opened = false;
    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    if (opened) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _opening = false;
      _error = 'Could not open the download. Check your connection and try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.system_update_rounded),
      title: const Text('Update available'),
      content: _UpdateMessage(offer: widget.offer, error: _error),
      actions: [
        TextButton(onPressed: _opening ? null : () => Navigator.of(context).pop(), child: const Text('Later')),
        FilledButton(
          key: const Key('update_now'),
          onPressed: _opening ? null : _openUpdate,
          child: Text(_opening ? 'Opening...' : 'Update now'),
        ),
      ],
    );
  }
}

class _UpdateMessage extends StatelessWidget {
  const _UpdateMessage({required this.offer, required this.error});

  final UpdateOffer offer;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final String notes = offer.release.notes ?? '';
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('MyReader ${offer.release.version} is available. You have ${offer.currentVersion}.'),
        if (notes.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(notes, maxLines: 6, overflow: TextOverflow.ellipsis),
        ],
        if (error != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(error!, style: TextStyle(color: colors.error)),
        ],
      ],
    );
  }
}
