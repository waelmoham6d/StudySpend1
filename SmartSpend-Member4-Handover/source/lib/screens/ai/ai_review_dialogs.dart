import 'package:flutter/material.dart';

import '../../core/app_strings.dart';
import '../../models/spend_category.dart';
import '../../models/transaction_record.dart';
import '../../models/transaction_type.dart';
import '../../utils/transaction_amount.dart';

/// Edits a proposal without writing it to the database.
class AiDraftEditor extends StatefulWidget {
  const AiDraftEditor({super.key, required this.draft, this.editing = false});

  final TransactionRecord draft;
  final bool editing;

  @override
  State<AiDraftEditor> createState() => _AiDraftEditorState();
}

class _AiDraftEditorState extends State<AiDraftEditor> {
  late final _amount =
      TextEditingController(text: editableAmount(widget.draft.amountCents));
  late final _description =
      TextEditingController(text: widget.draft.description);
  late TransactionType _type = widget.draft.type;
  late SpendCategory _category = widget.draft.category;
  late DateTime _date = widget.draft.date;
  bool _invalidAmount = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final first = DateTime(1900);
    final last = DateTime.now().add(const Duration(days: 365));
    final initial = _date.isBefore(first)
        ? first
        : _date.isAfter(last)
            ? last
            : _date;
    final selected = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: first,
        lastDate: last);
    if (mounted && selected != null) setState(() => _date = selected);
  }

  void _confirm() {
    final cents = parseAmountCents(_amount.text);
    if (cents == null) {
      setState(() => _invalidAmount = true);
      return;
    }
    Navigator.of(context).pop(widget.draft.copyWith(
      amountCents: cents,
      type: _type,
      category: _category,
      date: _date,
      description: _description.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final categories = SpendCategory.forType(_type);
    return AlertDialog(
      title:
          Text(s.isArabic ? 'راجع المعاملة قبل الحفظ' : 'Review before saving'),
      content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
                labelText: s.amountLabel,
                suffixText: s.currency,
                errorText: _invalidAmount ? s.invalidAmount : null)),
        const SizedBox(height: 8),
        DropdownButtonFormField<TransactionType>(
            initialValue: _type,
            decoration: InputDecoration(labelText: s.typeLabel),
            items: TransactionType.values
                .map((v) => DropdownMenuItem(
                    value: v, child: Text(s.transactionType(v))))
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _type = v;
                  _category = SpendCategory.forType(v).first;
                });
              }
            }),
        const SizedBox(height: 8),
        DropdownButtonFormField<SpendCategory>(
            key: ValueKey(_type),
            initialValue: _category,
            decoration: InputDecoration(labelText: s.categoryLabel),
            items: categories
                .map((v) =>
                    DropdownMenuItem(value: v, child: Text(s.category(v))))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _category = v);
            }),
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.dateLabel),
            subtitle: Text(s.formatDate(_date)),
            trailing: const Icon(Icons.calendar_today),
            onTap: _pickDate),
        TextField(
            controller: _description,
            decoration: InputDecoration(labelText: s.descriptionLabel)),
      ])),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.cancel)),
        FilledButton(
            onPressed: _confirm, child: Text(widget.editing ? s.done : s.save)),
      ],
    );
  }
}

/// Lets the user edit or deselect each proposal before a single batch write.
class AiBatchReviewDialog extends StatefulWidget {
  const AiBatchReviewDialog({super.key, required this.drafts});

  final List<TransactionRecord> drafts;

  @override
  State<AiBatchReviewDialog> createState() => _AiBatchReviewDialogState();
}

class _AiBatchReviewDialogState extends State<AiBatchReviewDialog> {
  late final _drafts = List<TransactionRecord>.of(widget.drafts);
  late final _selected = List<bool>.filled(_drafts.length, true);

  Future<void> _edit(int index) async {
    final edited = await showDialog<TransactionRecord>(
        context: context,
        builder: (_) => AiDraftEditor(draft: _drafts[index], editing: true));
    if (mounted && edited != null) setState(() => _drafts[index] = edited);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return AlertDialog(
      title: Text(s.reviewTransactions),
      content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _drafts.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Checkbox(
                      value: _selected[i],
                      onChanged: (v) =>
                          setState(() => _selected[i] = v ?? false)),
                  title: Text(_drafts[i].description.isEmpty
                      ? s.category(_drafts[i].category)
                      : _drafts[i].description),
                  subtitle: Text(
                      '${s.money(_drafts[i].amountCents)} · ${s.transactionType(_drafts[i].type)}\n${s.category(_drafts[i].category)} · ${s.formatDate(_drafts[i].date)}'),
                  trailing: IconButton(
                      tooltip: s.edit,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _edit(i)),
                ),
            ],
          ))),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.cancel)),
        FilledButton(
          onPressed: _selected.any((v) => v)
              ? () => Navigator.of(context).pop([
                    for (var i = 0; i < _drafts.length; i++)
                      if (_selected[i]) _drafts[i],
                  ])
              : null,
          child: Text(s.saveSelected),
        ),
      ],
    );
  }
}
