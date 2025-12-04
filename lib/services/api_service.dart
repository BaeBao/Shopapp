import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "http://10.0.2.2:8080/flutter_api/";

  static Future<Map<String, dynamic>> register(
      String username, String email, String password) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/register.php'),
    );
    request.fields['username'] = username;
    request.fields['email'] = email;
    request.fields['password'] = password;

    var response = await request.send();
    var resBody = await response.stream.bytesToString();
    return json.decode(resBody);
  }

  static Future login(String text, String text2) async {}
}

