import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const int _maxLines = 30;

void main() {
  test('every function, method and widget block is 30 lines or fewer', () {
    final List<String> violations = <String>[];
    for (final String root in const <String>['lib', 'test']) {
      for (final FileSystemEntity entity in Directory(root).listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (entity.path.endsWith('.freezed.dart') || entity.path.endsWith('.g.dart')) continue;
        violations.addAll(violationsIn(entity.path));
      }
    }
    expect(violations, isEmpty, reason: 'Blocks longer than $_maxLines lines:\n${violations.join('\n')}');
  });
}

/// Finds code blocks whose open brace to matching close brace is too long.
List<String> violationsIn(String path) {
  final List<String> lines = File(path).readAsLinesSync();
  final List<String> found = <String>[];
  for (var i = 0; i < lines.length; i++) {
    if (!_isBlockOpener(lines[i])) continue;
    final int end = _blockEnd(lines, i, _indent(lines[i]));
    if (end < 0) continue;
    final int size = end - i + 1;
    if (size > _maxLines) found.add('$path:${i + 1} ($size lines)');
  }
  return found;
}

bool _isBlockOpener(String line) {
  final String trimmed = line.trimRight();
  if (!trimmed.endsWith('{')) return false;
  final String start = trimmed.trimLeft();
  if (start.startsWith('//') || start.contains('=>')) return false;
  if (_declaration.hasMatch(start) || _control.hasMatch(start)) return false;
  return true;
}

final RegExp _declaration = RegExp(r'^(abstract |sealed |final |base |interface )*(class|enum|mixin|extension|typedef)\b');
final RegExp _control = RegExp(r'^(switch|if|else|for|while|do|try|catch|finally|on)\b');

int _blockEnd(List<String> lines, int start, int indent) {
  for (var j = start + 1; j < lines.length; j++) {
    final String line = lines[j];
    if (line.trim().isEmpty) continue;
    if (_indent(line) == indent && line.trimLeft().startsWith('}')) return j;
  }
  return -1;
}

int _indent(String line) {
  var count = 0;
  while (count < line.length && line[count] == ' ') {
    count++;
  }
  return count;
}
