import 'package:flutter/material.dart';

class CollectionNameDialog extends StatefulWidget {
  const CollectionNameDialog({
    super.key,
    required this.title,
    required this.actionLabel,
    this.initialValue = '',
    this.hintText = 'Collection name',
  });

  final String title;
  final String actionLabel;
  final String initialValue;
  final String hintText;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String actionLabel,
    String initialValue = '',
    String hintText = 'Collection name',
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => CollectionNameDialog(
        title: title,
        actionLabel: actionLabel,
        initialValue: initialValue,
        hintText: hintText,
      ),
    );
  }

  @override
  State<CollectionNameDialog> createState() => _CollectionNameDialogState();
}

class _CollectionNameDialogState extends State<CollectionNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: widget.hintText,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}
