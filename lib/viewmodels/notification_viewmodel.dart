import 'dart:async';
import 'dart:io';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';

import '../utils/utils.dart';

class LocationHandler extends TaskHandler {
  StreamSubscription<Position>? positionStream;

  void requestLocation() async {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );
    logger.d('Generating lat lon on foreground...');
    Position? firstPosition = await getCurrentLocation();
    if (firstPosition != null) {
      FlutterForegroundTask.sendDataToMain({
        'latitude': firstPosition.latitude.toString(),
        'longitude': firstPosition.longitude.toString(),
      });
    }
    positionStream ??= Geolocator.getPositionStream(locationSettings: locationSettings)
        .listen(
            (Position? position) {
          if(position != null){
            FlutterForegroundTask.sendDataToMain({
              'latitude': position.latitude.toString(),
              'longitude': position.longitude.toString(),
            });
          } else{
            logger.d('Unknow position...');
          }
        });
  }

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    requestLocation();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    _ensureNotification(); // Verifica y vuelve a mostrar la notificación
  }

  void _ensureNotification() {
    FlutterForegroundTask.updateService(
      notificationTitle: 'La aplicación Hiri se está ejecutando',
      notificationText: 'Presione para retornar a la app',
      notificationButtons: [
        const NotificationButton(id: 'stop_task_btn', text: 'Detener aplicación'),
      ],
    );
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    logger.d('onDestroy');
    await positionStream?.cancel();
    positionStream = null;
  }

  // Called when data is sent using [FlutterForegroundTask.sendDataToTask].
  @override
  void onReceiveData(Object data) {  }

  // Called when the notification button is pressed.
  @override
  void onNotificationButtonPressed(String id) async {
    logger.d('onNotificationButtonPressed: $id');
    if (id == 'stop_task_btn') {
      await FlutterForegroundTask.stopService();
      exit(0);
      //SystemChannels.platform.invokeMethod('SystemNavigator.pop');
    }
  }
}

Future<void> startService(bool restart) async {
  if (!await FlutterForegroundTask.isRunningService || restart) {
    await FlutterForegroundTask.startService(
      serviceId: 256,
      notificationTitle: 'La aplicación Hiri se esta ejecutando',
      notificationText: 'Presione para retornar a la app',
      notificationIcon: null,
      notificationButtons: [
        const NotificationButton(id: 'stop_task_btn', text: 'Detener aplicacion'),
      ],
      callback: startCallback,
    );
  }
}

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(LocationHandler());
}