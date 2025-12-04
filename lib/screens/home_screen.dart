import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopapp/screens/product_detail_screen.dart';
import 'package:shopapp/screens/order_confirm_screen.dart';
import 'package:shopapp/screens/profile_detail_screen.dart';
import 'package:shopapp/screens/order_history_screen.dart';
import '../services/CartService.dart';
import '../services/OrderService.dart';
import 'cart_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? username;
  List<Map<String, dynamic>> cart = [];
  String? displayName;
  String? userCreatedAt;
  int? daysSinceCreation;
  String? _detailedTimeSinceCreation;
  Map<String, dynamic>? lastFetchedUserRow;
  List products = [];
  List orders = [];
  bool isLoading = false;
  bool ordersLoading = false;
  int _currentIndex = 0;

  final String productsApiBase =
      "http://10.0.2.2:8080/flutter_api/products/";

  @override
  void initState() {
    super.initState();
    checkLoginStatus();
  }

  void checkLoginStatus() async {
    final savedUsername = await CartService.getLoggedInUser();
    if (savedUsername == null || savedUsername.isEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    final savedDisplay = await CartService.getDisplayName();

    setState(() {
      username = savedUsername;
      // prefer a dedicated display name when available, otherwise show the username
      displayName = (savedDisplay != null && savedDisplay.isNotEmpty)
          ? savedDisplay
          : savedUsername;
    });

    loadCartFromStorage();
    loadOrdersFromStorage(); // Load orders từ local như cart
    fetchProducts();
    fetchUserInfo();
  }

  /// Load orders từ local storage (dùng user_id)
  Future<void> loadOrdersFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? '';
      
      if (userId.isNotEmpty) {
        final localOrders = await OrderService.loadOrders(userId);
        setState(() {
          orders = localOrders;
        });
      }
    } catch (e) {
      print('Error loading orders: $e');
    }
  }

  Future<void> fetchUserInfo() async {
    if (username == null || username!.isEmpty) return;
    try {
      final uri = Uri.parse(
        "http://10.0.2.2:8080/flutter_api/users/get_user_info.php?username=${Uri.encodeComponent(username!)}",
      );
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final decoded = json.decode(res.body);
        if (decoded['status'] == 'success' && decoded['data'] != null) {
          final user = Map<String, dynamic>.from(decoded['data']);
          // keep a copy for inspection in the UI
          lastFetchedUserRow = user;

          // Use only the canonical `created_at` column returned by the server
          final raw = user['created_at'];
          final created = raw?.toString();
          if (created != null &&
              created.isNotEmpty &&
              created != '0000-00-00' &&
              created != '0000-00-00 00:00:00') {
            DateTime? createdDt;
            // If it's a numeric timestamp (seconds or milliseconds)
            final numeric = int.tryParse(created);
            if (numeric != null) {
              // Heuristic: if length <= 10 treat as seconds, else milliseconds
              if (created.length <= 10) {
                createdDt = DateTime.fromMillisecondsSinceEpoch(numeric * 1000);
              } else {
                createdDt = DateTime.fromMillisecondsSinceEpoch(numeric);
              }
            } else {
              try {
                createdDt = DateTime.parse(created);
              } catch (_) {
                try {
                  final dateOnly = created.split(' ').first;
                  createdDt = DateTime.parse(dateOnly);
                } catch (__) {
                  createdDt = null;
                }
              }
            }

            if (createdDt != null) {
              final now = DateTime.now();
              final diff = now.difference(createdDt);

              // Tính toán chi tiết: ngày, giờ, phút, giây
              final days = diff.inDays;
              final hours = diff.inHours % 24;
              final minutes = diff.inMinutes % 60;
              final seconds = diff.inSeconds % 60;

              setState(() {
                userCreatedAt = created;
                daysSinceCreation = days;
                // Lưu thêm thông tin chi tiết vào một biến mới
                _detailedTimeSinceCreation =
                    '$days ngày, $hours giờ, $minutes phút, $seconds giây';
              });
            } else {
              // Couldn't parse; still store raw for inspection
              setState(() {
                userCreatedAt = created;
                daysSinceCreation = null;
                _detailedTimeSinceCreation = null;
              });
            }
          }
        }
      }
    } catch (e) {
      // ignore network errors silently
    }
  }

  // Export user info as PDF (extracted so both header and details view can call it)
  Future<void> _exportUserPdf(Map<String, dynamic> user) async {
    try {
      pw.Font ttf;
      try {
        final fontData = await rootBundle.load(
          'assets/fonts/NotoSans-Regular.ttf',
        );
        ttf = pw.Font.ttf(fontData);
      } catch (fe) {
        // Try downloads as fallback
        try {
          final fontUrls = [
            'https://github.com/googlefonts/noto-fonts/raw/main/hinted/ttf/NotoSans/NotoSans-Regular.ttf',
            'https://github.com/google/fonts/raw/main/apache/roboto/Roboto-Regular.ttf',
            'https://fonts.gstatic.com/s/roboto/v30/KFOmCnqEu92Fr1Mu4mxP.ttf',
          ];
          Uint8List? downloaded;
          for (var u in fontUrls) {
            try {
              final resp = await http.get(Uri.parse(u));
              if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
                downloaded = resp.bodyBytes;
                break;
              }
            } catch (_) {}
          }
          if (downloaded != null) {
            ttf = pw.Font.ttf(ByteData.view(downloaded.buffer));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã tải font PDF tự động.')),
            );
          } else {
            ttf = pw.Font.helvetica();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Không tìm được font; dùng font dự phòng.'),
              ),
            );
          }
        } catch (_) {
          ttf = pw.Font.helvetica();
        }
      }

      // Tải hình ảnh avatar nếu có
      pw.ImageProvider? avatarImage;
      try {
        if (user['avatar'] != null && user['avatar'].toString().isNotEmpty) {
          final avatarUrl = buildImageUrl(user['avatar']);
          final response = await http.get(Uri.parse(avatarUrl));
          if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
            avatarImage = pw.MemoryImage(response.bodyBytes);
          }
        }
      } catch (e) {
        print('Không thể tải avatar: $e');
      }

      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          build: (ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header với avatar
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Avatar
                    if (avatarImage != null)
                      pw.Container(
                        width: 80,
                        height: 80,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          border: pw.Border.all(
                            color: PdfColors.blue,
                            width: 2,
                          ),
                        ),
                        child: pw.ClipOval(
                          child: pw.Image(avatarImage, fit: pw.BoxFit.cover),
                        ),
                      )
                    else
                      pw.Container(
                        width: 80,
                        height: 80,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          color: PdfColors.blue100,
                          border: pw.Border.all(
                            color: PdfColors.blue,
                            width: 2,
                          ),
                        ),
                        child: pw.Center(
                          child: pw.Text(
                            (user['username'] ?? 'U')
                                .toString()
                                .substring(0, 1)
                                .toUpperCase(),
                            style: pw.TextStyle(
                              font: ttf,
                              fontSize: 32,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue,
                            ),
                          ),
                        ),
                      ),
                    pw.SizedBox(width: 16),
                    // Thông tin cơ bản
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            user['username'] ?? '',
                            style: pw.TextStyle(
                              font: ttf,
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            user['email'] ?? '',
                            style: pw.TextStyle(
                              font: ttf,
                              fontSize: 12,
                              color: PdfColors.grey700,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.blue100,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              (user['role'] ?? 'user').toString().toUpperCase(),
                              style: pw.TextStyle(
                                font: ttf,
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Divider(),
                pw.SizedBox(height: 12),
                
                // Thông tin chi tiết
                pw.Text(
                  'THÔNG TIN TÀI KHOẢN',
                  style: pw.TextStyle(
                    font: ttf,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  ),
                ),
                pw.SizedBox(height: 8),
                _buildPdfInfoRow(ttf, 'ID', '#${user['id']?.toString() ?? 'N/A'}'),
                _buildPdfInfoRow(ttf, 'Tên đăng nhập', user['username'] ?? 'N/A'),
                _buildPdfInfoRow(ttf, 'Email', user['email'] ?? 'N/A'),
                _buildPdfInfoRow(ttf, 'Vai trò', (user['role'] ?? 'user').toString()),
                
                pw.SizedBox(height: 16),
                pw.Text(
                  'THỜI GIAN',
                  style: pw.TextStyle(
                    font: ttf,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  ),
                ),
                pw.SizedBox(height: 8),
                _buildPdfInfoRow(
                  ttf,
                  'Ngày tạo',
                  user['created_at'] ?? user['createdAt'] ?? 'N/A',
                ),
                _buildPdfInfoRow(
                  ttf,
                  'Thời gian đã tạo',
                  _detailedTimeSinceCreation ?? 
                    (daysSinceCreation != null ? '$daysSinceCreation ngày' : 'N/A'),
                ),
                
                pw.SizedBox(height: 16),
                pw.Text(
                  'BẢO MẬT',
                  style: pw.TextStyle(
                    font: ttf,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  ),
                ),
                pw.SizedBox(height: 8),
                if (user.containsKey('password_plain'))
                  _buildPdfInfoRow(
                    ttf,
                    'Mật khẩu gốc',
                    user['password_plain'] ?? 'N/A',
                  ),
                _buildPdfInfoRow(
                  ttf,
                  'Mật khẩu hash',
                  user['password_hash'] ?? 'N/A',
                  isSmallText: true,
                ),
                
                pw.SizedBox(height: 16),
                pw.Text(
                  'LỊCH SỬ ĐƠN HÀNG',
                  style: pw.TextStyle(
                    font: ttf,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  ),
                ),
                pw.SizedBox(height: 8),
                if (orders.isEmpty)
                  pw.Text(
                    'Chưa có đơn hàng nào',
                    style: pw.TextStyle(
                      font: ttf,
                      fontSize: 11,
                      color: PdfColors.grey600,
                    ),
                  )
                else
                  pw.Column(
                    children: orders.map((o) {
                      return pw.Container(
                        margin: const pw.EdgeInsets.only(bottom: 8),
                        padding: const pw.EdgeInsets.all(8),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.grey300),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'Đơn hàng #${o['id']} - ${o['status']}',
                              style: pw.TextStyle(
                                font: ttf,
                                fontSize: 11,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              'Tổng tiền: ${o['total_amount'] ?? ''}',
                              style: pw.TextStyle(
                                font: ttf,
                                fontSize: 10,
                                color: PdfColors.red,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            ...((o['items'] ?? []) as List).map(
                              (it) => pw.Padding(
                                padding: const pw.EdgeInsets.only(left: 8, top: 2),
                                child: pw.Text(
                                  '• ${it['product_name'] ?? it['name'] ?? ''} x${it['quantity']}',
                                  style: pw.TextStyle(
                                    font: ttf,
                                    fontSize: 9,
                                    color: PdfColors.grey700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            );
          },
        ),
      );

      final bytes = await doc.save();
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'user_${username}_info.pdf',
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi khi xuất PDF: $e')));
    }
  }

  // Helper để tạo row thông tin trong PDF
  pw.Widget _buildPdfInfoRow(
    pw.Font font,
    String label,
    String value, {
    bool isSmallText = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(
                font: font,
                fontSize: 10,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                font: font,
                fontSize: isSmallText ? 8 : 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Show a full screen with user info and export PDF button
  Future<void> _showUserDetailsDialog() async {
    if (lastFetchedUserRow == null) {
      await fetchUserInfo();
    }
    final user = lastFetchedUserRow;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không lấy được thông tin user')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileDetailScreen(
          userInfo: user,
          daysSinceCreation: daysSinceCreation,
          onExportPdf: () async {
            await _exportUserPdf(user);
          },
        ),
      ),
    );
  }

  // XÓA fetchUserOrders - không cần fetch từ server nữa

  void loadCartFromStorage() async {
    if (username == null) return;
    List<Map<String, dynamic>> savedCart = await CartService.loadCart(
      username!,
    );
    setState(() {
      cart = savedCart;
    });
  }

  Future<void> fetchProducts() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(
        Uri.parse("${productsApiBase}get_products.php"),
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is List) {
          products = decoded;
        } else if (decoded is Map && decoded.containsKey('data')) {
          products = List<Map<String, dynamic>>.from(decoded['data']);
        } else {
          products = [];
        }
      } else {
        products = [];
      }
    } catch (e) {
      products = [];
    }
    setState(() => isLoading = false);
  }

  // Removed best-sellers helper — the UI no longer shows a separate
  // "Sản phẩm bán chạy" section; the main product grid displays all items.

  List<String> getCategories() {
    // Prefer server-provided categories when available. Return only real
    // categories (do not include a generic "Tất cả" entry here). The Home
    // screen already displays "Tất cả sản phẩm" in the main tab.
    
    // Dùng Map để loại bỏ trùng lặp (case-insensitive)
    final Map<String, String> catsMap = {};
    
    // Kiểm tra xem có sản phẩm nào có category từ server không
    bool hasServerCategory = false;
    for (var p in products) {
      final c = (p['category'] ?? '').toString().trim();
      if (c.isNotEmpty) {
        // Dùng lowercase làm key để tránh trùng lặp iPhone/iphone
        final key = c.toLowerCase();
        // Giữ lại tên gốc (có thể có chữ hoa đẹp hơn)
        if (!catsMap.containsKey(key)) {
          catsMap[key] = c;
        }
        hasServerCategory = true;
      }
    }

    // Nếu server có trả về categories, chỉ dùng categories từ server
    // Nếu không có, mới dùng fallback categories
    if (!hasServerCategory && catsMap.isEmpty) {
      return ['iPhone', 'Samsung', 'iPad', 'Laptop', 'Phụ kiện', 'Khác'];
    }

    return catsMap.values.toList();
  }

  List<Map<String, dynamic>> productsByCategory(String category) {
    if (category == 'Tất cả')
      return products.map((e) => Map<String, dynamic>.from(e)).toList();

    final List<Map<String, dynamic>> matched = [];

    // If products include a `category` field from server, use it for exact match.
    bool serverHasCategory = products.any(
      (p) => (p['category'] ?? '').toString().trim().isNotEmpty,
    );

    if (serverHasCategory) {
      for (var p in products) {
        final c = (p['category'] ?? '').toString().toLowerCase();
        if (c == category.toLowerCase())
          matched.add(Map<String, dynamic>.from(p));
      }
      return matched;
    }

    // Fallback: keyword-based matching (keeps previous behavior)
    bool matchesKeywords(Map p, List<String> kws) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      final desc = (p['description'] ?? '').toString().toLowerCase();
      for (var k in kws) {
        if (k.isEmpty) continue;
        if (name.contains(k) || desc.contains(k)) return true;
      }
      return false;
    }

    if (category == 'iPhone') {
      for (var p in products) {
        if (matchesKeywords(p, ['iphone', 'apple']))
          matched.add(Map<String, dynamic>.from(p));
      }
    } else if (category == 'Samsung') {
      for (var p in products) {
        if (matchesKeywords(p, ['samsung', 'galaxy']))
          matched.add(Map<String, dynamic>.from(p));
      }
    } else if (category == 'iPad') {
      for (var p in products) {
        if (matchesKeywords(p, ['ipad']))
          matched.add(Map<String, dynamic>.from(p));
      }
    } else if (category == 'Laptop') {
      for (var p in products) {
        if (matchesKeywords(p, [
          'laptop',
          'macbook',
          'notebook',
          'acer',
          'asus',
          'dell',
          'hp',
          'lenovo',
        ]))
          matched.add(Map<String, dynamic>.from(p));
      }
    } else if (category == 'Phụ kiện') {
      for (var p in products) {
        if (matchesKeywords(p, [
          'case',
          'ốp',
          'cáp',
          'sạc',
          'charger',
          'tai nghe',
          'earbuds',
          'adapter',
        ]))
          matched.add(Map<String, dynamic>.from(p));
      }
    } else if (category == 'Khác') {
      // Khác = everything not matched by other categories
      final matchedIds = <String>{};
      for (var c in getCategories()) {
        if (c == 'Tất cả' || c == 'Khác') continue;
        final list = productsByCategory(c);
        for (var it in list) matchedIds.add(it['id'].toString());
      }
      for (var p in products) {
        if (!matchedIds.contains(p['id'].toString()))
          matched.add(Map<String, dynamic>.from(p));
      }
    }

    return matched;
  }

  String formatPrice(dynamic price) {
    // Nếu price đã là số, dùng trực tiếp
    if (price is int || price is double) {
      return NumberFormat("#,###", "vi_VN").format(price) + "₫";
    }
    
    // Nếu là string, parse thành số
    final priceStr = price.toString();
    
    // Thử parse trực tiếp (nếu là "24000000")
    final directParse = int.tryParse(priceStr);
    if (directParse != null) {
      return NumberFormat("#,###", "vi_VN").format(directParse) + "₫";
    }
    
    // Thử parse với double (nếu là "24000000.0")
    final doubleParse = double.tryParse(priceStr);
    if (doubleParse != null) {
      return NumberFormat("#,###", "vi_VN").format(doubleParse.toInt()) + "₫";
    }
    
    // Nếu có dấu phẩy hoặc dấu chấm, xóa chúng rồi parse
    // "24.000.000" hoặc "24,000,000" → "24000000"
    final cleaned = priceStr.replaceAll(RegExp(r"[,.]"), "");
    final value = int.tryParse(cleaned) ?? 0;
    return NumberFormat("#,###", "vi_VN").format(value) + "₫";
  }

  String buildImageUrl(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString().trim();
    if (s.startsWith("http")) return s;
    if (s.startsWith("/")) return "http://10.0.2.2:8080$s";
    return "http://10.0.2.2:8080/flutter_api/$s";
  }

  void addToCart(Map<String, dynamic> p) {
    setState(() {
      int index = cart.indexWhere(
        (item) => item['id'].toString() == p['id'].toString(),
      );
      if (index >= 0) {
        cart[index]['quantity'] = (cart[index]['quantity'] ?? 1) + 1;
      } else {
        final newItem = Map<String, dynamic>.from(p);
        newItem['quantity'] = 1;
        cart.add(newItem);
      }
    });
    if (username != null) CartService.saveCart(username!, cart);
    // After adding an item, show the cart tab so the user sees their cart
    setState(() => _currentIndex = 2);
  }

  void removeFromCart(Map<String, dynamic> item) {
    setState(() => cart.remove(item));
    if (username != null) CartService.saveCart(username!, cart);
  }

  Future<void> logout() async {
    await CartService.logout();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  List<Map<String, dynamic>> getFeaturedProducts() {
    // Lọc sản phẩm có featured = 1 hoặc is_featured = 1
    final featured = products.where((p) {
      final isFeatured = p['is_featured'] ?? p['featured'];
      return isFeatured == 1 || isFeatured == '1' || isFeatured == true;
    }).toList();
    
    // CHỈ trả về sản phẩm được đánh dấu, không fallback
    return featured.take(6).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Widget buildHomeTab() {
    final featuredProducts = getFeaturedProducts();
    
    return RefreshIndicator(
      onRefresh: fetchProducts,
      child: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sản phẩm nổi bật
                  if (featuredProducts.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.star, color: Colors.amber, size: 24),
                        const SizedBox(width: 8),
                        const Text(
                          "Sản phẩm nổi bật",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 240,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: featuredProducts.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, index) {
                          final p = featuredProducts[index];
                          return SizedBox(
                            width: 150,
                            child: _buildFeaturedProductCard(p),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  
                  // Tất cả sản phẩm
                  const Text(
                    "Tất cả sản phẩm",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.75,
                          mainAxisSpacing: 15,
                          crossAxisSpacing: 15,
                        ),
                    itemBuilder: (c, i) {
                      final p = Map<String, dynamic>.from(products[i]);
                      return productItem(p);
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildFeaturedProductCard(Map<String, dynamic> product) {
    final imageUrl = buildImageUrl(product['image']);
    return InkWell(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: product),
          ),
        );
        if (result != null && result is Map<String, dynamic>) {
          addToCart(result);
        }
      },
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: Image.network(
                    imageUrl,
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 140,
                      color: Colors.grey[200],
                      child: const Icon(Icons.broken_image, size: 40),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.star, color: Colors.white, size: 12),
                        SizedBox(width: 2),
                        Text(
                          'HOT',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatPrice(product['price']),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildCategoriesTab() {
    final cats = getCategories();
    return isLoading
        ? const Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Danh mục",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    itemCount: cats.length,
                    itemBuilder: (c, i) {
                      final cat = cats[i];
                      final items = productsByCategory(cat);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 160,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (_, idx) => SizedBox(
                                width: 140,
                                child: productCard(items[idx]),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
  }

  Widget buildCartTab() {
    return CartScreen(
      username: username ?? '',
      cartItems: cart,
      onRemove: (item) => removeFromCart(item),
      onOrderPlaced: (result) async {
        // Sau khi đặt hàng, thêm vào orders và lưu local
        if (result.containsKey('order') && result['order'] != null) {
          final newOrder = Map<String, dynamic>.from(result['order']);
          setState(() {
            orders.insert(0, newOrder);
            _currentIndex = 3;
          });
          
          // Lưu vào local (dùng user_id)
          final prefs = await SharedPreferences.getInstance();
          final userId = prefs.getString('user_id') ?? '';
          if (userId.isNotEmpty) {
            await OrderService.saveOrders(userId, orders);
          }
        } else {
          setState(() => _currentIndex = 3);
        }
      },
    );
  }

  Widget buildAccountTab() {
  return SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header với avatar và tên
          Row(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.blue.shade100,
                backgroundImage:
                    lastFetchedUserRow != null &&
                        lastFetchedUserRow!['avatar'] != null &&
                        lastFetchedUserRow!['avatar'].toString().isNotEmpty
                    ? NetworkImage(buildImageUrl(lastFetchedUserRow!['avatar']))
                    : null,
                child:
                    lastFetchedUserRow == null ||
                        lastFetchedUserRow!['avatar'] == null ||
                        lastFetchedUserRow!['avatar'].toString().isEmpty
                    ? Text(
                        ((displayName ?? username) ?? 'U')
                            .substring(0, 1)
                            .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName ?? (username ?? ''),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      username ?? '',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                    if (_detailedTimeSinceCreation != null)
                      Text(
                        'Tạo cách đây: $_detailedTimeSinceCreation',
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () async {
                  final ctrl = TextEditingController(
                    text: displayName ?? username ?? '',
                  );
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Chỉnh sửa tên hiển thị'),
                      content: TextField(
                        controller: ctrl,
                        decoration: const InputDecoration(
                          labelText: 'Tên hiển thị',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Hủy'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Lưu'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    final newName = ctrl.text.trim();
                    await CartService.saveDisplayName(newName);
                    setState(() => displayName = newName);
                  }
                },
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Chỉnh sửa',
              ),
            ],
          ),
          
          const SizedBox(height: 24),

          // Button Thông tin tài khoản
          _buildMenuButton(
            icon: Icons.person_outline,
            iconColor: Colors.blue,
            title: 'Thông tin tài khoản',
            onTap: () async {
              await _showUserDetailsDialog();
            },
          ),
          
          const SizedBox(height: 12),

          // Button Lịch sử mua hàng
          _buildMenuButton(
            icon: Icons.shopping_bag_outlined,
            iconColor: Colors.orange,
            title: 'Lịch sử mua hàng',
            subtitle: 'Tổng số đơn: ${orders.length}',
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              final userId = prefs.getString('user_id') ?? '';
              
              if (userId.isEmpty) return;
              
              // Navigate to order history screen
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => OrderHistoryScreen(
                    userId: userId,
                    username: username ?? '',
                    orders: orders,
                  ),
                ),
              );
              
              // Load lại từ local khi quay về
              await loadOrdersFromStorage();
            },
          ),
          
          const SizedBox(height: 12),

          // Button Đổi mật khẩu
          _buildMenuButton(
            icon: Icons.lock_outline,
            iconColor: Colors.green,
            title: 'Đổi mật khẩu',
            onTap: () async {
              await _showChangePasswordDialog();
            },
          ),
          
          const SizedBox(height: 12),

          // Button Đăng xuất
          _buildMenuButton(
            icon: Icons.logout,
            iconColor: Colors.red,
            title: 'Đăng xuất',
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Đăng xuất'),
                  content: const Text('Bạn có chắc muốn đăng xuất không?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Hủy'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(c, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: const Text('Đăng xuất'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                await logout();
              }
            },
          ),

          const SizedBox(height: 24),
        ],
      ),
    ),
  );
}

// Helper widgets - thêm vào cuối class _HomeScreenState
Widget _buildMenuButton({
  required IconData icon,
  required Color iconColor,
  required String title,
  String? subtitle,
  required VoidCallback onTap,
}) {
  return Card(
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400]),
          ],
        ),
      ),
    ),
  );
}

