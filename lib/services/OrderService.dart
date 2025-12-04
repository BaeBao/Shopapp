import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class OrderService {
  static const String _ordersKey = 'user_orders_';

  /// Lưu danh sách đơn hàng vào local storage (dùng user_id)
  static Future<void> saveOrders(String userId, List<dynamic> orders) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _ordersKey + userId;
      final ordersJson = jsonEncode(orders);
      await prefs.setString(key, ordersJson);
    } catch (e) {
      print('Error saving orders: $e');
    }
  }

  /// Đọc danh sách đơn hàng từ local storage (dùng user_id)
  static Future<List<dynamic>> loadOrders(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _ordersKey + userId;
      final ordersJson = prefs.getString(key);
      
      if (ordersJson == null || ordersJson.isEmpty) {
        return [];
      }
      
      final decoded = jsonDecode(ordersJson);
      if (decoded is List) {
        return decoded;
      }
      return [];
    } catch (e) {
      print('Error loading orders: $e');
      return [];
    }
  }

  /// Xóa đơn hàng local khi đăng xuất
  static Future<void> clearOrders(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _ordersKey + userId;
      await prefs.remove(key);
    } catch (e) {
      print('Error clearing orders: $e');
    }
  }
}
