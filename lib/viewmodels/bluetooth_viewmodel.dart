import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:hiri/viewmodels/notification_viewmodel.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter/material.dart';
import 'dart:async';

import '../utils/database_repository.dart';
import '../utils/utils.dart';
import '../utils/data_class.dart';
import 'extended_ble_device.dart';

class BluetoothManager extends ChangeNotifier{
  static BluetoothManager? _instance;

  BluetoothManager._();

  factory BluetoothManager() => _instance ??= BluetoothManager._();
  final DatabaseHelper dbHelper = DatabaseHelper();

  ValueNotifier<List<ExtendedBleDevice>> connectedDevices = ValueNotifier([]);
  ValueNotifier<List<BluetoothDevice>> devicesList = ValueNotifier([]);
  ValueNotifier<bool> isDiscovering = ValueNotifier(false);
  ValueNotifier<String> cacheLog = ValueNotifier("");
  ValueNotifier<bool> isLocationServiceActive = ValueNotifier(false);

  Timer? communicationTimer;

  String sessionId = '';
  String isValidSessionId = '0';

  Map<String, String> _userInput = {};
  final Map<String, StreamSubscription<List<int>>> _subscriptions = {};

  final String regexCheck = "HIRI";
  
  List<List<String>> retrievedInfo = List.empty();

  setUserInput(Map<String, String> input){
    _userInput = input;
  }

  Future<void> stopScan() async {
    FlutterBluePlus.stopScan();
  }

  List<List<String>> formatForDisplay(Map data){
    List<List<String>> dataMap = [
      ['ID Dispositivo', data['id_dispositivo']],
      ['Latitud', '${data['latitud']}°'],
      ['Longitud', '${data['longitud']}°'],
      ['Bateria', '${data['bateria']}V'],
      ['PM 2.5', '${data['pm25']}µg/m³'],
      ['Humedad', '${data['humedad']}%'],
      ['Temperatura', '${data['temperatura']}°C'],
    ];
    return dataMap;
  }

  Future<void> scanAndShowDevices(BuildContext context) async {
    devicesList.value = [];
    notifyListeners();

    BluetoothAdapterState adapterState = await FlutterBluePlus.adapterState.first;
    if ( adapterState != BluetoothAdapterState.on ) {
      try{
        await FlutterBluePlus.turnOn();
        scanDevices();
      } catch(e){
        logger.d(e);
      }
    } else{
      scanDevices();
    }
  }

  Future<void> scanDevices() async {
    var subscription = FlutterBluePlus.onScanResults.listen((results) {
      if (results.isNotEmpty) {
        ScanResult r = results.last;
        if (!devicesList.value.contains(r.device) && r.advertisementData.advName.isNotEmpty && r.advertisementData.advName.startsWith(regexCheck)) {
          devicesList.value = [...devicesList.value, r.device];
          notifyListeners();
        }
      }
    },
      onError: (e) => logger.d(e),
    );
    FlutterBluePlus.cancelWhenScanComplete(subscription);

    await FlutterBluePlus.adapterState.where((val) => val == BluetoothAdapterState.on).first;
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));
    FlutterBluePlus.isScanning.listen((onData){
      isDiscovering.value = onData;
      notifyListeners();
    });
  }

  Future<void> connectMultipleDevices(List<BluetoothDevice> devices, void Function() startLoading, void Function() stopLoading) async{
    startService(false);
    communicationTimer = null;
    startLoading();
    bool generatedSession = await requestNewSession(_userInput);
    stopLoading();

    if(!generatedSession){
      Fluttertoast.showToast(msg: "Error al conectar al servidor. No se ha podido generar la sesión.");
    }

    for(BluetoothDevice bleDevice in devices){
      await connectToDevice(bleDevice);
    }
    setupPeriodicOutputs();
    setupInputs();
  }

  // Función para conectarse a un dispositivo BLE seleccionado
  Future<void> connectToDevice(BluetoothDevice device) async {
    ExtendedBleDevice extBleDev = ExtendedBleDevice(device: device, onDisconnectFromDevice: disconnectFromDevice);
    try {
      await extBleDev.connectToDevice();
      Fluttertoast.showToast(msg: "Conectado a ${device.platformName}");
      connectedDevices.value.add(extBleDev);
      notifyListeners();

    } catch (e) {
      Fluttertoast.showToast(msg: "Error al conectar: $e");
    }
  }

  Future<bool> requestNewSession(Map data) async{
    Map responseData = await fetchData(
        '/generarSesion',
        {
          'id_proyecto':'2', // Hiri es el proyecto 2
          'id_persona_responsable': '25', // Sebastian Diez es la persona id 25
          'descripcion': data['descripcion'],
          'ubicacion': data['ubicacion']
        });
    //_userInput['sessionId'] = responseData["generated_id"].toString();
    if(responseData['status'] == 'success'){
      sessionId = responseData['generated_id'].toString();
      isValidSessionId = '1';
    } else{
      sessionId = (await dbHelper.insertSession(['', _userInput['descripcion']!, _userInput['ubicacion']!])).toString();
      isValidSessionId = '0';
    }
    return responseData['status'] == 'success';
  }

  Future<void> disconnectFromDevice(ExtendedBleDevice extDevice) async {
      try {
        logger.d("device disconnected!");
        _subscriptions[extDevice.device.remoteId.str]?.cancel();
        _subscriptions.remove(extDevice.device.remoteId.str);
        await extDevice.disconnectFromDevice();  // Desconectar del dispositivo
        connectedDevices.value.remove(extDevice);  // Restablecer el dispositivo conectado
        Fluttertoast.showToast(msg: "Desconectado de ${extDevice.device.platformName}");
        notifyListeners();
        if(connectedDevices.value.isEmpty){
          communicationTimer?.cancel();
          FlutterForegroundTask.stopService();
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Error al desconectar: $e");
      }
  }

  void setupPeriodicOutputs(){
    communicationTimer = Timer.periodic(const Duration(seconds: 5), (timer){
      String now = (DateTime.now().millisecondsSinceEpoch/1000).toString();
      if(DataClass.instance.latitude.isEmpty || DataClass.instance.longitude.isEmpty){
        return;
      }
      for(ExtendedBleDevice extDevice in connectedDevices.value){
        if(!extDevice.initialMessageReceived){
          return;
        } else{
          extDevice.sendData('${DataClass.instance.latitude},${DataClass.instance.longitude},$now,$sessionId');
        }
      }
    });
  }

  void setupInputs() {
    for(ExtendedBleDevice extDevice in connectedDevices.value){
      _subscriptions[extDevice.device.remoteId.str]?.cancel();
      extDevice.rxCharacteristic?.setNotifyValue(true);
      final subscription =  extDevice.rxCharacteristic?.lastValueStream.listen((value) {
        if(value.isEmpty){
          return;
        }
        if(!extDevice.initialMessageReceived){
          extDevice.setInitialMessage(String.fromCharCodes(value));
        } else{
          List<String> finalData = String.fromCharCodes(value).split(',');
          if(finalData.length!=5){
            return; // Es el mensaje inicial
          }
          finalData.addAll([
            DataClass.instance.latitude.substring(0,9),
            DataClass.instance.longitude.substring(0,9),
            sessionId,
            isValidSessionId]);

          extDevice.setData(finalData);
          notifyListeners();
        }
      });
      if (subscription != null){
        _subscriptions[extDevice.device.remoteId.str] = subscription;
      }
    }
  }
}