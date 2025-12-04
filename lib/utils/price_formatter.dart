import 'package:intl/intl.dart';

class PriceFormatter {
  /// Format giá thành chuỗi tiền tệ Việt Nam
  /// Input: 24000000 hoặc "24000000" hoặc "24.000.000"
  /// Output: "24.000.000₫"
  static String format(dynamic price) {
    if (price == null) return "0₫";
    
    // Nếu đã là số, dùng trực tiếp
    if (price is int) {
      return NumberFormat("#,###", "vi_VN").format(price) + "₫";
    }
    
    if (price is double) {
      return NumberFormat("#,###", "vi_VN").format(price.toInt()) + "₫";
    }
    
    // Nếu là string, parse thành số
    final priceStr = price.toString().trim();
    
    if (priceStr.isEmpty || priceStr == "0") return "0₫";
    
    // Thử parse trực tiếp (nếu là "24000000")
    final directParse = int.tryParse(priceStr);
    if (directParse != null) {
      return NumberFormat("#,###", "vi_VN").format(directParse) + "₫";
    }
    
    // Thử parse double (nếu là "24000000.0" hoặc "24000000.00")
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
  
  /// Parse giá thành số double
  /// Input: "24000000" hoặc "24.000.000" hoặc 24000000
  /// Output: 24000000.0
  static double parse(dynamic price) {
    if (price == null) return 0.0;
    
    if (price is int) return price.toDouble();
    if (price is double) return price;
    
    final priceStr = price.toString().trim();
    
    // Thử parse trực tiếp
    final directParse = double.tryParse(priceStr);
    if (directParse != null) return directParse;
    
    // Xóa dấu phẩy/chấm rồi parse
    final cleaned = priceStr.replaceAll(RegExp(r"[,.]"), "");
    return double.tryParse(cleaned) ?? 0.0;
  }
}
