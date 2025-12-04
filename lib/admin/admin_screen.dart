import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' show basename;
import 'package:http_parser/http_parser.dart';
import 'package:shopapp/screens/login_screen.dart';
import 'package:shopapp/admin/product_form_dialog.dart';
import 'package:shopapp/utils/price_formatter.dart';
import 'package:intl/intl.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int selectedIndex = 0;

  final List<String> menuItems = [
    'Tổng quan',
    'Sản phẩm',
    'Đơn hàng',
    'Người dùng',
    'Doanh thu',
  ];

  final List<IconData> menuIcons = [
    Icons.dashboard,
    Icons.shopping_bag,
    Icons.receipt_long,
    Icons.people,
    Icons.attach_money,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.deepPurple),
              child: Center(
                child: Text(
                  'Admin Menu',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            ...List.generate(
              menuItems.length,
              (index) => ListTile(
                leading: Icon(
                  menuIcons[index],
                  color: selectedIndex == index
                      ? Colors.deepPurple
                      : Colors.black54,
                ),
                title: Text(menuItems[index]),
                selected: selectedIndex == index,
                onTap: () {
                  setState(() => selectedIndex = index);
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
      appBar: AppBar(
        title: Text(menuItems[selectedIndex]),
        backgroundColor: Colors.deepPurple,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (selectedIndex) {
      case 0:
        return const DashboardView();
      case 1:
        return const ProductListView();
      case 2:
        return const OrderListView();
      case 3:
        return UserManagerScreen();
      case 4:
        return const RevenueView();
      default:
        return const Center(child: Text("Trang không tồn tại"));
    }
  }
}

//////////////////////////////////////////////////////////////////////////
class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  Map<String, dynamic> stats = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchStats();
  }

  Future<void> fetchStats() async {
    setState(() => isLoading = true);
    try {
      // Fetch products count
      final productsRes = await http.get(
        Uri.parse("http://10.0.2.2:8080/flutter_api/products/get_products.php"),
      );
      
      // Fetch orders count
      final ordersRes = await http.get(
        Uri.parse("http://10.0.2.2:8080/flutter_api/orders/get_all_orders.php"),
      );
      
      // Fetch users count
      final usersRes = await http.get(
        Uri.parse("http://10.0.2.2:8080/flutter_api/users/get_all_users.php"),
      );

      int productsCount = 0;
      int ordersCount = 0;
      int usersCount = 0;
      double totalRevenue = 0;

      if (productsRes.statusCode == 200) {
        final data = json.decode(productsRes.body);
        if (data is List) {
          productsCount = data.length;
        } else if (data is Map && data.containsKey('data')) {
          productsCount = (data['data'] as List).length;
        }
      }

      if (ordersRes.statusCode == 200) {
        final data = json.decode(ordersRes.body);
        if (data['status'] == 'success') {
          final ordersList = data['data'] as List;
          ordersCount = ordersList.length;
          
          // Calculate total revenue - CHỈ tính đơn hàng COMPLETED
          for (var order in ordersList) {
            final status = order['status']?.toString().toLowerCase() ?? '';
            if (status == 'completed') {
              final amount = double.tryParse(order['total_amount']?.toString() ?? '0') ?? 0;
              totalRevenue += amount;
            }
          }
        }
      }

      if (usersRes.statusCode == 200) {
        final data = json.decode(usersRes.body);
        if (data['status'] == 'success') {
          usersCount = (data['data'] as List).length;
        }
      }

      setState(() {
        stats = {
          'products': productsCount,
          'orders': ordersCount,
          'users': usersCount,
          'revenue': totalRevenue,
        };
      });
    } catch (e) {
      // ignore
    }
    setState(() => isLoading = false);
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color color,
    required String title,
    required String value,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, color.withOpacity(0.7)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28, color: Colors.white),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: fetchStats,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Welcome header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.deepPurple, Colors.deepPurple.shade300],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.admin_panel_settings, size: 48, color: Colors.white),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Chào mừng Admin!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Quản lý cửa hàng của bạn',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Stats grid
            const Text(
              'Thống kê tổng quan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            // Row 1
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.shopping_bag,
                    color: Colors.blue,
                    title: 'Sản phẩm',
                    value: '${stats['products'] ?? 0}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.receipt_long,
                    color: Colors.orange,
                    title: 'Đơn hàng',
                    value: '${stats['orders'] ?? 0}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            
            // Row 2
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.people,
                    color: Colors.green,
                    title: 'Người dùng',
                    value: '${stats['users'] ?? 0}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.attach_money,
                    color: Colors.purple,
                    title: 'Doanh thu',
                    value: PriceFormatter.format(stats['revenue'] ?? 0),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Quick actions
            const Text(
              'Thao tác nhanh',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Xác nhận đăng xuất'),
                          content: const Text('Bạn có chắc muốn đăng xuất?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Hủy'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(
                                    builder: (context) => const LoginScreen(),
                                  ),
                                  (Route<dynamic> route) => false,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                              ),
                              child: const Text('Đăng xuất'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Đăng xuất'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
      ),
    );
  }
}

