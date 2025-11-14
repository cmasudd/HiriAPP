import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'viewmodels/bluetooth_viewmodel.dart';
import './pages/data_page.dart';
import './pages/device_page.dart';
import './pages/help_page.dart';
import './utils/app_colors.dart';
import './components/drawer_items_state.dart';
import '../utils/utils.dart';
import '../utils/data_class.dart';


final globalNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FlutterError.onError = (errorDetails) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };
  // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  runApp(const Datapp());

}

class Datapp extends StatefulWidget {
  const Datapp({super.key});
  @override
  State<Datapp> createState() => _Datapp();
}

class _Datapp extends State<Datapp> with WidgetsBindingObserver {
  Future<void> _requestPermissions() async {
    await checkLocationPermissions();
    final NotificationPermission notificationPermission = await FlutterForegroundTask.checkNotificationPermission();
    if (notificationPermission != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    if (Platform.isAndroid) {
      if (!await FlutterForegroundTask.canScheduleExactAlarms) {
        await FlutterForegroundTask.openAlarmsAndRemindersSettings();
      }
    }
  }

  void _initService() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'foreground_service',
        channelName: 'Foreground Service Notification',
        channelDescription:
        'This notification appears when the foreground service is running.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: true,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  void _monitorCacheUpload(){
    Timer.periodic(const Duration(seconds: 15), (timer) async{
      logger.d('Cheking cache...');
      await updateCacheSessions();
      List<Map<String,dynamic>> cacheData = await getCacheData();
      for(var data in cacheData){
        if(data['sesion_valida']== '1'){
          Map cacheRequest = await fetchData(
              '/insertarMedicion',
              {
                'times':'${data['timestamp']}',
                'idsSensores': data['sensores_asignados'],
                'idsVariables': '10,8,6,3,11,12',
                'valores': '${data['bateria']},${data['pm25']},${data['humedad']},${data['temperatura']},${data['latitud']},${data['longitud']}',
                'idsSesiones': data['id_sesion']
              });
          bool successfulCacheRequest = cacheRequest['status'] == "success";
          if(successfulCacheRequest){
            await deleteData(data['id']);
          } else{
            return;
          }
        }
      }
    });
  }

  void _onReceiveTaskData(Object data) {
    if (data is Map<String, String>) {
      Map<String, String> dataMap = data; // Cast seguro
      logger.d('onReceiveTaskData: $dataMap');
      DataClass.instance.latitude = dataMap['latitude']!;
      DataClass.instance.longitude = dataMap['longitude']!;

      //lat = dataMap['latitude']!;
      //lon = dataMap['longitude']!;
      //_taskDataListenable.value = data;
    } else {
      logger.d('Error: Data is not of type Map<String, String>.');
    }
  }

  @override
  void initState() {
    super.initState();
    FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _requestPermissions();
      _initService();
      _monitorCacheUpload();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => BluetoothManager()),
        ChangeNotifierProvider(create: (context) => DrawerItemsState()),
      ],
      child: MaterialApp(
        title: 'Hiri',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          checkboxTheme: CheckboxThemeData(
            fillColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> states) {
              if (states.contains(WidgetState.selected)) {
                return AppColors.primaryColor;
              }
              return AppColors.tertiaryColor;
            }),
            checkColor: WidgetStateProperty.all(AppColors.tertiaryColor), // Cambia el color del check
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.tertiaryColor,
            scrolledUnderElevation: 0.0// Color predeterminado
          ),
          textSelectionTheme: const TextSelectionThemeData(
            cursorColor: AppColors.primaryColor,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: AppColors.primaryColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: AppColors.accentColor),
            ),
            labelStyle: TextStyle(
              color: AppColors.accentColor,
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryColor,
            ),
          ),
          radioTheme: RadioThemeData(
            fillColor: WidgetStateColor.resolveWith((states) => AppColors.primaryColor),
          ),
        ),
        navigatorKey: globalNavigatorKey,
        initialRoute: '/dispositivo',
        routes: {
          '/dispositivo': (context) => const DevicePage(),
          '/datos': (context) => const DataPage(),
          '/ayuda': (context) => const HelpPage(),
        },
      ),
    );
  }

  @override
  void dispose() {
    FlutterForegroundTask.removeTaskDataCallback(_onReceiveTaskData);
    super.dispose();
  }
}