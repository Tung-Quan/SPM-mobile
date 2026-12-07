import 'package:flutter/services.dart';

/// Apply every partial recognition result to the same original selection.
/// Never append repeated partials, erase surrounding text or split a rune.
TextEditingValue applyDictation(
  TextEditingValue original,
  String transcript, {
  int maxLength = 1000,
}) {
  final selection = original.selection.isValid
      ? original.selection
      : TextSelection.collapsed(offset: original.text.length);
  final start = selection.start.clamp(0, original.text.length);
  final end = selection.end.clamp(start, original.text.length);
  final prefix = original.text.substring(0, start);
  final suffix = original.text.substring(end);
  final remaining = (maxLength - prefix.runes.length - suffix.runes.length)
      .clamp(0, maxLength);
  final inserted = String.fromCharCodes(transcript.runes.take(remaining));
  return TextEditingValue(
    text: '$prefix$inserted$suffix',
    selection: TextSelection.collapsed(offset: prefix.length + inserted.length),
  );
}
