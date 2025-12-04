// register_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:shopapp/screens/login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isLoading = false;
  String? _lastDebugInfo;
  File? _avatarImage;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickAvatar() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      
      if (image != null) {
        setState(() {
          _avatarImage = File(image.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi khi chọn ảnh: $e')),
      );
    }
  }

  registerUser() async {
    setState(() => isLoading = true);
    // Client-side validation: ensure required fields are present
    final username = usernameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (username.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng điền đầy đủ tên người dùng, email và mật khẩu')));
      // store debug info for convenience
      _lastDebugInfo = 'Client validation failed: username=${username.isEmpty}, email=${email.isEmpty}, password=${password.isEmpty}';
      // ignore: avoid_print
      print(_lastDebugInfo);
      return;
    }
  var uri = Uri.parse("http://10.0.2.2:8080/flutter_api/register.php");

    try {
      // Debug: print the fields we will send
      // ignore: avoid_print
      print('Preparing request with fields: username=$username, email=$email, password=<redacted>, hasAvatar=${_avatarImage != null}');

      // Use multipart request to support file upload
      var request = http.MultipartRequest('POST', uri);
      request.fields['username'] = username;
      request.fields['email'] = email;
      request.fields['password'] = password;

      // Add avatar if selected - handle both web and mobile
      if (_avatarImage != null) {
        if (kIsWeb) {
          // For web: read bytes directly
          final bytes = await _avatarImage!.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'avatar',
              bytes,
              filename: 'avatar.jpg',
            ),
          );
        } else {
          // For mobile: use fromPath
          request.files.add(
            await http.MultipartFile.fromPath(
              'avatar',
              _avatarImage!.path,
            ),
          );
        }
      }

      final streamedResponse = await request.send();
      final resp = await http.Response.fromStream(streamedResponse);

        setState(() => isLoading = false);

        final respStr = resp.body;
        final statusCode = resp.statusCode;

        // Prepare debug info
        final info = StringBuffer();
        info.writeln('username=$username');
        info.writeln('email=$email');
        info.writeln('---- response ----');
        info.writeln('status=$statusCode');
        info.writeln(respStr);
        _lastDebugInfo = info.toString();

        try {
          final data = json.decode(respStr);
          final msg = (data is Map && data.containsKey('message')) ? data['message'] : respStr;
          if (statusCode == 200) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg ?? 'Hoàn tất')));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi server: $statusCode - $msg')));
            if (mounted) {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Chi tiết lỗi'),
                  content: SingleChildScrollView(child: SelectableText(_lastDebugInfo ?? '')),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
                ),
              );
            }
          }
        } catch (e) {
          if (statusCode == 200) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(respStr)));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi server: $statusCode - xem chi tiết')));
            if (mounted) {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Chi tiết lỗi'),
                  content: SingleChildScrollView(child: SelectableText(_lastDebugInfo ?? '')),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
                ),
              );
            }
          }
        }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi kết nối: $e')));
      // Helpful debug print
      // ignore: avoid_print
      print('registerUser error: $e');
      _lastDebugInfo = 'Exception when sending request:\n$e';
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Chi tiết lỗi'),
            content: SingleChildScrollView(child: SelectableText(_lastDebugInfo ?? '')),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
          ),
        );
      }
    }
  }

  

  @override
  Widget build(BuildContext context) {
    final double formWidth = MediaQuery.of(context).size.width > 600 ? 480 : MediaQuery.of(context).size.width * 0.92;

    return Scaffold(
      backgroundColor: const Color(0xffF4E9FF),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo ở trên
              Center(
                child: Image.asset(
                  'images/logo.png',
                  width: 140,
                  height: 140,
                ),
              ),
              const SizedBox(height: 12),

              // Form container (constrained width, centered)
              Center(
                child: Container(
                  width: formWidth,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    children: [
                      Text(
                        "Đăng ký",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Avatar picker
                      GestureDetector(
                        onTap: _pickAvatar,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.blue.shade300,
                              width: 3,
                            ),
                          ),
                          child: _avatarImage != null
                              ? ClipOval(
                                  child: kIsWeb
                                      ? Image.network(
                                          _avatarImage!.path,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.file(
                                          _avatarImage!,
                                          fit: BoxFit.cover,
                                        ),
                                )
                              : Icon(
                                  Icons.add_a_photo,
                                  size: 40,
                                  color: Colors.grey[600],
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _avatarImage != null ? 'Nhấn để đổi ảnh' : 'Chọn ảnh đại diện (tùy chọn)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),

                      TextField(
                        controller: usernameController,
                        decoration: InputDecoration(
                          labelText: "Tên người dùng",
                          prefixIcon: const Icon(Icons.person_outline),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: emailController,
                        decoration: InputDecoration(
                          labelText: "Email",
                          prefixIcon: const Icon(Icons.email_outlined),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: "Mật khẩu",
                          prefixIcon: const Icon(Icons.lock_outline),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: 150,
                        height: 44,
                        child: InkWell(
                          onTap: isLoading ? null : registerUser,
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF9C27B0),
                                  Color(0xFF2196F3),
                                ],
                              ),
                            ),
                            child: isLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : const Text(
                                    "Đăng ký",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Back to login
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                        },
                        child: const Text('Quay lại đăng nhập'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
