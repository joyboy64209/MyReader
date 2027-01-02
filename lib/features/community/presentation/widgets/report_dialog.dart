import 'package:flutter/material.dart';

const List<String> reportReasons = <String>[
  'Spam or advertising',
  'Harassment or bullying',
  'Sexual content',
  'Hate or threats',
  'Other',
];

/// Asks the user why they report a message or user. Returns null on cancel.
Future<String?> showReportDialog(BuildContext context, {String title = 'Report message'}) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext context) => _ReportDialog(title: title),
  );
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog({required this.title});

  final String title;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  String _reason = reportReasons.first;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Choose a reason. The server admin can review reports.'),
          const SizedBox(height: 8),
          for (final String reason in reportReasons)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(_reason == reason ? Icons.radio_button_checked : Icons.radio_button_unchecked),
              title: Text(reason),
              onTap: () => setState(() => _reason = reason),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(key: const Key('report_send'), onPressed: () => Navigator.of(context).pop(_reason), child: const Text('Send report')),
      ],
    );
  }
}
