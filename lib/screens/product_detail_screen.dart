import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  List<Map<String, dynamic>> relatedProducts = [];
  bool isLoadingRelated = true;

  @override
  void initState() {
    super.initState();
    fetchRelatedProducts();
  }

  Future<void> fetchRelatedProducts() async {
    setState(() => isLoadingRelated = true);
    try {
      final response = await http.get(
        Uri.parse("http://10.0.2.2:8080/flutter_api/products/get_products.php"),
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        List allProducts = [];
        if (decoded is List) {
          allProducts = decoded;
        } else if (decoded is Map && decoded.containsKey('data')) {
          allProducts = decoded['data'];
        }

        // Lọc sản phẩm cùng danh mục, loại bỏ sản phẩm hiện tại
        final currentCategory = widget.product['category']?.toString().toLowerCase() ?? '';
        final currentId = widget.product['id'].toString();
        
        final related = allProducts.where((p) {
          final pCategory = (p['category'] ?? '').toString().toLowerCase();
          final pId = p['id'].toString();
          return pCategory == currentCategory && pId != currentId;
        }).take(6).toList();

        setState(() {
          relatedProducts = related.map((e) => Map<String, dynamic>.from(e)).toList();
        });
      }
    } catch (e) {
      // ignore error
    }
    setState(() => isLoadingRelated = false);
  }

  String buildImageUrl(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString().trim();
    if (s.startsWith("http")) return s;
    if (s.startsWith("/")) return "http://10.0.2.2:8080$s";
    return "http://10.0.2.2:8080/flutter_api/$s";
  }

  String formatPrice(dynamic price) {
    if (price is int || price is double) {
      return NumberFormat("#,###", "vi_VN").format(price) + "₫";
    }
    final priceStr = price.toString();
    final directParse = int.tryParse(priceStr);
    if (directParse != null) {
      return NumberFormat("#,###", "vi_VN").format(directParse) + "₫";
    }
    final doubleParse = double.tryParse(priceStr);
    if (doubleParse != null) {
      return NumberFormat("#,###", "vi_VN").format(doubleParse.toInt()) + "₫";
    }
    final cleaned = priceStr.replaceAll(RegExp(r"[,.]"), "");
    final value = int.tryParse(cleaned) ?? 0;
    return NumberFormat("#,###", "vi_VN").format(value) + "₫";
  }

  @override
  Widget build(BuildContext context) {
    final img = buildImageUrl(widget.product['image']);

    return Scaffold(
      appBar: AppBar(title: Text(widget.product['name'] ?? "Chi tiết")),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Image.network(
                img,
                height: 250,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.broken_image, size: 80),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.product['name'],
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    formatPrice(widget.product['price']),
                    style: const TextStyle(
                        fontSize: 20,
                        color: Colors.red,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Mô tả sản phẩm',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(widget.product['description'] ?? "Không có mô tả"),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(
                            context, Map<String, dynamic>.from(widget.product));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Thêm vào giỏ hàng",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Sản phẩm gợi ý
            if (relatedProducts.isNotEmpty) ...[
              const Divider(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sản phẩm gợi ý',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 240,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: relatedProducts.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, index) {
                          final p = relatedProducts[index];
                          return SizedBox(
                            width: 160,
                            child: _buildRelatedProductCard(p),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRelatedProductCard(Map<String, dynamic> product) {
    return InkWell(
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: product),
          ),
        );
      },
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Image.network(
                buildImageUrl(product['image']),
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
}
