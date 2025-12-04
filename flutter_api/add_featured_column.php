<?php
/**
 * Script thêm cột featured vào bảng products
 */

header('Content-Type: application/json; charset=utf-8');

include 'db.php';

$results = [];

// Thêm cột featured vào bảng products
try {
    $sql = "ALTER TABLE products ADD COLUMN featured TINYINT(1) DEFAULT 0 COMMENT 'Sản phẩm nổi bật'";
    if ($conn->query($sql)) {
        $results[] = "✓ Đã thêm cột featured vào bảng products";
    } else {
        if (strpos($conn->error, 'Duplicate column') !== false) {
            $results[] = "ℹ Cột featured đã tồn tại";
        } else {
            $results[] = "✗ Lỗi thêm cột featured: " . $conn->error;
        }
    }
} catch (Exception $e) {
    $results[] = "✗ Exception: " . $e->getMessage();
}

// Kiểm tra cấu trúc bảng products
try {
    $sql = "DESCRIBE products";
    $result = $conn->query($sql);
    $columns = [];
    while ($row = $result->fetch_assoc()) {
        $columns[] = $row['Field'];
    }
    $results[] = "✓ Các cột trong bảng products: " . implode(', ', $columns);
} catch (Exception $e) {
    $results[] = "✗ Không thể kiểm tra cấu trúc bảng";
}

$conn->close();

echo json_encode([
    'status' => 'success',
    'message' => 'Cập nhật database hoàn tất',
    'results' => $results
], JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);
?>
