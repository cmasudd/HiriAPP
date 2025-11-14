import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'drawer_items_state.dart';
import '../utils/app_colors.dart';

class MenuComponent extends StatelessWidget {
  final Function(int index) onSelect;
  final Function(int index, int id) onDelete;

  const MenuComponent({super.key, required this.onSelect, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Consumer<DrawerItemsState>(
      builder: (context, menuProvider, child) {
        return Column(
          children: menuProvider.menuItems.asMap().entries.map((entry){
            int index = entry.key;
            final item = entry.value;
            final isSelected = item.isSelected;
            return GestureDetector(
                onTap: () => onSelect(index), // Maneja la selección al tocar la tarjeta
                child: Card(
                  color: isSelected ? Colors.green[50] : Colors.white,
                  elevation: 0,
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(
                      color: Colors.grey,
                      width: 1,
                    ),
                  ),
                  child: Stack(children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...item.details.entries.map((entry) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    entry.key,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                  Text(
                                    entry.value,
                                    style: const TextStyle(
                                        fontSize: 16, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 8,
                      child: IconButton(
                        icon: const Icon(Icons.delete, color: AppColors.primaryColor),
                        onPressed: () {
                          onDelete(index, item.itemId);
                        },
                      ),
                    )
                  ]),
                ));
          }).toList(),
        );
      },
    );
  }
}

class MenuItem {
  final String title;
  final Map<String, String> details;
  final int itemId;
  bool isSelected;

  MenuItem({
    required this.title,
    required this.details,
    required this.itemId,
    this.isSelected = false
  });

  factory MenuItem.fromMap(Map<String, dynamic> map) {
    String title = map['session_id'];
    int itemId = map['activity_id'];
    Map<String, String> details = {
      'Nombre': map['name'].toString(),
      'Lugar': map['place'].toString(),
    };

    return MenuItem(
      title: title,
      details: details,
      itemId: itemId,
    );
  }

  List<String> toList() {
    return [
      details['Nombre'] ?? '',
      details['Lugar'] ?? '',
      title,
    ];
  }
}