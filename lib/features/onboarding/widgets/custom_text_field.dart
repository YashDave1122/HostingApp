import 'package:flutter/material.dart';
import 'package:pre_dashboard/shared/theme/app_colors.dart';
import 'package:pre_dashboard/shared/theme/app_text_styles.dart';

class CustomTextField extends StatelessWidget {
  final String hintText;
  final int maxLines;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final String value;

  const CustomTextField({
    Key? key,
    required this.hintText,
    required this.maxLines,
    required this.maxLength,
    required this.onChanged,
    required this.value,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.disabled,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        onChanged: onChanged,
        controller: TextEditingController(text: value)
          ..selection = TextSelection.collapsed(offset: value.length),
        maxLines: maxLines,
        maxLength: maxLength,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
          counterText: '',
        ),
        style: AppTextStyles.bodyLarge,
      ),
    );
  }
}