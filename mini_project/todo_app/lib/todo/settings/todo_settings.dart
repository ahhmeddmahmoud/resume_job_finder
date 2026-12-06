class TodoSettings {
  const TodoSettings({this.languageCode = 'ar', this.isDarkMode = false});

  final String languageCode;
  final bool isDarkMode;

  bool get isArabic => languageCode == 'ar';
}
