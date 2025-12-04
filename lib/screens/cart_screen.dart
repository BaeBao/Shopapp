import 'package:flutter/material.dart';
import '../services/CartService.dart';
import '../utils/price_formatter.dart';
import 'order_confirm_screen.dart';

class CartScreen extends StatefulWidget {
  final String username;
  final List<Map<String, dynamic>> cartItems;
  final Function(Map<String, dynamic>) onRemove;
  // Called after an order is successfully placed. The Map contains at least {"success": true, "order_id": ...}
  final Function(Map<String, dynamic>)? onOrderPlaced;

  const CartScreen({super.key, required this.username, required this.cartItems, required this.onRemove, this.onOrderPlaced});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<bool> selectedItems = [];

  @override
  void initState() {
    super.initState();
    selectedItems = List.generate(widget.cartItems.length, (_) => true);
  }

  void _increaseQty(int index) {
    setState(() {
      widget.cartItems[index]['quantity'] = (widget.cartItems[index]['quantity'] ?? 1) + 1;
    });
    CartService.saveCart(widget.username, widget.cartItems);
  }

  void _decreaseQty(int index) {
    setState(() {
      if ((widget.cartItems[index]['quantity'] ?? 1) > 1) widget.cartItems[index]['quantity']--;
    });
    CartService.saveCart(widget.username, widget.cartItems);
  }

  void _removeItem(int index) {
    final item = widget.cartItems[index];
    setState(() {
      widget.cartItems.removeAt(index);
      selectedItems.removeAt(index);
    });
    CartService.saveCart(widget.username, widget.cartItems);
    widget.onRemove(item);
  }

  double getTotalPrice() {
    double total = 0;
    for (int i = 0; i < widget.cartItems.length; i++) {
      if (selectedItems[i]) {
        final price = PriceFormatter.parse(widget.cartItems[i]["price"]);
        final qty = widget.cartItems[i]["quantity"] ?? 1;
        total += price * qty;
      }
    }
    return total;
  }

  void placeOrder() async {
    final selectedOrderItems = <Map<String, dynamic>>[];
    for (int i = 0; i < widget.cartItems.length; i++) {
      if (selectedItems[i]) selectedOrderItems.add(widget.cartItems[i]);
    }

    if(selectedOrderItems.isEmpty) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrderConfirmScreen(orderItems: selectedOrderItems, total: getTotalPrice())),
    );

    if (result != null && result is Map<String, dynamic> && result['success'] == true) {
      // Order created successfully on server (OrderConfirmScreen cleared storage).
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đơn hàng đã được tạo")));

      // Notify parent (HomeScreen) so it can refresh order history / UI.
      try {
        widget.onOrderPlaced?.call(result);
      } catch (_) {}

      // Xóa sản phẩm đã đặt khỏi giỏ hàng cục bộ
      setState(() {
        for (var item in selectedOrderItems) {
          widget.cartItems.remove(item);
        }
        selectedItems = List.generate(widget.cartItems.length, (_) => true);
      });
      await CartService.saveCart(widget.username, widget.cartItems);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Giỏ hàng")),
      body: widget.cartItems.isEmpty
          ? const Center(child: Text("Giỏ hàng của bạn đang trống"))
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: widget.cartItems.length,
                    itemBuilder: (_, index) {
                      final item = widget.cartItems[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: ListTile(
                          leading: Image.network(
                            "http://10.0.2.2:8080${item["image"]}",
                            
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 60),
                          ),
                          title: Text(item['name']),
                          subtitle: Text("${PriceFormatter.format(item['price'])} x ${item['quantity'] ?? 1}"),
                          trailing: SizedBox(
                            width: 160,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: selectedItems[index],
                                  onChanged: (value) {
                                    setState(() => selectedItems[index] = value!);
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.remove, size: 20),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _decreaseQty(index),
                                ),
                                Text(
                                  '${item['quantity'] ?? 1}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add, size: 20),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _increaseQty(index),
                                ),
                              ],
                            ),
                          ),
                          onLongPress: () => _removeItem(index),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)]),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Tổng: ${PriceFormatter.format(getTotalPrice())}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ElevatedButton(onPressed: getTotalPrice()>0 ? placeOrder : null, child: const Text("Đặt hàng")),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
