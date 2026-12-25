import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import 'cv_wording_field.dart';

/// The frame of every CV builder screen: title, content and one main button.
///
/// The button hides while a suggestion waits for an answer, so that nobody
/// leaves the page and loses it by mistake.
class CvPageFrame extends StatefulWidget {
  const CvPageFrame({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.buttonLabel,
    this.onPressed,
    this.isLoading = false,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;
  final String? buttonLabel;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  State<CvPageFrame> createState() => _CvPageFrameState();
}

class _CvPageFrameState extends State<CvPageFrame> {
  int _waitingSuggestions = 0;

  bool _onSuggestion(CvSuggestionNotification notification) {
    setState(() => _waitingSuggestions += notification.isWaiting ? 1 : -1);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: plainOverlayStyle(context),
        child: SafeArea(
          child: Column(
            children: [
              BrandTopBar(title: widget.title, trailing: widget.trailing),
              Expanded(
                child: NotificationListener<CvSuggestionNotification>(
                  onNotification: _onSuggestion,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: widget.children,
                    ),
                  ),
                ),
              ),
              if (widget.buttonLabel != null && _waitingSuggestions == 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: GradientPrimaryButton(
                    label: widget.buttonLabel!,
                    isAccent: true,
                    isLoading: widget.isLoading,
                    onPressed: widget.onPressed,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
