import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_strings.dart';
import '../../core/category_style.dart';
import '../../models/spend_category.dart';
import '../../models/transaction_record.dart';
import '../../models/transaction_type.dart';
import '../../state/finance_controller.dart';
import '../../utils/transaction_amount.dart';
import '../../widgets/app_card.dart';
import '../../widgets/info_banner.dart';
import 'transaction_controls.dart';

/// Push on a MaterialPageRoute<bool>. True means a write was committed.
/// The default constructor creates a new record or edits a persisted record.
/// Prefill is a separate mode and never carries an id or triggers a write.
class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({super.key, this.existing})
      : draft = false,
        amountCents = null,
        type = null,
        category = null,
        date = null,
        description = null;

  const TransactionFormScreen.prefilled({
    super.key,
    this.amountCents,
    this.type,
    this.category,
    this.date,
    this.description,
  })  : existing = null,
        draft = true;

  final TransactionRecord? existing;
  final bool draft;
  final int? amountCents;
  final TransactionType? type;
  final SpendCategory? category;
  final DateTime? date;
  final String? description;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _form = GlobalKey<FormState>();
  final _top = GlobalKey();
  final _categoryKey = GlobalKey();
  final _dateKey = GlobalKey();
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late TransactionType _type;
  SpendCategory? _category;
  DateTime? _date;
  late final Object _initial;
  bool _busy = false;
  bool _leaving = false;
  bool _attempted = false;
  bool _incompatible = false;
  String? _failure;

  bool get _editing => widget.existing != null;
  Object get _snapshot => (
        parseAmountCents(_amount.text) ?? _amount.text.trim(),
        _type,
        _category,
        _date,
        _description.text.trim(),
      );

  @override
  void initState() {
    super.initState();
    final old = widget.existing;
    final cents = old?.amountCents ?? widget.amountCents;
    _amount = TextEditingController(text: cents == null ? '' : editableAmount(cents));
    _description = TextEditingController(text: old?.description ?? widget.description);
    _type = old?.type ?? widget.type ?? TransactionType.expense;
    _category = old?.category ?? widget.category;
    _incompatible = _category != null && !_category!.supports(_type);
    if (_incompatible) _category = null;
    final date = old?.date ?? widget.date ?? DateTime.now();
    // isoDate in the shared model stores the year without left padding.
    if (date.year >= 1000 && date.year <= 9999) _date = dateOnly(date);
    _initial = _snapshot;
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_busy || _leaving) return;
    _leaving = true;
    FocusScope.of(context).unfocus();
    final s = AppStrings.of(context);
    final leave = _initial == _snapshot ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                scrollable: true,
                title: Text(s.discardTitle),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(s.cancel),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(s.discard),
                  ),
                ],
              ),
            ) == true;
    _leaving = false;
    if (leave && mounted && !_busy) Navigator.pop(context, false);
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(1000),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && picked != null) setState(() => _date = dateOnly(picked));
  }

  void _showField(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = key.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: .15);
    });
  }

  String? _validateAmount(String? input) {
    final s = AppStrings.of(context);
    final cents = parseAmountCents(input ?? '');
    if (cents == null) return s.invalidAmount;
    if (!fitsTotal(context.read<FinanceController>().transactions, _type,
        additional: cents, replacingId: widget.existing?.id)) {
      return s.totalLimit;
    }
    return null;
  }

  Future<void> _submit({bool deleting = false}) async {
    if (_busy || _leaving) return;
    FocusScope.of(context).unfocus();
    final old = widget.existing;
    final controller = context.read<FinanceController>();
    final s = AppStrings.of(context);
    if (controller.isLoading || controller.isWriting || controller.error != null) return;
    if (_editing && old?.id == null) {
      setState(() => _failure = s.saveFailed);
      return;
    }
    if (deleting) {
      if (old?.id == null) return;
      _leaving = true;
      final confirmed = await confirmDeletion(context, old!);
      _leaving = false;
      if (!mounted || !confirmed) return;
    } else {
      setState(() {
        _attempted = true;
        _failure = null;
      });
      final valid = _form.currentState!.validate();
      if (!valid || _category?.supports(_type) != true || _date == null) {
        _showField(!valid ? _top : _category == null ? _categoryKey : _dateKey);
        return;
      }
    }

    setState(() {
      _busy = true;
      _failure = null;
    });
    var message = deleting ? s.deleted : s.saved;
    try {
      if (deleting) {
        await controller.delete(old!.id!);
      } else {
        final record = TransactionRecord(
          id: old?.id,
          amountCents: parseAmountCents(_amount.text)!,
          type: _type,
          category: _category!,
          date: dateOnly(_date!),
          description: _description.text.trim(),
          createdAt: old?.createdAt ?? DateTime.now(),
        );
        if (old == null) {
          await controller.add(record);
        } else {
          await controller.update(record);
        }
      }
    } on CommittedRefreshException {
      message = s.refreshAfterWrite;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = deleting ? s.deleteFailed : s.saveFailed;
      });
      _showField(_top);
      return;
    }
    if (!mounted) return;
    transactionNotice(context, message);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final controller = context.watch<FinanceController>();
    final active = !_busy && !controller.isLoading &&
        !controller.isWriting && controller.error == null;
    final selected = _category;
    final problem = TextStyle(color: theme.colorScheme.error);
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (popped, result) {
        if (!popped) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _leave),
          title: Text(_editing ? s.editTransaction : s.newTransaction),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _busy,
            child: Form(
              key: _form,
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(key: _top),
                    if (controller.error != null)
                      InfoBanner(
                        kind: BannerKind.error,
                        message: s.errorBody,
                        actionLabel: s.retry,
                        onAction: controller.refresh,
                      ),
                    if (_failure != null)
                      InfoBanner(kind: BannerKind.error, message: _failure!),
                    if (widget.draft)
                      InfoBanner(message: s.checkDraft),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('amount'),
                      controller: _amount,
                      textDirection: TextDirection.ltr,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.done,
                      validator: _validateAmount,
                      autovalidateMode: _attempted
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      style: theme.textTheme.headlineSmall,
                      decoration: InputDecoration(
                        labelText: s.amountLabel,
                        hintText: '0.00',
                        suffixIcon: Center(
                          widthFactor: 1.4,
                          heightFactor: 1,
                          child: Text(s.currency, style: theme.textTheme.titleSmall),
                        ),
                        errorMaxLines: 5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(s.typeLabel, style: theme.textTheme.titleSmall),
                          const SizedBox(height: 8),
                          TypeChoices(
                            value: _type,
                            onChanged: (type) {
                              if (type == null || type == _type) return;
                              setState(() {
                                _type = type;
                                if (_category?.supports(type) != true) _category = null;
                                _incompatible = false;
                              });
                              if (_attempted) _form.currentState!.validate();
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(s.categoryLabel, key: _categoryKey, style: theme.textTheme.titleSmall),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            key: const ValueKey('category'),
                            icon: selected == null
                                ? const Icon(Icons.category_outlined)
                                : Icon(categoryStyle(selected).icon, color: categoryStyle(selected).color),
                            label: Text(selected == null ? s.selectCategory : s.category(selected)),
                            onPressed: () => pickCategory(
                              context,
                              type: _type,
                              selected: selected,
                              onChanged: (value) => setState(() {
                                _category = value;
                                _incompatible = false;
                              }),
                            ),
                          ),
                          if ((_attempted || _incompatible) && selected == null)
                            Text(s.chooseCategory, style: problem),
                          const SizedBox(height: 16),
                          Text(s.dateLabel, key: _dateKey, style: theme.textTheme.titleSmall),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            key: const ValueKey('date'),
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(_date == null ? s.chooseDate : s.formatDate(_date!)),
                            onPressed: _pickDate,
                          ),
                          if (_attempted && _date == null) Text(s.chooseDate, style: problem),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('description'),
                      controller: _description,
                      minLines: 2,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        labelText: '${s.descriptionLabel} (${s.optional})',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_busy || controller.isLoading)
                      LinearProgressIndicator(semanticsLabel: s.loading),
                    FilledButton.icon(
                      key: const ValueKey('save'),
                      onPressed: active ? () => _submit() : null,
                      icon: const Icon(Icons.check_rounded),
                      label: Text(s.saveTransaction),
                    ),
                    if (widget.existing?.id != null) ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      TextButton.icon(
                        key: const ValueKey('delete'),
                        style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                        onPressed: active ? () => _submit(deleting: true) : null,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(s.delete),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
