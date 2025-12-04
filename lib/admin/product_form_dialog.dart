import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class ProductFormDialog extends StatefulWidget {
  final Map<String, dynamic>? product;
  final List<String> existingCategories;
  final Function(Map<String, dynamic> data, File? imageFile, Uint8List? webBytes) onSave;

  const ProductFormDialog({
    super.key,
    this.product,
    required this.existingCategories,
    required this.onSave,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController priceCtrl = TextEditingController();
  final TextEditingController descriptionCtrl = TextEditingController();
  final TextEditingController customCategoryCtrl = TextEditingController();
  
  String? selectedCategory;
  bool isCustomCategory = false;
  File? selectedImage;
  Uint8List? webImageBytes;
  
  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      nameCtrl.text = widget.product!['name'] ?? '';
      // Parse giá từ database (có thể là "24000000.00" hoặc "24000000")
      final price = widget.product!['price']?.toString() ?? '0';
      // Parse thành double trước để loại bỏ phần thập phân, sau đó format
      final priceValue = double.tryParse(price)?.toInt() ?? 0;
      priceCtrl.text = _formatNumber(priceValue.toString());
      descriptionCtrl.text = widget.product!['description'] ?? '';
      
      final cat = widget.product!['category']?.toString() ?? '';
      if (widget.existingCategories.contains(cat)) {
        selectedCategory = cat;
      } else if (cat.isNotEmpty) {
        isCustomCategory = true;
        customCategoryCtrl.text = cat;
      }
    }
    
    // Thêm listener để format giá khi nhập
    priceCtrl.addListener(_onPriceChanged);
  }
  
  void _onPriceChanged() {
    // Xóa dấu phẩy và dấu chấm (không xóa số)
    final text = priceCtrl.text.replaceAll(RegExp(r'[,.]'), '');
    if (text.isNotEmpty && RegExp(r'^\d+$').hasMatch(text)) {
      final formatted = _formatNumber(text);
      if (formatted != priceCtrl.text) {
        priceCtrl.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    }
  }
  
  String _formatNumber(String number) {
    if (number.isEmpty) return '';
    final value = int.tryParse(number) ?? 0;
    return NumberFormat('#,###', 'vi_VN').format(value);
  }
  
  @override
  void dispose() {
    priceCtrl.removeListener(_onPriceChanged);
    nameCtrl.dispose();
    priceCtrl.dispose();
    descriptionCtrl.dispose();
    customCategoryCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      
      if (pickedFile != null) {
        if (kIsWeb) {
          final bytes = await pickedFile.readAsBytes();
          setState(() => webImageBytes = bytes);
        } else {
          setState(() => selectedImage = File(pickedFile.path));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi khi chọn ảnh: $e')),
      );
    }
  }

  Widget _buildImagePreview() {
    if (webImageBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          webImageBytes!,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    } else if (selectedImage != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          selectedImage!,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    } else if (widget.product != null && widget.product!['image'] != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          widget.product!['image'],
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Icon(Icons.broken_image, size: 48, color: Colors.grey),
            ),
          ),
        ),
      );
    }
    
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!, width: 2, style: BorderStyle.solid),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            'Chưa chọn ảnh',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          widget.product == null ? Icons.add_box : Icons.edit,
                          color: Colors.blue,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.product == null ? 'Thêm sản phẩm mới' : 'Chỉnh sửa sản phẩm',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              widget.product == null 
                                  ? 'Điền thông tin sản phẩm' 
                                  : 'Cập nhật thông tin sản phẩm',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 24),

                  // Ảnh sản phẩm
                  const Text(
                    'Ảnh sản phẩm',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildImagePreview(),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.image),
                      label: const Text('Chọn ảnh từ thư viện'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),

                  // Tên sản phẩm
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Tên sản phẩm *',
                      hintText: 'Ví dụ: iPhone 15 Pro Max',
                      prefixIcon: const Icon(Icons.shopping_bag),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng nhập tên sản phẩm';
                      }
                      return null;
                    },
                  ),
                  
                  const SizedBox(height: 16),

                  // Giá
                  TextFormField(
                    controller: priceCtrl,
                    decoration: InputDecoration(
                      labelText: 'Giá (VNĐ) *',
                      hintText: 'Ví dụ: 30,000,000',
                      prefixIcon: const Icon(Icons.attach_money),
                      suffixText: '₫',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                      helperText: 'Nhập số tiền, dấu phẩy sẽ tự động thêm',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng nhập giá';
                      }
                      final cleaned = value.replaceAll(RegExp(r'[^\d]'), '');
                      final price = int.tryParse(cleaned);
                      if (price == null || price <= 0) {
                        return 'Giá phải lớn hơn 0';
                      }
                      return null;
                    },
                  ),
                  
                  const SizedBox(height: 16),

                  // Danh mục
                  const Text(
                    'Danh mục *',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  if (!isCustomCategory) ...[
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.category),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      hint: const Text('Chọn danh mục'),
                      items: [
                        ...widget.existingCategories.map(
                          (cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(cat),
                          ),
                        ),
                        const DropdownMenuItem(
                          value: '__custom__',
                          child: Row(
                            children: [
                              Icon(Icons.add, size: 18),
                              SizedBox(width: 8),
                              Text('Tạo danh mục mới'),
                            ],
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == '__custom__') {
                          setState(() => isCustomCategory = true);
                        } else {
                          setState(() => selectedCategory = value);
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Vui lòng chọn danh mục';
                        }
                        return null;
                      },
                    ),
                  ] else ...[
                    TextFormField(
                      controller: customCategoryCtrl,
                      decoration: InputDecoration(
                        labelText: 'Tên danh mục mới',
                        hintText: 'Ví dụ: Đồng hồ thông minh',
                        prefixIcon: const Icon(Icons.category),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () {
                            setState(() {
                              isCustomCategory = false;
                              customCategoryCtrl.clear();
                            });
                          },
                          tooltip: 'Quay lại chọn danh mục có sẵn',
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Vui lòng nhập tên danh mục';
                        }
                        return null;
                      },
                    ),
                  ],
                  
                  const SizedBox(height: 16),

                  // Mô tả
                  TextFormField(
                    controller: descriptionCtrl,
                    decoration: InputDecoration(
                      labelText: 'Mô tả sản phẩm',
                      hintText: 'Nhập mô tả chi tiết về sản phẩm...',
                      prefixIcon: const Icon(Icons.description),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                      alignLabelWithHint: true,
                    ),
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                  ),
                  
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        child: const Text('Hủy'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            final category = isCustomCategory
                                ? customCategoryCtrl.text.trim()
                                : selectedCategory ?? 'Khác';
                            
                            final priceStr = priceCtrl.text.replaceAll(RegExp(r'[,.]'), '');
                            
                            final data = {
                              'name': nameCtrl.text.trim(),
                              'price': priceStr,
                              'description': descriptionCtrl.text.trim(),
                              'category': category,
                              if (widget.product != null) 'id': widget.product!['id'],
                            };
                            
                            widget.onSave(data, selectedImage, webImageBytes);
                            Navigator.pop(context);
                          }
                        },
                        icon: const Icon(Icons.save),
                        label: Text(widget.product == null ? 'Thêm sản phẩm' : 'Cập nhật'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
