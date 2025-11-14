import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:csv/csv.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:open_file/open_file.dart';
import '../utils/app_colors.dart';
import '../components/drawer_component.dart';
import '../components/custom_button.dart';
import '../utils/database_repository.dart';
import '../components/dialog_helper.dart';

class DataPage extends StatefulWidget {
  const DataPage({super.key});

  @override
  _DataPage createState() => _DataPage();
}

class _DataPage extends State<DataPage> {
  final DatabaseHelper dbHelper = DatabaseHelper();
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  @override
  void initState() {
    super.initState();
    dbHelper.updateStreamTable(); // Carga los datos iniciales al iniciar el widget
    _initializeNotifications();
  }

  Future<void> _initializeNotifications() async {
    const AndroidInitializationSettings androidInitializationSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
    InitializationSettings(android: androidInitializationSettings);

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          OpenFile.open(response.payload); // Abre el archivo si se presiona la notificación
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Datos'),
      ),
      drawer: const DrawerComponent(),
      backgroundColor: AppColors.backgroundColor, // Drawer integrado en la página
      body: Padding(
        padding: const EdgeInsets.all(16.0), // Espaciado alrededor del contenido
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Scroll horizontal y vertical para la tabla
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: dbHelper.stream, // Escucha el stream
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('No hay datos disponibles'));
                  }
                  final tableData = snapshot.data!;

                  return Scrollbar(
                    thumbVisibility: true, // Asegura que la barra de scroll sea visible
                    child: SingleChildScrollView(
                      primary: true,
                      scrollDirection: Axis.vertical,
                      child: SingleChildScrollView(
                        primary: false,
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('ID')),
                            DataColumn(label: Text('Sesión')),
                            DataColumn(label: Text('Fecha/Hora')),
                            DataColumn(label: Text('Latitud')),
                            DataColumn(label: Text('Longitud')),
                            DataColumn(label: Text('Batería')),
                            DataColumn(label: Text('PM2.5')),
                            DataColumn(label: Text('Humedad')),
                            DataColumn(label: Text('Temperatura')),
                            DataColumn(label: Text('Sesión Válida')),
                            DataColumn(label: Text('Esta en Cache')),
                          ],
                          rows: tableData.map((row) {
                            return DataRow(cells: [
                              DataCell(Text(row['id'].toString())),
                              DataCell(Text(row['id_sesion'].toString())),
                              DataCell(Text(row['timestamp'].toString())),
                              DataCell(Text(row['latitud'].toString())),
                              DataCell(Text(row['longitud'].toString())),
                              DataCell(Text(row['bateria'].toString())),
                              DataCell(Text(row['pm25'].toString())),
                              DataCell(Text(row['humedad'].toString())),
                              DataCell(Text(row['temperatura'].toString())),
                              DataCell(Text(row['sesion_valida'].toString())),
                              DataCell(Text(row['es_cache'].toString())),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
                  );
                },
              ),
            )
            ,
            const SizedBox(height: 30), // Espaciado entre la tabla y el botón
            CustomButton(
                color: AppColors.primaryColor,
                icon: Icons.download,
                text: 'Descargar CSV',
                fillWidth: false,
                onPressed: exportToCsv
            ),
            const SizedBox(height: 30), // Espaciado entre la tabla y el botón
            CustomButton(
                color: AppColors.primaryColor,
                icon: Icons.delete,
                text: 'Borrar Cache',
                fillWidth: false,
                onPressed: deleteData
            ),
            const SizedBox(height: 30), // Espaciado entre la tabla y el botón
          ],
        ),
      ),
    );
  }
  Future<void> deleteData() async {
    try{
      DialogHelper.baseDialog(context, "Eliminar Caché", [
        const Text("¿Estas seguro que deseas eliminar los datos?")
      ], () async {
        await dbHelper.deleteAllData();
        Navigator.of(context).pop();
      });
    } catch(e){
      Fluttertoast.showToast(msg: "Error: No se han eliminado los datos.");
    }
  }

  Future<void> exportToCsv() async {
    try {
      const AndroidNotificationDetails progressNotificationDetails =
      AndroidNotificationDetails(
        'progress_channel',
        'Progreso de Descarga',
        channelDescription: 'Notifica el progreso de la descarga',
        showProgress: true,
        indeterminate: true,
        ongoing: true,
        icon: null
      );

      const NotificationDetails notificationDetails = NotificationDetails(android: progressNotificationDetails);

      await flutterLocalNotificationsPlugin.show(
        0,
        'Exportando',
        'Generando archivo CSV...',
        notificationDetails,
      );
      final List<Map<String, dynamic>> data = await dbHelper.getAllData();
      List<List<dynamic>> rows = [];
      rows.add(['ID', 'Sesión', 'Fecha/Hora', 'Latitud', 'Longitud', 'Batería', 'PM2.5', 'Humedad', 'Temperatura', 'Sesión Válida', 'Esta en Cache']);

      for (var row in data) {
        rows.add([row['id'], row['id_sesion'], row['timestamp'], row['latitud'], row['longitud'], row['bateria'], row['pm25'], row['humedad'], row['temperatura'], row['sesion_valida'], row['es_cache']]);
      }

      String csv = const ListToCsvConverter().convert(rows);
      final List<int> csvBytes = utf8.encode('\uFEFF$csv');

      final Directory? directory = await getDownloadsDirectory();
      if(directory != null){
        final String path = '${directory.path}/datos.csv';

        final File file = File(path);
        await file.writeAsBytes(csvBytes);

        const AndroidNotificationDetails completedNotificationDetails =
        AndroidNotificationDetails(
          'completed_channel',
          'Descarga Completa',
          channelDescription: 'Notifica cuando la descarga se haya completado',
          autoCancel: true,
        );

        const NotificationDetails completedDetails =
        NotificationDetails(android: completedNotificationDetails);

        await flutterLocalNotificationsPlugin.show(
          0,
          'Exportación Completa',
          'Archivo CSV guardado correctamente.',
          completedDetails,
          payload: path,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Archivo CSV guardado en: $path')),
        );
      } else{
        const SnackBar(content: Text('No se ha podido guardar el archivo'));
      }
      } catch (e) {
      const AndroidNotificationDetails errorNotificationDetails =
      AndroidNotificationDetails(
        'error_channel',
        'Error en la Descarga',
        channelDescription: 'Notifica si ocurre un error durante la descarga',
        autoCancel: true,
      );

      const NotificationDetails errorDetails =
      NotificationDetails(android: errorNotificationDetails);

      await flutterLocalNotificationsPlugin.show(
        0,
        'Error',
        'Ocurrió un error al exportar los datos.',
        errorDetails,
      );
    }
  }
}
