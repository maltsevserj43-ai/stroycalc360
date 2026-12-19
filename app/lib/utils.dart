import 'package:flutter/material.dart';

String formatNum(num value) {
  final str = value.toStringAsFixed(0);
  return str.replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (Match m) => '${m[1]} ',
  );
}

bool isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Приглушённый фон цветной плашки (для карточек «Стены», «Работы» и т.п.)
Color adaptTint(BuildContext context, MaterialColor base) {
  return isDark(context) ? base.shade900.withOpacity(0.35) : base.shade50;
}

/// Цвет текста/иконки на цветной плашке
Color adaptOnTint(BuildContext context, MaterialColor base) {
  return isDark(context) ? base.shade100 : base.shade900;
}

/// Цвет рамки цветной плашки
Color adaptTintBorder(BuildContext context, MaterialColor base) {
  return isDark(context) ? base.shade700 : base.shade200;
}

/// Серая карточка («Ваша прибыль» и т.п.)
Color adaptNeutralBg(BuildContext context) {
  return isDark(context) ? const Color(0xFF1E1E1E) : Colors.grey.shade100;
}

Color adaptNeutralBorder(BuildContext context) {
  return isDark(context) ? Colors.grey.shade700 : Colors.grey.shade400;
}

Color adaptNeutralFg(BuildContext context) {
  return isDark(context) ? Colors.grey.shade400 : Colors.grey.shade700;
}

/// Для подписей/второстепенного текста
Color adaptSecondaryText(BuildContext context) {
  return isDark(context) ? Colors.grey.shade400 : Colors.grey.shade600;
}

/// Для «зелёных» акцентов (прибыль и т.п.)
Color adaptGreen(BuildContext context) {
  return isDark(context) ? Colors.green.shade300 : Colors.green.shade700;
}