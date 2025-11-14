import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../viewmodels/bluetooth_viewmodel.dart';
import '../components/custom_button.dart';
import '../components/device_loading_card.dart';
import '../components/device_info_card.dart';
import '../components/dialog_helper.dart';
import '../components/drawer_component.dart';
import '../components/drawer_items_state.dart';
import '../components/list_pop_up.dart';
import '../components/menu_component.dart';
import '../components/base_card.dart';
import '../utils/app_colors.dart';
import '../utils/database_repository.dart';

class DevicePage extends StatefulWidget {
  const DevicePage({super.key});

  @override
  _DevicePageState createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController placeController = TextEditingController();
  final TextEditingController sessionIdController = TextEditingController();
  final DatabaseHelper dbHelper = DatabaseHelper();

  bool isLoading = false;
  String hintDynamicText = '';

  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    nameController.dispose();
    placeController.dispose();
    sessionIdController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    String formattedDate = DateFormat('yyyyMMddHms').format(DateTime.now());
    hintDynamicText =
        '$formattedDate ${nameController.text} ${sessionIdController.text}';

    nameController.addListener(() {
      hintDynamicText =
          '$formattedDate ${nameController.text} ${sessionIdController.text}';
      setState(() {});
    });

    placeController.addListener(() {
      hintDynamicText =
          '$formattedDate ${nameController.text} ${sessionIdController.text}';
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    BluetoothManager bluetoothManager =
        Provider.of<BluetoothManager>(context, listen: true);
    DrawerItemsState drawerItemsState =
        Provider.of<DrawerItemsState>(context, listen: false);

    return Scaffold(
        appBar: AppBar(
          title: const Text('Dispositivo'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Image.asset(
                'assets/logo_cmas_negro.png',
                height: 30,
                width: 30,
              ),
            ),
          ],
        ),
        drawer: const DrawerComponent(),
        backgroundColor: AppColors.backgroundColor,
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Center(
            child: ValueListenableBuilder(
              valueListenable: bluetoothManager.connectedDevices,
              builder: (ctx, connectedDevices, child) {
                if (connectedDevices.isEmpty) {
                  return ValueListenableBuilder(
                      valueListenable: drawerItemsState.selectedActivity,
                      builder: (ctx, selectedActivity, child) {
                        return SingleChildScrollView(
                          primary: false,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildStartActivity(context, bluetoothManager,
                                  drawerItemsState, selectedActivity)
                            ],
                          ),
                        );
                      });
                } else {
                  return _buildDeviceList(bluetoothManager, connectedDevices);
                }
              },
            ),
          ),
        ),
    bottomNavigationBar:
      ValueListenableBuilder(
        valueListenable: dbHelper.recordCount,
        builder: (ctx, recordCount, child) {
          return recordCount>0 ?
          BottomAppBar(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Center(
              child: Text('Registros guardados en caché: $recordCount'),
             )
          )
        ): const SizedBox.shrink();
    }));
  }


  Widget _buildStartActivity(
      BuildContext context,
      BluetoothManager bluetoothManager,
      DrawerItemsState drawerItemsState,
      MenuItem? selectedActivity) {
    return BaseCard(
      cardTitle: "Iniciar actividad",
      body: [
        MenuComponent(
            onDelete: (idx, id) {
              drawerItemsState.deleteMenuItem(idx, id);
            },
              //dbHelper.deleteActivity(id).then((_) => {drawerItemsState.reloadMenuItems()});},
            onSelect: (id) {
              drawerItemsState.selectMenuItem(id);
            }),
        const SizedBox(height: 24.0),
        Center(
            child: CustomButton(
                color: AppColors.primaryColor,
                icon: Icons.add_circle_outline,
                text: 'Agregar nueva actividad',
                fillWidth: true,
                onPressed: () {
                  DialogHelper.baseDialog(context, "Registrar actividad", [
                    Form(key: _formKey,child: Column(
                      children: [
                        _buildTextField('Nombre', nameController, false),
                        const SizedBox(height: 24.0),
                        _buildTextField('Lugar', placeController, false),
                        const SizedBox(height: 24.0),
                        _buildTextField(
                            'ID de Sesión (opcional)', sessionIdController, true,
                            hint: hintDynamicText),
                      ],
                    ),)

                  ], () {
                    String inSessionId = sessionIdController.text;
                    String inName = nameController.text;
                    String inPlace = placeController.text;
                    if (!_formKey.currentState!.validate()) {
                      return; // Formulario no valido!
                    }

                    sessionIdController.clear();
                    nameController.clear();
                    placeController.clear();

                    if(inSessionId == ''){
                      inSessionId = hintDynamicText;
                    }
                    Navigator.of(context).pop();
                    dbHelper.insertActivity(
                        [inName, inPlace, inSessionId]).then((_) {
                      drawerItemsState.reloadMenuItems();
                    });
                  });
                })),
        const SizedBox(height: 24.0),
        Center(
            child: CustomButton(
                color: selectedActivity != null
                    ? AppColors.primaryColor
                    : AppColors.accentColor,
                icon: Icons.bluetooth,
                text: 'Conectar',
                fillWidth: true,
                onPressed: () {
                  if (selectedActivity == null) {
                    Fluttertoast.showToast(
                        msg:
                            "Porfavor, seleccione una actividad antes de conectar");
                    return;
                  }

                  bluetoothManager.scanAndShowDevices(context);
                  showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) {
                        return ListPopUp(
                            isScanning: bluetoothManager.isDiscovering,
                            itemsList: bluetoothManager.devicesList,
                            onDismiss: () {
                              Navigator.of(context).pop();
                              bluetoothManager.stopScan();
                            },
                            onConfirmation: (devicesList) {
                              Navigator.of(context).pop();
                              Map<String, String> userInput = {
                                'descripcion': '${selectedActivity.title}:${selectedActivity.details['Nombre']!}',
                                'ubicacion': selectedActivity.details['Lugar']!
                              };
                              bluetoothManager.setUserInput(userInput);
                              bluetoothManager.connectMultipleDevices(devicesList, startLoading, stopLoading);
                            },
                            itemLabel: (device) =>
                                device.platformName.isNotEmpty
                                    ? device.platformName
                                    : 'Dispositivo sin nombre',
                            itemSubtitle: (device) =>
                                device.remoteId.toString());
                      });
                }))
      ],
    );
  }

  void _showOrHideLoadingDialog() {
      if (isLoading) {
        DialogHelper.loadingDialog(context, "Conectando al servidor...");
      } else {
        // Cerrar el diálogo si isLoading es false
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      }
  }

  void startLoading() {
    setState(() {
      isLoading = true;
    });
    _showOrHideLoadingDialog();
  }

  // Función para detener el estado de carga
  void stopLoading() {
    setState(() {
      isLoading = false;
    });
    _showOrHideLoadingDialog();
  }

  Widget _buildDeviceList(
      BluetoothManager bluetoothManager, List connectedDevices) {
    return ListView.builder(
      shrinkWrap: true,
      itemCount: connectedDevices.length,
      itemBuilder: (context, index) {
        final extDeviceConnected = connectedDevices[index];
        return ValueListenableBuilder(
            valueListenable: extDeviceConnected.isSettingUp,
            builder: (ctx, isSettingUp, child) {
              if (isSettingUp == true) {
                return DeviceLoadingCard(
                  title: extDeviceConnected.device.advName,
                  logInfo: "Configurando conexión...",
                  onPressDesconectar: () {
                    bluetoothManager.disconnectFromDevice(extDeviceConnected);
                  },
                );
              }
              return ValueListenableBuilder(
                  valueListenable: extDeviceConnected.data,
                  builder: (ctx, data, child) {
                    final deviceInfo = data as List<List<String>>;
                    return DeviceInfoCard(
                      title: extDeviceConnected.device.advName,
                      deviceInfo: deviceInfo,
                      onPressDesconectar: () {
                        bluetoothManager.disconnectFromDevice(extDeviceConnected);
                      },
                    );
                  });
            });
      },
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, bool isNullable,
      {String? hint}) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        hintText: hint,
      ),
      validator: (value) => (value == null || value.isEmpty) && !isNullable
          ? 'Por favor, ingrese $label'
          : null,
    );
  }
}
