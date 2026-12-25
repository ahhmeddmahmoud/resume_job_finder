import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/network/backend_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_status_banner.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import 'cv_texts.dart';

/// Tells the page that a suggestion is waiting for an answer, or was answered.
class CvSuggestionNotification extends Notification {
  const CvSuggestionNotification({required this.isWaiting});

  final bool isWaiting;
}

/// A text box that the AI can turn into English CV wording. The person decides
/// whether to use what it suggests.
class CvWordingField extends StatefulWidget {
  const CvWordingField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.buttonLabel,
    required this.onSuggest,
    this.isTextRequired = true,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final String buttonLabel;

  /// Gets the text in the box and the lines that were already suggested.
  final Future<List<String>> Function(String notes, List<String> avoid)
      onSuggest;

  /// False when the AI can write from the rest of the CV.
  final bool isTextRequired;

  @override
  State<CvWordingField> createState() => _CvWordingFieldState();
}

class _CvWordingFieldState extends State<CvWordingField> {
  List<String> _suggested = const [];
  final List<String> _seen = [];
  bool _isLoading = false;
  String? _error;

  Future<void> _suggest() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _error = null;
    });
    var suggested = _suggested;
    String? error;
    try {
      suggested = await widget.onSuggest(widget.controller.text.trim(), _seen);
      _seen.addAll(suggested);
    } on BackendException catch (exception) {
      error = exception.code;
    }
    if (!mounted) return;
    if (_suggested.isEmpty && suggested.isNotEmpty) {
      const CvSuggestionNotification(isWaiting: true).dispatch(context);
    }
    setState(() {
      _isLoading = false;
      _suggested = suggested;
      _error = error;
    });
  }

  void _answer({required bool useIt}) {
    if (useIt) widget.controller.text = _suggested.join('\n');
    const CvSuggestionNotification(isWaiting: false).dispatch(context);
    setState(() => _suggested = const []);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final text = widget.controller.text;
        final canSuggest = !widget.isTextRequired || text.trim().isNotEmpty;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(widget.label),
            const SizedBox(height: 10),
            TextField(
              controller: widget.controller,
              minLines: 4,
              maxLines: 12,
              keyboardType: TextInputType.multiline,
              textDirection: text.isEmpty ? null : textDirectionOf(text),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintMaxLines: 4,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              AppStatusBanner(message: cvErrorText(strings, _error!)),
            ],
            const SizedBox(height: 12),
            if (_suggested.isEmpty)
              OutlinedButton(
                onPressed: canSuggest && !_isLoading ? _suggest : null,
                child: _isLoading
                    ? const _SmallLoader()
                    : Text(widget.buttonLabel),
              )
            else
              ..._buildSuggestion(strings),
          ],
        );
      },
    );
  }

  List<Widget> _buildSuggestion(AppStrings strings) {
    return [
      SectionTitle(strings.tr('صياغة مقترحة', 'Suggested wording')),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.softNeutral(context),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, line) in _suggested.indexed) ...[
              if (index > 0) const SizedBox(height: 10),
              Text(
                line,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 15, height: 1.6),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 10),
      Text(
        strings.tr(
          'راجعها قبل ما تستخدمها. ولو فيها [ ] كمّلها بنفسك.',
          'Check it before you use it, and fill in any [ ] yourself.',
        ),
        style: TextStyle(fontSize: 13, color: AppColors.muted(context)),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: GradientPrimaryButton(
              label: strings.tr('استخدمها', 'Use it'),
              isAccent: true,
              onPressed: _isLoading ? null : () => _answer(useIt: true),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              onPressed: _isLoading ? null : _suggest,
              child: _isLoading
                  ? const _SmallLoader()
                  : Text(strings.tr('صياغة تانية', 'Try another')),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      TextButton(
        onPressed: _isLoading ? null : () => _answer(useIt: false),
        child: Text(strings.tr('سيب كلامي زي ما هو', 'Keep my text')),
      ),
    ];
  }
}

class _SmallLoader extends StatelessWidget {
  const _SmallLoader();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(strokeWidth: 2.4),
    );
  }
}
