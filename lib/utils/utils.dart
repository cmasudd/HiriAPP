import 'dart:convert';
import 'package:http/http.dart' as http;
import 'database_repository.dart';
import 'package:geolocator/geolocator.dart';
import 'package:logger/logger.dart';

final logger = getSimpleLogger();

class SimpleLogPrinter extends LogPrinter {
  @override
  List<String> log(LogEvent event) {
    final String message = event.message;
    return [message];
  }
}

Logger getSimpleLogger() {
  return Logger(
    printer: SimpleLogPrinter(),
    output: ConsoleOutput(),
    level: Level.debug,
  );
}

Future<void> deleteData(int dataIdx) async {
  final DatabaseHelper dbHelper = DatabaseHelper();
  dbHelper.deleteData(dataIdx);
  logger.d('Removed from cache');
}

Future<void> saveData(Map data) async {
  final DatabaseHelper dbHelper = DatabaseHelper();
  dbHelper.insertData(data);
  logger.d('Saved on local memory');
}

Future<List<Map<String, dynamic>>> getCacheData() async {
  final DatabaseHelper dbHelper = DatabaseHelper();
  return dbHelper.getCacheData();
}

Future<void> updateCacheSessions() async {
  final DatabaseHelper dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> sessionsData = await dbHelper.getAllSessions();
  for(final row in sessionsData){
    if(row['session_server_id'] == ''){
      Map responseData = await fetchData(
          '/generarSesion',
          {
            'id_proyecto':'2', // Hiri es el proyecto 2
            'id_persona_responsable': '25', // Sebastian Diez es la persona id 25
            'descripcion': row['session_descripcion'],
            'ubicacion': row['session_ubicacion']
          });
      //_userInput['sessionId'] = responseData["generated_id"].toString();
      if(responseData['status'] == 'success'){
        dbHelper.updateSession(row['session_local_id'], responseData['generated_id'].toString());
      }
      else{
        return;
      }
    }
  }
}

Future<Map> fetchData(String path, Map<String, String> queryParams) async {
  const String host = 'api-sensores.cmasccp.cl';//'192.168.186.88:8084';//'api-sensores.cmasccp.cl';
  final Uri uri = Uri.http(host, path, queryParams);
  logger.d(uri.toString());
  try {
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    logger.d(jsonDecode(response.body).toString());
    return jsonDecode(response.body);
  } catch (e) {
    logger.d('Error en la solicitud GET: $e');
    return {'status':'error'};
  }
}

Future<void> checkLocationPermissions() async{
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      logger.d('Location permissions are denied');
    }
  }
}

Future<Position?> getCurrentLocation() async {
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      logger.d('Location permissions are denied');
      return null;
    }
  }

  if (permission == LocationPermission.deniedForever) {
    logger.d('Location permissions are permanently denied');
    return null;
  }

  bool isServiceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!isServiceEnabled) {
    logger.d('Location services are disabled.');
    await Geolocator.openLocationSettings();
    return null;
  }

  Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  return position;
}
