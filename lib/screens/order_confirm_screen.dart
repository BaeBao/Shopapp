import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:shopapp/services/CartService.dart';

class OrderConfirmScreen extends StatefulWidget {
  final List<Map<String, dynamic>> orderItems;
  final double total;
  // If provided, we're editing an existing order
  final int? orderId;
  final bool isEditing;
  final String? initialName;
  final String? initialAddress;
  final String? initialPhone;

  const OrderConfirmScreen({
    super.key,
    required this.orderItems,
    required this.total,
    this.orderId,
    this.isEditing = false,
    this.initialName,
    this.initialAddress,
    this.initialPhone,
  });

  @override
  State<OrderConfirmScreen> createState() => _OrderConfirmScreenState();
}

class _OrderConfirmScreenState extends State<OrderConfirmScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController addressController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  bool isLoading = false;

  String formatPrice(dynamic price) {
    if (price is int || price is double) {
      return NumberFormat("#,###", "vi_VN").format(price) + "₫";
    }
    final priceStr = price.toString();
    final directParse = double.tryParse(priceStr);
    if (directParse != null) {
      return NumberFormat("#,###", "vi_VN").format(directParse) + "₫";
    }
    final cleaned = priceStr.replaceAll(RegExp(r"[,.]"), "");
    final value = int.tryParse(cleaned) ?? 0;
    return NumberFormat("#,###", "vi_VN").format(value) + "₫";
  }

  Future<void> placeOrder() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => isLoading = true);

    final username = await CartService.getLoggedInUser();

    // Build payload; include username only if present (guest checkout supported)
    final Map<String, dynamic> orderData = {
      "name": nameController.text,
      "address": addressController.text,
      "phone": phoneController.text,
      "items": widget.orderItems.map((item) {
        return {
          "id": item["id"],
          "quantity": item["quantity"] ?? 1,
          "price": double.tryParse(item["price"].toString()) ?? 0,
        };
      }).toList(),
    };

    // If editing, include order_id so server updates instead of creating
    if (widget.isEditing && widget.orderId != null) {
      orderData['order_id'] = widget.orderId;
    }

    if (username != null && username.isNotEmpty) {
      orderData['username'] = username;
    }

    try {
      final endpoint = widget.isEditing && widget.orderId != null
          ? "http://10.0.2.2:8080/flutter_api/orders/update_order.php"
          : "http://10.0.2.2:8080/flutter_api/orders/create_order.php";

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(orderData),
      );

      final decoded = jsonDecode(response.body);

      if (decoded["status"] == "success") {
        // Nếu là tạo đơn mới thì xóa giỏ hàng
        if (!(widget.isEditing)) {
          // Xóa giỏ hàng sau khi đặt thành công (trong storage)
          // If username is null, CartService will clear the guest cart.
          await CartService.clearCart(username);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.isEditing ? "Cập nhật đơn thành công" : "Đặt hàng thành công!")),
        );

        // Build a lightweight order object so the caller can show it immediately.
        final orderObj = {
          'id': decoded['order_id'],
          'status': widget.isEditing ? 'pending' : 'pending',
          'total_amount': widget.total,
          'customer_name': nameController.text,
          'address': addressController.text,
          'phone': phoneController.text,
          'items': widget.orderItems.map((item) => {
            'product_id': item['id'],
            'product_name': item['name'] ?? item['product_name'],
            'name': item['name'] ?? item['product_name'],
            'quantity': item['quantity'] ?? 1,
            'price': double.tryParse(item['price'].toString()) ?? 0,
            'image': item['image'] ?? ''
          }).toList(),
        };

        // Trả về kết quả cho màn hình trước để cập nhật giỏ hàng / lịch sử
        Navigator.pop(context, {"success": true, "order_id": decoded['order_id'], "order": orderObj});
        return;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(decoded["message"] ?? "Lỗi đặt hàng")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Lỗi kết nối: $e")),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    // Prefill fields if editing
    if (widget.isEditing) {
      if (widget.initialName != null) nameController.text = widget.initialName!;
      if (widget.initialAddress != null) addressController.text = widget.initialAddress!;
      if (widget.initialPhone != null) phoneController.text = widget.initialPhone!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Chỉnh sửa đơn hàng' : 'Xác nhận đơn hàng'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header gradient
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.blue, Colors.blue.shade300],
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          widget.isEditing ? Icons.edit_note : Icons.shopping_cart_checkout,
                          size: 64,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.isEditing ? 'Cập nhật thông tin đơn hàng' : 'Hoàn tất đơn hàng của bạn',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tổng: ${formatPrice(widget.total)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Danh sách sản phẩm
                        Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.shopping_bag, color: Colors.blue),
                                    const SizedBox(width: 8),
                                    const Text(
                                      "Sản phẩm",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                ...widget.orderItems.map((item) {
                                  int qty = item['quantity'] ?? 1;
                                  double price = double.tryParse(item['price'].toString()) ?? 0;
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[50],
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            "http://10.0.2.2:8080${item['image']}",
                                            width: 60,
                                            height: 60,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              width: 60,
                                              height: 60,
                                              color: Colors.grey[200],
                                              child: const Icon(Icons.broken_image),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item['name'],
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 15,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                "$qty x ${formatPrice(price)}",
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          formatPrice(qty * price),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Colors.blue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Form thông tin khách hàng
                        Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.person, color: Colors.blue),
                                      const SizedBox(width: 8),
                                      const Text(
                                        "Thông tin khách hàng",
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  
                                  TextFormField(
                                    controller: nameController,
                                    decoration: InputDecoration(
                                      labelText: "Họ và tên *",
                                      hintText: "Nguyễn Văn A",
                                      prefixIcon: const Icon(Icons.person_outline),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return "Vui lòng nhập họ và tên";
                                      }
                                      return null;
                                    },
                                  ),
                                  
                                  const SizedBox(height: 16),
                                  
                                  TextFormField(
                                    controller: phoneController,
                                    decoration: InputDecoration(
                                      labelText: "Số điện thoại *",
                                      hintText: "0123456789",
                                      prefixIcon: const Icon(Icons.phone_outlined),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    keyboardType: TextInputType.phone,
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return "Vui lòng nhập số điện thoại";
                                      }
                                      if (value.length < 10) {
                                        return "Số điện thoại không hợp lệ";
                                      }
                                      return null;
                                    },
                                  ),
                                  
                                  const SizedBox(height: 16),
                                  
                                  TextFormField(
                                    controller: addressController,
                                    decoration: InputDecoration(
                                      labelText: "Địa chỉ giao hàng *",
                                      hintText: "Số nhà, đường, phường, quận, thành phố",
                                      prefixIcon: const Icon(Icons.location_on_outlined),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    maxLines: 3,
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return "Vui lòng nhập địa chỉ giao hàng";
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Nút đặt hàng
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: placeOrder,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 3,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  widget.isEditing ? Icons.check_circle : Icons.shopping_cart_checkout,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  widget.isEditing ? "Cập nhật đơn hàng" : "Đặt hàng ngay",
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
