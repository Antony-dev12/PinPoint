import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class RoleToggle extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const RoleToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _buildOption('student', 'Student'),
          _buildOption('lecturer', 'Lecturer'),
        ],
      ),
    );
  }

  Widget _buildOption(String role, String label) {
    final isSelected = value == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(role),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected ? [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))
            ] : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primary : AppColors.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
