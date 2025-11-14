import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class ListPopUp<T> extends StatefulWidget {
  final ValueNotifier<bool> isScanning;
  final ValueNotifier<List<T>> itemsList;
  final VoidCallback onDismiss;
  final Function(List<T>) onConfirmation;
  final String Function(T)
  itemLabel; // Función para obtener el nombre a mostrar en cada item
  final String Function(T)
  itemSubtitle; // Función para obtener la información adicional (opcional)

  const ListPopUp({super.key,
    required this.isScanning,
    required this.itemsList,
    required this.onDismiss,
    required this.onConfirmation,
    required this.itemLabel, // Pasar la función para determinar qué mostrar como título
    required this.itemSubtitle, // Pasar la función para determinar qué mostrar como subtítulo
  });

  @override
  _ListPopUpState<T> createState() => _ListPopUpState<T>();
}

class _ListPopUpState<T> extends State<ListPopUp<T>> {
  List<T> selectedDevices = [];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Dispositivos cercanos'),
      content: ValueListenableBuilder<List<T>>(
        valueListenable: widget.itemsList,
        builder: (context, itemsList, child) {
          return
            ValueListenableBuilder<bool>(
                valueListenable: widget.isScanning,
                builder: (context, isScanning, child) {
                  return SizedBox(
                      height: 300,
                      width: double.maxFinite,
                      child: itemsList.isNotEmpty
                          ? SingleChildScrollView(
                        child: ListBody(
                          children: itemsList.map((device) {
                            return CheckboxListTile(
                              title: Text(widget.itemLabel(device)), // Etiqueta del ítem
                              subtitle: Text(widget.itemSubtitle(device)), // Subtítulo del ítem
                              value: selectedDevices.contains(device), // Verifica si está seleccionado
                              onChanged: (bool? isChecked) {
                                setState(() {
                                  if (isChecked == true) {
                                    selectedDevices.add(device); // Agrega a la lista seleccionada
                                  } else {
                                    selectedDevices.remove(device); // Remueve de la lista seleccionada
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      )
                          : isScanning
                          ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryColor,
                          strokeWidth: 6.0,
                        ),
                      )
                          : const Center(
                        child: Text(
                          'No se han encontrado dispositivos',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18.0, color: AppColors.primaryColor),
                        ),
                      ));});
        },
      ),
      actions: [
        TextButton(
          onPressed: widget.onDismiss,
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: selectedDevices.isNotEmpty
              ? () => widget.onConfirmation(selectedDevices)
              : null,
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}