Widget _buildOrderInfo(String label, String value) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            '$label:',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

Color _getStatusColor(dynamic status) {
  final s = (status ?? '').toString().toLowerCase();
  if (s == 'pending') return Colors.orange;
  if (s == 'completed') return Colors.green;
  if (s == 'cancelled') return Colors.red;
  return Colors.grey;
}

String _getStatusText(dynamic status) {
  final s = (status ?? '').toString().toLowerCase();
  if (s == 'pending') return 'Đang xử lý';
  if (s == 'completed') return 'Hoàn thành';
  if (s == 'cancelled') return 'Đã hủy';
  return 'Không rõ';
}

Future<void> _showChangePasswordDialog() async {
  final oldPasswordCtrl = TextEditingController();
  final newPasswordCtrl = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();

  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Đổi mật khẩu'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: oldPasswordCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Mật khẩu cũ',
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: newPasswordCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Mật khẩu mới',
              prefixIcon: Icon(Icons.lock),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: confirmPasswordCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Xác nhận mật khẩu mới',
              prefixIcon: Icon(Icons.lock),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: () {
            if (newPasswordCtrl.text != confirmPasswordCtrl.text) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Mật khẩu xác nhận không khớp')),
              );
              return;
            }
            if (newPasswordCtrl.text.length < 4) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Mật khẩu phải có ít nhất 4 ký tự')),
              );
              return;
            }
            Navigator.pop(c, true);
          },
          child: const Text('Đổi mật khẩu'),
        ),
      ],
    ),
  );

  if (ok == true) {
    // Call API to change password
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final response = await http.post(
        Uri.parse('http://10.0.2.2:8080/flutter_api/users/change_password.php'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username,
          'old_password': oldPasswordCtrl.text,
          'new_password': newPasswordCtrl.text,
        }),
      );

      Navigator.pop(context); // Close loading

      final decoded = json.decode(response.body);
      
      if (decoded['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đổi mật khẩu thành công!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(decoded['message'] ?? 'Lỗi khi đổi mật khẩu'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi kết nối: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

  Widget productCard(Map<String, dynamic> product) {
    final imageUrl = buildImageUrl(product['image']);
    return InkWell(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: product),
          ),
        );
        if (result != null && result is Map<String, dynamic>) {
          addToCart(result);
          // navigate to cart tab so user sees the added item
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  errorBuilder: (c, e, s) => Container(
                    color: Colors.grey[200],
                    child: const Icon(Icons.error_outline, color: Colors.red),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    formatPrice(product['price']),
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget productItem(Map<String, dynamic> product) {
    final imageUrl = buildImageUrl(product['image']);
    return Stack(
      children: [
        InkWell(
          onTap: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProductDetailScreen(product: product),
              ),
            );
            if (result != null && result is Map<String, dynamic>) {
              addToCart(result);
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey[200],
                        child: const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ),
                ),
                // no per-product badge here; cart count shown in bottom nav
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product['name'] ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        formatPrice(product['price']),
                        style: const TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: InkWell(
            onTap: () {
              addToCart(product);
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.add_shopping_cart,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      buildHomeTab(),
      buildCategoriesTab(),
      buildCartTab(),
      buildAccountTab(),
    ];

    if (username == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final double _topBarHeight = MediaQuery.of(context).viewInsets.bottom > 0
        ? 70.0
        : 110.0;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.phone_iphone, color: Colors.blue, size: 28),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'TECHSTORE',
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Cửa hàng điện tử',
                        style: TextStyle(fontSize: 10, color: Colors.black54),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            Stack(
              children: [
                IconButton(
                  onPressed: () => setState(() => _currentIndex = 2),
                  icon: const Icon(
                    Icons.shopping_cart_outlined,
                    color: Colors.black87,
                  ),
                ),
                if (cart.isNotEmpty)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${cart.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TextField(
                      onSubmitted: (q) {
                        final term = q.trim().toLowerCase();
                        if (term.isEmpty) {
                          fetchProducts();
                        } else {
                          setState(() {
                            products = products.where((p) {
                              final n = (p['name'] ?? '')
                                  .toString()
                                  .toLowerCase();
                              final d = (p['description'] ?? '')
                                  .toString()
                                  .toLowerCase();
                              return n.contains(term) || d.contains(term);
                            }).toList();
                          });
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Tìm kiếm điện thoại, phụ kiện...',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.black54,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IconButton(
                    onPressed: () => fetchProducts(),
                    icon: const Icon(Icons.tune, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          /// Nội dung tab
          Expanded(child: tabs[_currentIndex]),
        ],
      ),

     
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 8,
        selectedFontSize: 13,
        unselectedFontSize: 12,
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        showUnselectedLabels: true,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        selectedItemColor: Colors.blue.shade800,
        unselectedItemColor: Colors.black54,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined, size: 26),
            label: 'Trang chủ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view, size: 26),
            label: 'Danh mục',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart, size: 26),
            label: 'Giỏ hàng',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline, size: 26),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}

