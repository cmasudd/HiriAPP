import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class DrawerComponent extends StatelessWidget {
  const DrawerComponent({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
        backgroundColor: AppColors.primaryColor,
        child:
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child:
            ListView(
              padding: EdgeInsets.zero,
              children: <Widget>[
                /*
            DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.blue,
              ),
              child: Text(
                'Hiri',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                ),
              ),
            ),
             */

                ListTile(
                  title: const Text( style: TextStyle(color: Colors.white), 'Dispositivo'),
                  onTap: () {
                    Navigator.pushNamed(context, '/dispositivo');
                  },
                ),
                ListTile(
                  title: const Text(style: TextStyle(color: Colors.white), 'Datos'),
                  onTap: () {
                    Navigator.pushNamed(context, '/datos');
                  },
                ),
                ListTile(
                  title: const Text(style: TextStyle(color: Colors.white), 'Ayuda'),
                  onTap: () {
                    Navigator.pushNamed(context, '/ayuda');
                  },
                ),
              ],
            ),
          ),
        )

    );
  }
}