//////////////////////////////////////////////////////////////////////////
class ProductListView extends StatefulWidget {
  const ProductListView({super.key});

  @override
  State<ProductListView> createState() => _ProductListViewState();
}

class _ProductListViewState extends State<ProductListView> {
  List products = [];
  bool loading = true;
  final String baseURL = "http://10.0.2.2:8080/flutter_api/products/";

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    setState(() => loading = true);
    try {
      final res = await http.get(Uri.parse("${baseURL}get_products.php"));
      final jsonRes = json.decode(res.body);
      if (jsonRes is List) {
        setState(() {
          products = jsonRes;
          loading = false;
        });
      } else {
        setState(() => loading = false);
      }
    } catch (e) {
      setState(() => loading = false);
    }
  }

  Future<void> deleteProduct(String id) async {
    try {
      final response = await http.get(
        Uri.parse("${baseURL}delete_products.php?id=$id"),
      );
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Xóa sản phẩm thành công')),
        );
        fetchProducts();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: ${jsonResponse['message']}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  List<String> _getExistingCategories() {
    final Set<String> cats = {};
    for (var p in products) {
      final c = (p['category'] ?? '').toString().trim();
      if (c.isNotEmpty) {
        cats.add(c);
      }
    }
    cats.addAll(['iPhone', 'Samsung', 'iPad', 'Laptop', 'Phụ kiện']);
    return cats.toList()..sort();
  }

  void showProductForm({Map? product}) async {
    await showDialog(
      context: context,
      builder: (context) => ProductFormDialog(
        product: product != null ? Map<String, dynamic>.from(product) : null,
        existingCategories: _getExistingCategories(),
        onSave: (data, imageFile, webBytes) async {
          // Show loading
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => const Center(child: CircularProgressIndicator()),
          );

          try {
            final isEdit = product != null;
            final uri = Uri.parse(
              baseURL + (isEdit ? 'update_products.php' : 'add_products.php'),
            );
            
            final request = http.MultipartRequest('POST', uri);
            
            // Add fields
            if (isEdit) {
              request.fields['id'] = data['id'].toString();
            }
            request.fields['name'] = data['name'];
            request.fields['price'] = data['price'];
            request.fields['description'] = data['description'];
            request.fields['category'] = data['category'];
            request.fields['is_featured'] = data['is_featured'] ?? '0';

            // Add image if selected
            if (imageFile != null) {
              request.files.add(
                await http.MultipartFile.fromPath(
                  'image',
                  imageFile.path,
                  filename: basename(imageFile.path),
                  contentType: MediaType('image', 'jpeg'),
                ),
              );
            } else if (webBytes != null) {
              request.files.add(
                http.MultipartFile.fromBytes(
                  'image',
                  webBytes,
                  filename: 'upload.jpg',
                  contentType: MediaType('image', 'jpeg'),
                ),
              );
            }

            final streamed = await request.send();
            final resp = await http.Response.fromStream(streamed);
            final js = json.decode(resp.body);
            
            Navigator.pop(context); // Close loading

            if (js['status'] == 'success') {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isEdit ? 'Cập nhật thành công' : 'Thêm sản phẩm thành công'),
                ),
              );
              fetchProducts();
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Lỗi: ${js['message'] ?? ''}')),
              );
            }
          } catch (e) {
            Navigator.pop(context); // Close loading
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Lỗi: $e')),
            );
          }
        },
      ),
    );
  }

  void _oldShowProductForm_DELETE_THIS({Map? product}) {
    final nameCtrl = TextEditingController(text: product?['name'] ?? '');
    final priceCtrl = TextEditingController(text: product?['price']?.toString() ?? '');
    final descriptionCtrl = TextEditingController(text: product?['description'] ?? '');
    final categoryCtrl = TextEditingController(text: product?['category'] ?? '');
    File? selectedImage;
    Uint8List? webImageBytes;

    Future<void> pickImage(StateSetter setStateDialog) async {
      try {
        final picker = ImagePicker();
        final pickedFile = await picker.pickImage(source: ImageSource.gallery);
        if (pickedFile != null) {
          if (kIsWeb) {
            webImageBytes = await pickedFile.readAsBytes();
            setStateDialog(() {});
          } else {
            selectedImage = File(pickedFile.path);
            setStateDialog(() {});
          }
        }
      } catch (e) {
        // ignore
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            Widget buildImagePreview() {
              if (webImageBytes != null) {
                return Image.memory(webImageBytes!, height: 120, fit: BoxFit.cover);
              } else if (selectedImage != null) {
                return Image.file(selectedImage!, height: 120, fit: BoxFit.cover);
              } else if (product != null && product['image'] != null) {
                return Image.network(product['image'], height: 120, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(height: 120, color: Colors.grey[200], child: const Center(child: Text('Không thể tải ảnh'))));
              }
              return Container(height: 120, color: Colors.grey[200], child: const Center(child: Text('Chưa chọn ảnh')));
            }

            return AlertDialog(
              title: Text(product == null ? 'Thêm sản phẩm' : 'Sửa sản phẩm'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Tên sản phẩm')),
                    const SizedBox(height: 8),
                    TextField(controller: priceCtrl, decoration: const InputDecoration(labelText: 'Giá'), keyboardType: TextInputType.number),
                    const SizedBox(height: 8),
                    TextField(controller: categoryCtrl, decoration: const InputDecoration(labelText: 'Danh mục (ví dụ: iPhone, Laptop, Phụ kiện)')),
                    const SizedBox(height: 8),
                    TextField(controller: descriptionCtrl, decoration: const InputDecoration(labelText: 'Mô tả'), maxLines: 3),
                    const SizedBox(height: 10),
                    buildImagePreview(),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(onPressed: () => pickImage(setStateDialog), icon: const Icon(Icons.image), label: const Text('Chọn ảnh')),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
                ElevatedButton(
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final price = priceCtrl.text.trim();
                    final desc = descriptionCtrl.text.trim();
                    final category = categoryCtrl.text.trim().isEmpty ? 'Khác' : categoryCtrl.text.trim();

                    if (name.isEmpty || price.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tên và giá không được để trống')));
                      return;
                    }

                    Navigator.pop(context);
                    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));

                    try {
                      if (product == null) {
                        final uri = Uri.parse(baseURL + 'add_products.php');
                        final request = http.MultipartRequest('POST', uri);
                        request.fields['name'] = name;
                        request.fields['price'] = price;
                        request.fields['description'] = desc;
                        request.fields['category'] = category;

                        if (selectedImage != null) {
                          request.files.add(await http.MultipartFile.fromPath('image', selectedImage!.path, filename: basename(selectedImage!.path), contentType: MediaType('image', 'jpeg')));
                        } else if (webImageBytes != null) {
                          request.files.add(http.MultipartFile.fromBytes('image', webImageBytes!, filename: 'upload.jpg', contentType: MediaType('image', 'jpeg')));
                        }

                        final streamed = await request.send();
                        final resp = await http.Response.fromStream(streamed);
                        final js = json.decode(resp.body);
                        Navigator.pop(context);
                        if (js['status'] == 'success') {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thêm sản phẩm thành công')));
                          fetchProducts();
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: ' + (js['message'] ?? ''))));
                        }
                      } else {
                        final uri = Uri.parse(baseURL + 'update_products.php');
                        final request = http.MultipartRequest('POST', uri);
                        request.fields['id'] = product['id'].toString();
                        request.fields['name'] = name;
                        request.fields['price'] = price;
                        request.fields['description'] = desc;
                        request.fields['category'] = category;

                        if (selectedImage != null) {
                          request.files.add(await http.MultipartFile.fromPath('image', selectedImage!.path, filename: basename(selectedImage!.path), contentType: MediaType('image', 'jpeg')));
                        } else if (webImageBytes != null) {
                          request.files.add(http.MultipartFile.fromBytes('image', webImageBytes!, filename: 'upload.jpg', contentType: MediaType('image', 'jpeg')));
                        }

                        final streamed = await request.send();
                        final resp = await http.Response.fromStream(streamed);
                        final js = json.decode(resp.body);
                        Navigator.pop(context);
                        if (js['status'] == 'success') {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cập nhật thành công')));
                          fetchProducts();
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: ' + (js['message'] ?? ''))));
                        }
                      }
                    } catch (e) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
                    }
                  },
                  child: const Text('Lưu'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Return a SafeArea + Stack instead of a nested Scaffold so the
    // content won't underlap the outer AppBar and status bar.
    return SafeArea(
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: GridView.builder(
              itemCount: products.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                // make cards a little taller so images can be larger
                childAspectRatio: 0.68,
              ),
              itemBuilder: (context, index) {
                final p = products[index];
                return GestureDetector(
                  onLongPress: () => showProductOptions(p),
                  child: adminProductCard(p),
                );
              },
            ),
          ),
          // Floating action button positioned above the grid
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              onPressed: () => showProductForm(),
              backgroundColor: Colors.deepPurple,
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }

  Widget adminProductCard(Map p) {
    final imageUrl = "http://10.0.2.2:8080${p["image"]}";
    final price = p["price"];
    final formatted = PriceFormatter.format(price);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // image area with rounded top corners and featured badge
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                child: SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                    errorBuilder: (_, __, ___) => Container(height: 170, color: Colors.grey[100], child: const Center(child: Icon(Icons.broken_image, color: Colors.grey))),
                  ),
                ),
              ),
              if (p['featured'] == 1 || p['featured'] == true)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.white70, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.star, color: Colors.amber, size: 18),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p['name'] ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  formatted,
                  style: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void showProductOptions(Map p) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.deepPurple),
                title: const Text("Sửa sản phẩm"),
                onTap: () {
                  Navigator.pop(context);
                  showProductForm(product: p);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text("Xóa sản phẩm"),
                onTap: () async {
                  Navigator.pop(context);
                  deleteProduct(p["id"]);
                },
              ),
              ListTile(
                leading: Icon(p['featured'] == 1 || p['featured'] == true ? Icons.star : Icons.star_border, color: Colors.amber),
                title: Text((p['featured'] == 1 || p['featured'] == true) ? "Bỏ nổi bật" : "Đánh dấu nổi bật"),
                onTap: () async {
                  Navigator.pop(context);
                  toggleFeatured(p);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> toggleFeatured(Map p) async {
    final id = p['id'];
    final current = (p['featured'] == 1 || p['featured'] == true) ? 1 : 0;
    final newVal = current == 1 ? 0 : 1;
    try {
      final url = Uri.parse('${baseURL}set_featured.php?id=$id&featured=$newVal');
      final res = await http.get(url);
      final js = json.decode(res.body);
      if (js['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(js['message'] ?? 'Cập nhật thành công')));
        fetchProducts();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: ' + (js['message'] ?? ''))));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }
}

//////////////////////////////////////////////////////////////////////////
class OrderListView extends StatefulWidget {
  const OrderListView({super.key});

  @override
  State<OrderListView> createState() => _OrderListViewState();
}

class _OrderListViewState extends State<OrderListView> {
  List orders = [];
  bool isLoading = false;
  final String baseURL = "http://10.0.2.2:8080/flutter_api/orders/";

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse("${baseURL}get_orders.php"));
      final data = json.decode(response.body);
      if (data['status'] == 'success') {
        setState(() => orders = data['data']);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
    setState(() => isLoading = false);
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      final response = await http.post(
        Uri.parse("${baseURL}update_order_status.php"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'order_id': orderId, 'status': status}),
      );
      final data = json.decode(response.body);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(data['message'])));
      if (data['status'] == 'success') {
        fetchOrders();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  Future<void> deleteOrder(String orderId) async {
    try {
      final response = await http.post(
        Uri.parse("${baseURL}delete_order.php"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'order_id': orderId}),
      );
      final data = json.decode(response.body);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(data['message'] ?? '')));
      if (data['status'] == 'success') {
        fetchOrders();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (orders.isEmpty) {
      return const Center(child: Text('Không có đơn hàng nào'));
    }

    return ListView.builder(
      itemCount: orders.length,
      padding: const EdgeInsets.all(8),
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            title: Text(
              'Đơn hàng #${order['id']}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Khách hàng: ${order['customer_name']}'),
                Text(
                  'Trạng thái: ${order['status']}',
                  style: TextStyle(
                    color: getStatusColor(order['status']),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  // Some DB values may include decimals (e.g. "52290000.00").
                  // Parse as double safely and format without decimals for display.
                  () {
                    final raw = order['total_amount']?.toString() ?? '0';
                    final value = double.tryParse(raw) ?? 0.0;
                    return 'Tổng tiền: ${NumberFormat('#,###').format(value.round())}₫';
                  }(),
                  style: const TextStyle(
                    color: Colors.deepPurple,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Địa chỉ: ${order['address']}'),
                    Text('Số điện thoại: ${order['phone']}'),
                    Text('Ngày đặt: ${order['created_at']}'),
                    const Divider(),
                    const Text(
                      'Sản phẩm:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ...List.generate(
                      order['items'].length,
                      (i) => ListTile(
                        dense: true,
                        title: Text(order['items'][i]['product_name']),
                        trailing: Text(
                          'x${order['items'][i]['quantity']}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const Divider(),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        // Show explicit "Xác nhận" button for pending orders
                        if ((order['status'] ?? '').toString().toLowerCase() == 'pending')
                          ElevatedButton(
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text('Xác nhận đơn hàng'),
                                  content: const Text('Bạn có chắc muốn xác nhận đơn hàng này?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Hủy')),
                                    ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Xác nhận')),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                updateOrderStatus(order['id'].toString(), 'processing');
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                            ),
                            child: const Text('Xác nhận'),
                          ),

                        ElevatedButton(
                          onPressed: () => updateOrderStatus(
                            order['id'].toString(),
                            'processing',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                          ),
                          child: const Text('Xử lý'),
                        ),
                        ElevatedButton(
                          onPressed: () => updateOrderStatus(
                            order['id'].toString(),
                            'completed',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text('Hoàn thành'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('Xóa đơn hàng'),
                                content: const Text('Bạn có chắc muốn xóa đơn hàng này? Hành động này không thể hoàn tác.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Không')),
                                  ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Xóa')),
                                ],
                              ),
                            );
                            if (ok == true) {
                              deleteOrder(order['id'].toString());
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          child: const Text('Xóa'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

//////////////////////////////////////////////////////////////////////////
class UserManagerScreen extends StatefulWidget {
  @override
  _UserManagerScreenState createState() => _UserManagerScreenState();
}

class _UserManagerScreenState extends State<UserManagerScreen> {
  List users = [];
  bool isLoading = false;
  final String apiUrl = "http://10.0.2.2:8080/flutter_api/users/";

  @override
  void initState() {
    super.initState();
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    setState(() => isLoading = true);
    try {
      final res = await http.get(Uri.parse("${apiUrl}get_user.php"));
      final data = json.decode(res.body);
      if (data["status"] == "success") {
        setState(() => users = data["data"]);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
    setState(() => isLoading = false);
  }

  Future<void> updateUser(Map user) async {
    try {
      final response = await http.post(
        Uri.parse("${apiUrl}update_user.php"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(user),
      );
      final data = json.decode(response.body);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(data["message"])));
      if (data["status"] == "success") {
        fetchUsers();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  Future<void> deleteUser(String id) async {
    try {
      final response = await http.get(
        Uri.parse("${apiUrl}delete_user.php?id=$id"),
      );
      final data = json.decode(response.body);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(data["message"])));

      if (data["status"] == "success") {
        fetchUsers();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  void showEditDialog(Map user) {
    final usernameCtrl = TextEditingController(text: user['username']);
    final emailCtrl = TextEditingController(text: user['email']);
    String selectedRole = user['role'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Chỉnh sửa người dùng'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: usernameCtrl,
                decoration: InputDecoration(labelText: 'Tên đăng nhập'),
              ),
              TextField(
                controller: emailCtrl,
                decoration: InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
              DropdownButtonFormField<String>(
                value: selectedRole,
                items: ['user', 'admin'].map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(role.toUpperCase()),
                  );
                }).toList(),
                onChanged: (value) => selectedRole = value!,
                decoration: InputDecoration(labelText: 'Vai trò'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              updateUser({
                'id': user['id'],
                'username': usernameCtrl.text,
                'email': emailCtrl.text,
                'role': selectedRole,
              });
            },
            child: Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      itemCount: users.length,
      padding: EdgeInsets.all(8),
      itemBuilder: (context, i) {
        final user = users[i];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Text(user["username"][0].toUpperCase()),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            title: Text(user["username"]),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user["email"]),
                Text(
                  'Vai trò: ${user["role"]?.toUpperCase() ?? "USER"}',
                  style: TextStyle(
                    color: user["role"] == 'admin' ? Colors.red : Colors.grey,
                  ),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => showEditDialog(user),
                ),
                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text('Xác nhận xóa'),
                      content: Text(
                        'Bạn có chắc muốn xóa người dùng ${user["username"]}?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Hủy'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            deleteUser(user["id"].toString());
                          },
                          child: Text('Xóa'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

//////////////////////////////////////////////////////////////////////////
class RevenueView extends StatefulWidget {
  const RevenueView({super.key});

  @override
  State<RevenueView> createState() => _RevenueViewState();
}

class _RevenueViewState extends State<RevenueView> {
  bool isLoading = true;
  Map<String, dynamic> revenueData = {};
  final String baseURL = "http://10.0.2.2:8080/flutter_api/revenue/";

  @override
  void initState() {
    super.initState();
    fetchRevenueData();
  }

  Future<void> fetchRevenueData() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse("${baseURL}get_revenue.php"));
      final data = json.decode(response.body);
      if (data['status'] == 'success') {
        setState(() => revenueData = data['data']);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: fetchRevenueData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Tổng quan
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tổng quan',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStatBox(
                        'Tổng đơn hàng',
                        '${revenueData['total']?['total_orders'] ?? 0}',
                        Icons.shopping_cart,
                        Colors.blue,
                      ),
                      _buildStatBox(
                        'Tổng doanh thu',
                        () {
                          final revenue = revenueData['total']?['total_revenue'];
                          if (revenue == null) return '0₫';
                          final value = double.tryParse(revenue.toString()) ?? 0;
                          return '${NumberFormat('#,###').format(value.toInt())}₫';
                        }(),
                        Icons.attach_money,
                        Colors.green,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Thống kê theo ngày
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '7 ngày gần đây',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ...List.generate(revenueData['daily']?.length ?? 0, (index) {
                    final daily = revenueData['daily'][index];
                    final revenue = double.tryParse(daily['total_revenue']?.toString() ?? '0') ?? 0;
                    return ListTile(
                      title: Text(daily['date'] ?? ''),
                      subtitle: Text('${daily['order_count'] ?? 0} đơn hàng'),
                      trailing: Text(
                        '${NumberFormat('#,###').format(revenue.toInt())}₫',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Thống kê theo tháng
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Theo tháng',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ...List.generate(revenueData['monthly']?.length ?? 0, (
                    index,
                  ) {
                    final monthly = revenueData['monthly'][index];
                    final revenue = double.tryParse(monthly['total_revenue']?.toString() ?? '0') ?? 0;
                    return ListTile(
                      title: Text(monthly['month'] ?? ''),
                      subtitle: Text('${monthly['order_count'] ?? 0} đơn hàng'),
                      trailing: Text(
                        '${NumberFormat('#,###').format(revenue.toInt())}₫',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
