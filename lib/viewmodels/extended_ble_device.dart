import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'dart:async';
import '../utils/utils.dart';

class ExtendedBleDevice {
  final BluetoothDevice device;
  final Future<void> Function(ExtendedBleDevice) onDisconnectFromDevice;
  StreamSubscription<BluetoothConnectionState>? subscription;
  final ValueNotifier<List<List<String>>> data;
  final ValueNotifier<bool> isSettingUp;
  BluetoothCharacteristic? txCharacteristic;
  BluetoothCharacteristic? rxCharacteristic;

  List<BluetoothService> services = [];
  final String serviceUuid = "4fafc201-1fb5-459e-8fcc-c5c9c331914b";
  final String charUuidTx = "6e400003-b5a3-f393-e0a9-e50e24dcca9e"; // Para enviar datos
  final String charUuidRx = "beb5483e-36e1-4688-b7f5-ea07361b26a8";

  bool initialMessageReceived = false;
  String sensorsAssigned = '';
  String variablesAssigned = '10,8,6,3,11,12';

  bool _manualDisconnect = false;
  int _reconnectAttempts = 0;   // Contador de intentos de reconexión
  final int _maxReconnectAttempts = 3; // Máximo de intentos permitidos

  ExtendedBleDevice({
    required this.device,
    required this.onDisconnectFromDevice,
  }) : data = ValueNotifier([]), isSettingUp = ValueNotifier(true);

  void _resetReconnectAttempts() {
    _reconnectAttempts = 0;
  }

  Future<void> connectToDevice() async {
    _manualDisconnect = false;
    try {
      print("Intentando conectar al dispositivo ${device.remoteId}");
      await device.connect(timeout: Duration(seconds: 10));
      print("Conexión exitosa al dispositivo.");
      await _discoverServices();
      _resetReconnectAttempts();
      _listenForDisconnection();
    } catch (e) {
      print("Error al conectar: $e");
      await _handleReconnection();
    }
  }

  Future<void> disconnectFromDevice() async {
    _manualDisconnect = true;
    await device.disconnect();
  }

  void _listenForDisconnection() {
    subscription = device.connectionState.listen((BluetoothConnectionState state) async {
      if (state == BluetoothConnectionState.disconnected) {
        print("Dispositivo desconectado: ${device.remoteId}");
        await _handleReconnection();
      }
    });
  }


  Future<void> _handleReconnection() async {
    if ((_reconnectAttempts < _maxReconnectAttempts) && !_manualDisconnect) {
      _reconnectAttempts++;
      print("Intento de reconexión ($_reconnectAttempts de $_maxReconnectAttempts)...");
      await Future.delayed(Duration(seconds: 3)); // Esperar antes de intentar reconectar
      await connectToDevice();
    } else {
      print("No se pudo reconectar después de $_maxReconnectAttempts intentos.");
      if(subscription!=null){
        device.cancelWhenDisconnected(subscription as StreamSubscription, delayed:true, next:true);
      }
      onDisconnectFromDevice(this);
    }
  }

  setData(List<String> msg){
    logger.d("Received data: $msg");
    Map dataMapped = formatData(msg);
    data.value = formatForDisplay(dataMapped);
    isSettingUp.value = false;
    updateData(dataMapped);
  }

  setInitialMessage(String msg) async {
    logger.d("Received first data: $msg");
    try{
      sensorsAssigned = transformString(msg); // "26:3,26:6,26:8,30:10,31:11,31:12"
      await sendData('OK');
      initialMessageReceived = true;
    } catch (e) {
      Fluttertoast.showToast(msg: "Error al iniciar: $e");
    }
  }

  String transformString(String input) {
    return input.split(',').map((e) => e.split(':').first).join(',');
  }

  Future<void> sendData(String data) async {
    if (txCharacteristic != null) {
      try{
        await txCharacteristic!.write(data.codeUnits);
        logger.d("Sent data: $data");
      } catch(e){
        logger.d(e.toString());
      }
    }
  }

  Map<String, dynamic> formatData(List<String> data){
    double humidityDbl = int.parse(data[2]) / 10;
    double tempDbl = int.parse(data[3]) / 10;
    String now = (DateTime.now().millisecondsSinceEpoch/1000).toString();
    Map<String, dynamic> dataMap = {
      'timestamp':now,
      'humedad':humidityDbl,
      'temperatura':tempDbl,
      'pm25':data[0],
      'bateria':data[4],
      'latitud':data[5],//lat.substring(0,9),
      'longitud':data[6],//lon.substring(0,9),
      'id_dispositivo':data[1],
      'id_sesion': data[7],//sessionId
      'sesion_valida': data[8],
      'sensores_asignados': sensorsAssigned
    };
    return dataMap;
  }

  Future<bool> formatForRequest(Map data) async{
    Map responseData = await fetchData(
        '/insertarMedicion',
        {
          'times':'${data['timestamp']}',
          'idsSensores': sensorsAssigned,
          'idsVariables': variablesAssigned,
          'valores': '${data['bateria']},${data['pm25']},${data['humedad']},${data['temperatura']},${data['latitud']},${data['longitud']}',
          'idsSesiones': data['id_sesion']
        });
    return responseData['status'] == 'success';
  }

  List<List<String>> formatForDisplay(Map data){
    return [
      ['ID Dispositivo', data['id_dispositivo']],
      ['Latitud', '${data['latitud']}°'],
      ['Longitud', '${data['longitud']}°'],
      ['Bateria', '${data['bateria']}V'],
      ['PM 2.5', '${data['pm25']}µg/m³'],
      ['Humedad', '${data['humedad']}%'],
      ['Temperatura', '${data['temperatura']}°C'],
    ];
  }

  void updateData(Map data) async{
    bool successfulRequest = await formatForRequest(data);
    if(!successfulRequest){
      data['es_cache'] = 'Si';
    }else{
      data['es_cache'] = 'No';
    }
    saveData(data);
  }

  Future<void> _discoverServices() async {
    services = await device.discoverServices();
    for (BluetoothService service in services) {
      if (service.uuid.toString() == serviceUuid) {
        for (BluetoothCharacteristic characteristic in service.characteristics) {
          if (characteristic.uuid.toString() == charUuidTx) {
            txCharacteristic = characteristic;
            /*
            setupPeriodicLocation(extDevice).then((_){
              setupPeriodicCommunication(extDevice);
            });
             */
          } else if (characteristic.uuid.toString() == charUuidRx) {
            rxCharacteristic = characteristic;
            //setupNotifications(extDevice);
          }
        }
      }
    }
  }
}