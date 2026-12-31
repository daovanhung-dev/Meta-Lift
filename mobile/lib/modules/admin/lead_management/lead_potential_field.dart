import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';

/// Chọn mức tiềm năng Lead và hiển thị an toàn giá trị ngoài hợp đồng API.
class LeadPotentialField extends StatelessWidget {
  const LeadPotentialField({
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// Các giá trị được backend chấp nhận khi tạo Lead.
  static const supportedValues = [
    'UNKNOWN',
    'HOT',
    'WARM',
    'COOL',
    'COLD',
    'NOT_INTERESTED',
  ];

  /// Kiểm tra giá trị có thuộc enum dùng chung với API Lead hay không.
  static bool isSupported(Object? value) =>
      value is String && supportedValues.contains(value);

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final isUnsupported = !isSupported(value);
    final displayValue = value.trim();
    final errorMessage = displayValue.isEmpty
        ? 'Chọn mức tiềm năng được hỗ trợ trước khi thêm Lead.'
        : 'Giá trị "$displayValue" chưa được hỗ trợ. Hãy chọn mức khác.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        MlPickerField<String>(
          key: key ?? const ValueKey('lead-potential-field'),
          label: 'Tiềm năng ban đầu',
          value: isUnsupported ? null : value,
          hint: isUnsupported
              ? (displayValue.isEmpty
                    ? 'Chưa chọn mức tiềm năng'
                    : 'Không hỗ trợ: $displayValue')
              : null,
          searchable: false,
          options: [
            for (final potential in supportedValues)
              MlPickerOption(
                value: potential,
                label: _potentialLabel(potential),
              ),
          ],
          onChanged: (nextValue) {
            if (nextValue != null) onChanged(nextValue);
          },
        ),
        if (isUnsupported) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Text(
              errorMessage,
              style: context.ml.typography.caption1.copyWith(
                color: context.ml.colors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

String _potentialLabel(String value) => switch (value) {
  'UNKNOWN' => 'Chưa đánh giá',
  'HOT' => 'Rất tiềm năng',
  'WARM' => 'Tiềm năng cao',
  'COOL' => 'Đang cân nhắc',
  'COLD' => 'Tiềm năng thấp',
  'NOT_INTERESTED' => 'Chưa quan tâm',
  _ => value,
};
