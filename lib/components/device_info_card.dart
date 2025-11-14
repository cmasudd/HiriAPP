import 'package:flutter/material.dart';
import 'base_card.dart';
import '../utils/app_colors.dart';
import 'custom_button.dart';

class DeviceInfoCard extends StatelessWidget {
  final String title;
  final List<List<String>> deviceInfo;
  final VoidCallback onPressDesconectar;

  const DeviceInfoCard({
    super.key,
    required this.title,
    required this.deviceInfo,
    required this.onPressDesconectar,
  });

  @override
  Widget build(BuildContext context) {
    return BaseCard(cardTitle: title, cardIcon: Icons.info_outline, body: [
      Column(
        children: deviceInfo
            .map((List<String> items) => gridItem(items[0], items[1]))
            .toList(), //List.generate(6, (index) => gridItem(index)),
      ),
      const SizedBox(height: 30),
      Center(
          child: CustomButton(
            onPressed: () {
              onPressDesconectar();
            },
            color: AppColors.secondaryColor,
            text: "Desconectar",
            fillWidth: true,
            textColor: AppColors.primaryColor,
          )),
    ]);
  }

  Widget gridItem(String itemName, String itemValue) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          itemName,
          style: const TextStyle(
            fontSize: 18,
            color: AppColors.accentColor,
          ),
        ),
        Text(
          itemValue,
          style: const TextStyle(
            fontSize: 18,
            color: AppColors.accentColor,
          ),
        ),
      ],
    );
  }
}