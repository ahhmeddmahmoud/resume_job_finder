import 'package:material_ui/material_ui.dart';

import 'brand_widgets.dart';

/// [BrandTopBar] as an app bar, for pages that need one.
class AppHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const AppHeaderBar({super.key, required this.title});

  final String title;

  static const double _height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: false,
      toolbarHeight: _height,
      titleSpacing: 0,
      title: BrandTopBar(title: title),
    );
  }
}
