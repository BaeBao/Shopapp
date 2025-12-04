-- ============================================
-- Script tạo database TechStore hoàn chỉnh
-- ============================================

-- Xóa database cũ nếu tồn tại (cẩn thận!)
-- DROP DATABASE IF EXISTS techstore;

-- Tạo database mới
CREATE DATABASE IF NOT EXISTS techstore 
CHARACTER SET utf8mb4 
COLLATE utf8mb4_unicode_ci;

-- Sử dụng database
USE techstore;

-- ============================================
-- Bảng users - Quản lý người dùng
-- ============================================
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    password_plain VARCHAR(255) DEFAULT NULL COMMENT 'Mật khẩu gốc (chỉ dùng cho dev/test)',
    avatar VARCHAR(500) DEFAULT NULL COMMENT 'Đường dẫn ảnh đại diện',
    role ENUM('user', 'admin') DEFAULT 'user',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_email (email),
    INDEX idx_username (username),
    INDEX idx_role (role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- Bảng products - Quản lý sản phẩm
-- ============================================
CREATE TABLE IF NOT EXISTS products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(10, 2) NOT NULL,
    category VARCHAR(100) DEFAULT NULL,
    image VARCHAR(500) DEFAULT NULL,
    stock INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_category (category),
    INDEX idx_price (price)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- Bảng orders - Quản lý đơn hàng
-- ============================================
CREATE TABLE IF NOT EXISTS orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT DEFAULT NULL,
    username VARCHAR(100) DEFAULT NULL,
    customer_name VARCHAR(255) NOT NULL,
    email VARCHAR(100) DEFAULT NULL,
    phone VARCHAR(20) NOT NULL,
    address TEXT NOT NULL,
    total_amount DECIMAL(10, 2) NOT NULL,
    status ENUM('pending', 'processing', 'completed', 'cancelled') DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_user_id (user_id),
    INDEX idx_username (username),
    INDEX idx_status (status),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- Bảng order_items - Chi tiết đơn hàng
-- ============================================
CREATE TABLE IF NOT EXISTS order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT DEFAULT NULL,
    product_name VARCHAR(255) NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    price DECIMAL(10, 2) NOT NULL,
    subtotal DECIMAL(10, 2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL,
    INDEX idx_order_id (order_id),
    INDEX idx_product_id (product_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- Thêm dữ liệu mẫu
-- ============================================

-- Kiểm tra và thêm admin mặc định nếu chưa có
-- Username: admin, Password: admin123
INSERT IGNORE INTO users (username, email, password_hash, password_plain, role) VALUES
('admin', 'admin@techstore.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'admin123', 'admin');

-- Thêm sản phẩm mẫu
INSERT INTO products (name, description, price, category, image, stock) VALUES
-- iPhone
('iPhone 15 Pro Max', 'iPhone 15 Pro Max 256GB - Titan Tự Nhiên', 29990000, 'iPhone', '/flutter_api/uploads/iphone15promax.jpg', 50),
('iPhone 15 Pro', 'iPhone 15 Pro 128GB - Titan Xanh', 25990000, 'iPhone', '/flutter_api/uploads/iphone15pro.jpg', 45),
('iPhone 15', 'iPhone 15 128GB - Hồng', 21990000, 'iPhone', '/flutter_api/uploads/iphone15.jpg', 60),
('iPhone 14 Pro Max', 'iPhone 14 Pro Max 256GB - Tím', 24990000, 'iPhone', '/flutter_api/uploads/iphone14promax.jpg', 30),

-- Samsung
('Samsung Galaxy S24 Ultra', 'Samsung Galaxy S24 Ultra 12GB/256GB', 27990000, 'Samsung', '/flutter_api/uploads/s24ultra.jpg', 40),
('Samsung Galaxy S24+', 'Samsung Galaxy S24+ 12GB/256GB', 22990000, 'Samsung', '/flutter_api/uploads/s24plus.jpg', 35),
('Samsung Galaxy Z Fold 5', 'Samsung Galaxy Z Fold 5 12GB/256GB', 35990000, 'Samsung', '/flutter_api/uploads/zfold5.jpg', 20),

-- iPad
('iPad Pro M2 12.9"', 'iPad Pro M2 12.9 inch WiFi 128GB', 28990000, 'iPad', '/flutter_api/uploads/ipadpro.jpg', 25),
('iPad Air 5', 'iPad Air 5 WiFi 64GB', 14990000, 'iPad', '/flutter_api/uploads/ipadair.jpg', 30),
('iPad Gen 10', 'iPad Gen 10 WiFi 64GB', 9990000, 'iPad', '/flutter_api/uploads/ipad10.jpg', 40),

-- Laptop
('MacBook Pro 14" M3', 'MacBook Pro 14 inch M3 8GB/512GB', 42990000, 'Laptop', '/flutter_api/uploads/macbookpro14.jpg', 15),
('MacBook Air M2', 'MacBook Air M2 8GB/256GB', 27990000, 'Laptop', '/flutter_api/uploads/macbookair.jpg', 25),
('Dell XPS 13', 'Dell XPS 13 i7/16GB/512GB', 32990000, 'Laptop', '/flutter_api/uploads/dellxps13.jpg', 20),

-- Phụ kiện
('AirPods Pro 2', 'AirPods Pro Gen 2 USB-C', 5990000, 'Phụ kiện', '/flutter_api/uploads/airpodspro2.jpg', 100),
('Apple Watch Series 9', 'Apple Watch Series 9 GPS 41mm', 9990000, 'Phụ kiện', '/flutter_api/uploads/applewatch9.jpg', 50),
('Magic Keyboard', 'Magic Keyboard cho iPad Pro', 7990000, 'Phụ kiện', '/flutter_api/uploads/magickeyboard.jpg', 30);

-- ============================================
-- Thông tin database
-- ============================================
SELECT 
    'Database techstore đã được tạo thành công!' AS message,
    (SELECT COUNT(*) FROM users) AS total_users,
    (SELECT COUNT(*) FROM products) AS total_products,
    (SELECT COUNT(*) FROM orders) AS total_orders;
