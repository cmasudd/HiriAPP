import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../components/drawer_component.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  _HelpPageState createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  String appVersion = 'Cargando versión...';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    String version = await getAppVersion();
    setState(() {
      appVersion = version; // Actualiza la versión obtenida
    });
  }

  Future<String> getAppVersion() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    String version = packageInfo.version; // Versión principal
    return 'Versión: $version';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayuda'),
        surfaceTintColor: Colors.white,
      ),
      drawer: const DrawerComponent(),
      backgroundColor: AppColors.backgroundColor,
      body: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 20.0),
        child: ListView(
          children: [
            const Text(
              'Cómo utilizar la aplicación',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Paso 1: Seleccionar o Crear una Actividad',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Primero, selecciona una actividad existente desde la lista o crea una nueva actividad para iniciar el monitoreo.',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
            const SizedBox(height: 20),
            const Text(
              'Paso 2: Conectar a los Dispositivos Bluetooth',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Presiona el botón "Conectar" para buscar dispositivos Bluetooth con el nombre "HIRI". Aparecerá una lista de dispositivos disponibles.',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
            const SizedBox(height: 20),
            const Text(
              'Paso 3: Seleccionar Dispositivos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Selecciona todos los dispositivos "HIRI" a los que deseas conectarte de la lista que se muestra y presiona "Aceptar".',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
            const SizedBox(height: 20),
            const Text(
              'Paso 4: Visualizar Datos de los Dispositivos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Para cada dispositivo HIRI conectado, se mostrará una tarjeta con los valores actuales de temperatura, humedad y PM2.5. Los datos se actualizarán en tiempo real.',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
            const SizedBox(height: 20),
            const Text(
              'Paso 5: Sincronización de Datos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Todos los datos se envían automáticamente al servidor remoto. En caso de no tener conexión a internet, los datos se almacenan localmente y se sincronizarán cuando la conexión esté disponible.',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),

            const SizedBox(height: 40),
            const Divider(color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'Información de Contacto',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Si necesitas ayuda adicional, puedes contactarnos a través de los siguientes medios:',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
            const SizedBox(height: 20),
            const Row(
              children: [
                Icon(Icons.email, color: Colors.blue),
                SizedBox(width: 10),
                Text(
                  'cmas@udd.cl',
                  style: TextStyle(fontSize: 16, color: Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 40),
            const Divider(color: Colors.grey), // Separador
            const SizedBox(height: 10),
            Center(
              child: Text(
                appVersion, // Aquí agregas la versión de la app
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
