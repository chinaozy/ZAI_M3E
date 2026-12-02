import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/m3e_theme.dart';

class AppColor {
  static ColorScheme get colorSchemeLight => M3EThemeBuilder.buildM3ETheme(
        brightness: Brightness.light,
      ).colorScheme;

  static ColorScheme get colorSchemeDark => M3EThemeBuilder.buildM3ETheme(
        brightness: Brightness.dark,
      ).colorScheme;

  static const Color backgroundColor = Color(0xfffafafa);
  static const Color backgroundColorDark = Color(0xff121212);
  static const Color black333 = Color(0xff333333);
  static const Color greyf0f0f0 = Color(0xfff0f0f0);

  static const List<String> novelThemeNames = [
    '羊皮纸',
    '月光白',
    '护眼绿',
    '暖灰夜',
    '纯黑夜',
  ];

  static Map<int, List<Color>> novelThemes = {
    0: [
      const Color.fromRGBO(245, 239, 217, 1),
      const Color(0xff301e1b),
    ],
    1: [
      const Color.fromRGBO(248, 247, 252, 1),
      black333,
    ],
    2: [
      const Color.fromRGBO(192, 237, 198, 1),
      Colors.black,
    ],
    3: [
      const Color(0xff3b3a39),
      const Color.fromRGBO(230, 230, 230, 1),
    ],
    4: [
      Colors.black,
      const Color.fromRGBO(200, 200, 200, 1),
    ],
  };

  static ColorScheme m3eSeedScheme({
    required Brightness brightness,
    Color seedColor = const Color(M3EThemeBuilder.defaultSeedColorValue),
    M3EColorVariant variant = M3EColorVariant.expressive,
  }) {
    return M3EThemeBuilder.buildM3ETheme(
      brightness: brightness,
      seedColor: seedColor,
      variant: variant,
    ).colorScheme;
  }
}
