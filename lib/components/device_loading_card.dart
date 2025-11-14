import 'package:flutter/material.dart';
import 'base_card.dart';
import '../utils/app_colors.dart';
import 'custom_button.dart';
class DeviceLoadingCard extends StatelessWidget {
  final String title;
  final String logInfo;
  final VoidCallback onPressDesconectar;

  const DeviceLoadingCard({
    super.key,
    required this.title,
    required this.logInfo,
    required this.onPressDesconectar,
  });

  @override
  Widget build(BuildContext context) {
    return BaseCard(cardTitle: title, cardIcon: Icons.info_outline, body: [
      Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 16),
          const CircularProgressIndicator(color: AppColors.accentColor,), // Spinner de carga
          const SizedBox(height: 16), // Espaciado entre el spinner y el mensaje
          Text(
            logInfo,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.accentColor,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center, // Centrar el texto
          ),
        ],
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
        ),
      ),
    ]);
  }
}