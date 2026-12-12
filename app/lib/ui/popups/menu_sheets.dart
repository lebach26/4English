import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';

/// RV-01 · menu Kiểu thẻ (tấm trượt nhỏ từ nút ⋯)
///
/// Hệ thống thiết kế 0.3.1, thành phần `ReviewCard`:
///
/// > Tấm trượt nhỏ: tiêu đề "Kiểu thẻ", hai lựa chọn radio Theo câu (mặc
/// > định), Theo từ; đổi có hiệu lực từ thẻ kế tiếp, nhớ cho các lượt sau
/// > (YC-5.5).
///
/// Đổi kiểu thẻ qua nút ⋯ của LƯỢT Gặp lại, không qua nút trên từng thẻ.
class CardTypeMenuSheet extends StatelessWidget {
  const CardTypeMenuSheet({
    required this.isBySentence,
    required this.onChanged,
    super.key,
  });

  final bool isBySentence;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: S.current.rvMenuCardType,
      child: Column(
        children: [
          ChoiceRow(
            label: S.current.rvMenuBySentence,
            isSelected: isBySentence,
            onTap: () {
              onChanged(true);
              Navigator.of(context).pop();
            },
          ),
          ChoiceRow(
            label: S.current.rvMenuByWord,
            isSelected: !isBySentence,
            onTap: () {
              onChanged(false);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
