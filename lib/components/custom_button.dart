import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class CustomButton extends StatelessWidget {
  final VoidCallback onPressed;
  final Color color;
  final IconData? icon;
  final String text;
  final Color textColor;
  final bool enabled;
  final bool fillWidth;

  const CustomButton(
      {super.key, required this.onPressed,
        required this.color,
        this.icon,
        required this.text,
        this.textColor = Colors.white,
        this.enabled = true,
        this.fillWidth = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? color : AppColors.secondaryColor,
      borderRadius: BorderRadius.circular(8.0),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(8.0),
        splashColor: Colors.white.withAlpha(100),
        highlightColor: Colors.white.withAlpha(150),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Row(
            mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) Icon(icon, color: Colors.white),
              const SizedBox(width: 8),
              Text(text,
                  style: TextStyle(
                      color: enabled ? textColor : Colors.grey, fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}