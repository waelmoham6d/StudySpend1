import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/app_strings.dart';
import '../../models/transaction_record.dart';
import '../../state/finance_controller.dart';
import 'ai_extraction.dart';
import 'ai_service.dart';
import 'ai_review_dialogs.dart';

class AiQuickAddScreen extends StatefulWidget {
  const AiQuickAddScreen({super.key});

  @override
  State<AiQuickAddScreen> createState() => _AiQuickAddScreenState();
}

class _AiQuickAddScreenState extends State<AiQuickAddScreen> {
  final _input = TextEditingController();
  final _service = AiService();
  final _picker = ImagePicker();
  final _speech = stt.SpeechToText();
  bool _busy = false;
  bool _listening = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    _speech.cancel();
    super.dispose();
  }

  bool get _ar => AppStrings.of(context).isArabic;

  Future<void> _run(Future<List<AiExtraction>> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final results = await action();
      if (mounted && results.isNotEmpty) await _review(results);
    } on CommittedRefreshException {
      if (mounted) {
        _input.clear();
        setState(() => _error = _ar
            ? 'تم الحفظ. حدّث قائمة المعاملات لعرضها.'
            : 'Saved. Refresh transactions to see them.');
      }
    } catch (error) {
      if (mounted) setState(() => _error = _friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(Object error) {
    final raw = error.toString();
    if (raw.contains('not configured')) {
      return _ar
          ? 'خادم الذكاء الاصطناعي غير مضبوط. شغّل الخادم وحدد AI_PROXY_URL.'
          : 'AI proxy is not configured. Start the server and set AI_PROXY_URL.';
    }
    if (error is FormatException) {
      return _ar
          ? 'اكتب وصفًا أوضح للمعاملة وحاول تاني.'
          : 'Add more detail and try again.';
    }
    if (raw.contains('SocketException') ||
        raw.contains('ClientException') ||
        raw.contains('Timeout')) {
      return _ar
          ? 'مفيش اتصال بالخادم. راجع الإنترنت وحاول تاني.'
          : 'Could not reach the server. Check your connection and retry.';
    }
    return raw.replaceFirst('Bad state: ', '');
  }

  Future<void> _startVoice() async {
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted) setState(() => _listening = status == 'listening');
        },
        onError: (error) {
          if (mounted) {
            setState(() {
              _listening = false;
              _error = error.errorMsg;
            });
          }
        },
      );
      if (!available) {
        setState(() => _error = _ar
            ? 'التسجيل الصوتي غير متاح على الجهاز.'
            : 'Speech recognition is not available.');
        return;
      }
      setState(() {
        _error = null;
        _listening = true;
      });
      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(
          localeId: _ar ? 'ar_EG' : 'en_US',
          partialResults: true,
          cancelOnError: true,
        ),
        onResult: (result) {
          _input.text = result.recognizedWords;
          _input.selection =
              TextSelection.collapsed(offset: _input.text.length);
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _listening = false;
          _error = _friendlyError(error);
        });
      }
    }
  }

  Future<void> _scan(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
          source: source, imageQuality: 82, maxWidth: 1800);
      if (image == null || !mounted) return;
      final path = image.path.toLowerCase();
      final mime = path.endsWith('.png')
          ? 'image/png'
          : path.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      await _run(() async =>
          [await _service.extractReceipt(await image.readAsBytes(), mime)]);
    } catch (error) {
      if (mounted) setState(() => _error = _friendlyError(error));
    }
  }

  Future<void> _chooseReceipt() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
          child: Wrap(children: [
        ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(_ar ? 'الكاميرا' : 'Camera'),
            onTap: () => Navigator.pop(context, ImageSource.camera)),
        ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(_ar ? 'المعرض' : 'Gallery'),
            onTap: () => Navigator.pop(context, ImageSource.gallery)),
      ])),
    );
    if (source != null) await _scan(source);
  }

  Future<void> _review(List<AiExtraction> extractions) async {
    final drafts = extractions.map((e) => e.toDraft()).toList();
    List<TransactionRecord>? selected;
    if (drafts.length == 1) {
      final draft = await showDialog<TransactionRecord>(
          context: context, builder: (_) => AiDraftEditor(draft: drafts.first));
      if (draft != null) selected = [draft];
    } else {
      selected = await showDialog<List<TransactionRecord>>(
          context: context,
          builder: (_) => AiBatchReviewDialog(drafts: drafts));
    }
    if (!mounted || selected == null || selected.isEmpty) return;
    final controller = context.read<FinanceController>();
    if (selected.length == 1) {
      await controller.add(selected.first);
    } else {
      await controller.addBatch(selected);
    }
    if (mounted) {
      _input.clear();
      final s = AppStrings.of(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
        selected.length == 1
            ? (_ar ? 'تم حفظ المعاملة.' : 'Transaction saved.')
            : s.transactionsSaved,
      )));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(strings.aiSubtitle, style: theme.textTheme.bodyLarge),
      const SizedBox(height: 18),
      TextField(
          controller: _input,
          minLines: 3,
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
              labelText: _ar ? 'وصف المعاملة' : 'Describe the transaction',
              hintText: _ar
                  ? 'مثال: صرفت ١٥٠ جنيه بنزين امبارح'
                  : 'Example: Spent 150 EGP on fuel yesterday',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                  tooltip: _listening
                      ? (_ar ? 'إيقاف التسجيل' : 'Stop listening')
                      : strings.voiceInput,
                  onPressed: _busy
                      ? null
                      : () => _listening ? _speech.stop() : _startVoice(),
                  icon: Icon(_listening
                      ? Icons.stop_circle_outlined
                      : Icons.mic_none_rounded)))),
      const SizedBox(height: 12),
      FilledButton.icon(
          onPressed: _busy
              ? null
              : () => _run(() => _service.extractText(_input.text)),
          icon: const Icon(Icons.auto_awesome),
          label: Text(strings.aiExtract)),
      const SizedBox(height: 8),
      OutlinedButton.icon(
          onPressed: _busy ? null : _chooseReceipt,
          icon: const Icon(Icons.document_scanner_outlined),
          label: Text(strings.scanReceipt)),
      const SizedBox(height: 8),
      if (_busy) ...[
        const SizedBox(height: 20),
        const Center(child: CircularProgressIndicator()),
        Center(
            child: Padding(
                padding: const EdgeInsets.all(8), child: Text(strings.loading)))
      ],
      if (_error != null) ...[
        const SizedBox(height: 12),
        Card(
            color: theme.colorScheme.errorContainer,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_error!,
                    style:
                        TextStyle(color: theme.colorScheme.onErrorContainer))))
      ],
      const SizedBox(height: 16),
      Text(
          _ar
              ? 'النتيجة بتظهر للمراجعة قبل ما تتحفظ. معاملاتك بتفضل محفوظة على الجهاز.'
              : 'You review every result before saving. Transactions remain stored on your device.',
          style: theme.textTheme.bodySmall),
    ]);
  }
}
