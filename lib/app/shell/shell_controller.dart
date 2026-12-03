import 'package:get/get.dart';

class ShellController extends GetxController {
  final _selectedIndex = 0.obs;

  int get selectedIndex => _selectedIndex.value;
  bool get isOnMarkets => selectedIndex == 0;

  void selectTab(int index) => _selectedIndex.value = index;
  void showMarkets() => selectTab(0);
  void showOrders() => selectTab(3);
}
