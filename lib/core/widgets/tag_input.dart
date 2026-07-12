import 'package:flutter/material.dart';

/// A simple chips-based tag editor for free-form lists (skills, links).
/// Type + submit to add, tap the x to remove. Deduplicates case-insensitively.
class TagInput extends StatefulWidget {
  const TagInput({
    super.key,
    required this.label,
    required this.values,
    required this.onChanged,
    this.hint,
    this.suggestions = const [],
  });

  final String label;
  final String? hint;
  final List<String> values;
  final List<String> suggestions;
  final ValueChanged<List<String>> onChanged;

  @override
  State<TagInput> createState() => _TagInputState();
}

class _TagInputState extends State<TagInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return;
    final exists = widget.values
        .any((v) => v.toLowerCase() == value.toLowerCase());
    if (!exists) {
      widget.onChanged([...widget.values, value]);
    }
    _controller.clear();
  }

  void _remove(String value) {
    widget.onChanged(widget.values.where((v) => v != value).toList());
  }

  @override
  Widget build(BuildContext context) {
    final unusedSuggestions = widget.suggestions
        .where((s) => !widget.values
            .any((v) => v.toLowerCase() == s.toLowerCase()))
        .take(6)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            suffixIcon: IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _add(_controller.text),
            ),
          ),
          onSubmitted: _add,
        ),
        if (widget.values.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: widget.values
                .map(
                  (v) => Chip(
                    label: Text(v),
                    onDeleted: () => _remove(v),
                  ),
                )
                .toList(),
          ),
        ],
        if (unusedSuggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: unusedSuggestions
                .map(
                  (s) => ActionChip(
                    label: Text('+ $s'),
                    onPressed: () => _add(s),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}
