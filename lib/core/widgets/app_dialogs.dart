import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../theme/app_palette.dart';

/// Reusable dialogs. Each returns `null` when dismissed.
abstract final class AppDialogs {
  /// Single text field with live validation. Resolves to the trimmed text.
  static Future<String?> textInput(
    BuildContext context, {
    required String title,
    required String hint,
    required String confirmLabel,
    required String? Function(String value) validator,
    String initialValue = '',
    int? maxLength,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _TextInputDialog(
        title: title,
        hint: hint,
        confirmLabel: confirmLabel,
        validator: validator,
        initialValue: initialValue,
        maxLength: maxLength,
      ),
    );
  }

  static Future<bool?> confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: destructive
                ? TextButton.styleFrom(foregroundColor: context.palette.loss)
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.hint,
    required this.confirmLabel,
    required this.validator,
    required this.initialValue,
    required this.maxLength,
  });

  final String title;
  final String hint;
  final String confirmLabel;
  final String? Function(String value) validator;
  final String initialValue;
  final int? maxLength;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue)
        ..selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.initialValue.length,
        );
  String? _error;
  bool _touched = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    final error = widget.validator(value);
    if (error != null) {
      setState(() {
        _touched = true;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: widget.maxLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          hintText: widget.hint,
          errorText: _touched ? _error : null,
          counterText: '',
        ),
        onChanged: (value) {
          if (!_touched) return;
          setState(() => _error = widget.validator(value.trim()));
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        TextButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
