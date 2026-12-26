import 'package:flutter/material.dart';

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
    final invalidLabel = displayValue.isEmpty
        ? 'Chưa chọn mức tiềm năng'
        : 'Không hỗ trợ: $displayValue';
    final errorMessage = displayValue.isEmpty
        ? 'Chọn mức tiềm năng được hỗ trợ trước khi thêm Lead.'
        : 'Giá trị "$displayValue" chưa được hỗ trợ. Hãy chọn mức khác.';

    return DropdownButtonFormField<String>(
      key: key ?? const ValueKey('lead-potential-field'),
      initialValue: value,
      decoration: InputDecoration(
        labelText: 'Tiềm năng ban đầu',
        errorText: isUnsupported ? errorMessage : null,
        errorMaxLines: 2,
      ),
      items: [
        if (isUnsupported)
          DropdownMenuItem<String>(
            value: value,
            enabled: false,
            child: Text(invalidLabel),
          ),
        for (final potential in supportedValues)
          DropdownMenuItem<String>(
            value: potential,
            child: Text(_potentialLabel(potential)),
          ),
      ],
      onChanged: (nextValue) {
        if (nextValue != null) onChanged(nextValue);
      },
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
