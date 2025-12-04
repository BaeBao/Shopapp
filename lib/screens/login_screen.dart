
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopapp/admin/admin_screen.dart';
import 'package:shopapp/screens/home_screen.dart';
import 'package:shopapp/screens/register_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/CartService.dart';

                      class LoginScreen extends StatefulWidget {
                        const LoginScreen({super.key});

                        @override
                        State<LoginScreen> createState() => _LoginScreenState();
                      }

                      class _LoginScreenState extends State<LoginScreen> {
                        final TextEditingController emailController = TextEditingController();
                        final TextEditingController passwordController = TextEditingController();
                        bool isLoading = false;

                        Future<void> loginUser() async {
                          if (emailController.text.isEmpty || passwordController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Vui lòng nhập đầy đủ email và mật khẩu")),
                            );
                            return;
                          }

                          setState(() => isLoading = true);

                          try {
                            final response = await http.post(
                              Uri.parse("http://10.0.2.2:8080/flutter_api/login.php"),
                              body: {
                                "email": emailController.text.trim(),
                                "password": passwordController.text,
                              },
                            );
                            final data = json.decode(response.body);
                            setState(() => isLoading = false);
                            if (data["status"] == "success") {
                              final role = data["data"]["role"];
                              final username = data["data"]["username"] ?? data["data"]["email"];
                              final userId = data["data"]["id"]?.toString() ?? "";
                              await CartService.saveLoggedInUser(username);
                              final prefs = await SharedPreferences.getInstance();
                              await prefs.setString('user_id', userId);
                              if (role == "admin") {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (context) => const AdminHomeScreen()),
                                );
                              } else {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (context) => const HomeScreen()),
                                );
                              }
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(data["message"] ?? "Sai thông tin đăng nhập!")),
                              );
                            }
                          } catch (e) {
                            setState(() => isLoading = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Lỗi kết nối đến server: $e")),
                            );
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
                                              "Đăng Nhập",
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 26,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.blue.shade700,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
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
                                                onTap: isLoading ? null : loginUser,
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
                                                          "Đăng nhập",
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
                                            GestureDetector(
                                              onTap: isLoading
                                                  ? null
                                                  : () async {
                                                      setState(() => isLoading = true);

                                                      // TODO: Gọi API login (demo delay)
                                                      await Future.delayed(const Duration(seconds: 1));

                                                      setState(() => isLoading = false);

                                                      // Chuyển sang Register
                                                      Navigator.pushReplacement(
                                                        context,
                                                        MaterialPageRoute(builder: (context) => const RegisterScreen()),
                                                      );
                                                    },

                                              child: Text(
                                                "Chưa có tài khoản? Đăng ký",
                                                style: TextStyle(
                                                  color: Colors.blue.shade700,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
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
