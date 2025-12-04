import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CartService {
  static String cartKey(String? username) => "cart_items_${username ?? 'guest'}";

  // username may be null for guest carts
  static Future<void> saveCart(String? username, List<Map<String, dynamic>> cartItems) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String> encodedItems = cartItems.map((item) => jsonEncode(item)).toList();
    await prefs.setStringList(cartKey(username), encodedItems);
  }

  static Future<List<Map<String, dynamic>>> loadCart(String? username) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String>? encodedItems = prefs.getStringList(cartKey(username));
    if (encodedItems == null) return [];
    return encodedItems.map((item) => jsonDecode(item) as Map<String, dynamic>).toList();
  }

  static Future<void> clearCart(String? username) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(cartKey(username));
  }

  static Future<String?> getLoggedInUser() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('logged_in_user');
  }

  static Future<void> saveLoggedInUser(String username) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('logged_in_user', username);
  }

  // Display name is separate from the login key. Store it under a different
  // key so editing the shown name doesn't break server lookups that use
  // `logged_in_user` (which may be username or email).
  static Future<void> saveDisplayName(String? name) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (name == null) {
      await prefs.remove('display_name');
    } else {
      await prefs.setString('display_name', name);
    }
  }

  static Future<String?> getDisplayName() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('display_name');
  }

  static Future<void> logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('logged_in_user');
  }
}
