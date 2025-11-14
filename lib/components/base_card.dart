import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class BaseCard extends StatelessWidget {
  final String cardTitle;
  final IconData? cardIcon;
  final List<Widget> body;

  const BaseCard({super.key,
    required this.cardTitle,
    this.cardIcon,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 4.0,
      margin: const EdgeInsets.all(30.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  cardTitle,
                  style: const TextStyle(
                    fontSize: 30,
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (cardIcon != null)
                  Icon(
                    cardIcon,
                    color: AppColors.primaryColor,
                  ),
              ],
            ),
            const SizedBox(height: 15),
            ...body,
          ],
        ),
      ),
    );
  }
}