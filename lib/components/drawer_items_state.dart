import 'package:flutter/material.dart';
import 'menu_component.dart';

import 'dart:async';
import '../utils/database_repository.dart';

class DrawerItemsState extends ChangeNotifier {
  static DrawerItemsState? _instance;
  DrawerItemsState._() {
    reloadMenuItems();
  }

  factory DrawerItemsState() => _instance ??= DrawerItemsState._();

  List<MenuItem> _menuItems = [];
  List<MenuItem> get menuItems => _menuItems;

  ValueNotifier<MenuItem?> selectedActivity = ValueNotifier(null);

  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<void> reloadMenuItems() async {
    List<Map<String, dynamic>> dbItems = await _dbHelper.getAllActivities();
    _menuItems = dbItems.map((item) => MenuItem.fromMap(item)).toList();
    notifyListeners();
  }

  Future<void> deleteMenuItem(int itemIdx, int itemId) async {
    if(_menuItems[itemIdx].isSelected){
      selectedActivity.value = null;
    }
    await _dbHelper.deleteActivity(itemId);
    reloadMenuItems();
  }

  void selectMenuItem(int itemIdx){
    for (int i = 0; i < _menuItems.length; i++) {
      _menuItems[i].isSelected = (false);
      if(i == itemIdx){
        _menuItems[i].isSelected = (true);
        selectedActivity.value = _menuItems[i];
      }
    }
    notifyListeners();
  }

}