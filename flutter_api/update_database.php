<?php
/**
 * Script tự động cập nhật database
 * Chạy file này một lần để thêm các cột cần thiết
 */

header('Content-Type: application/json; charset=utf-8');

include 'db.php';

$results = [];

// 1. Thêm cột password_plain
try {
    $sql = "ALTER TABLE users ADD COLUMN password_plain VARCHAR(255) DEFAULT NULL";
    if ($conn->query($sql)) {
        $results[] = "✓ Đã thêm cột password_plain";
    } else {
        if (strpos($conn->error, 'Duplicate column') !== false) {
            $results[] = "ℹ Cột password_plain đã tồn tại";
        } else {
            $results[] = "✗ Lỗi thêm password_plain: " . $conn->error;
        }
    }
} catch (Exception $e) {
    $results[] = "✗ Exception: " . $e->getMessage();
}

// 2. Thêm cột created_at
try {
    $sql = "ALTER TABLE users ADD COLUMN created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP";
    if ($conn->query($sql)) {
        $results[] = "✓ Đã thêm cột created_at";
    } else {
        if (strpos($conn->error, 'Duplicate column') !== false) {
            $results[] = "ℹ Cột created_at đã tồn tại";
        } else {
            $results[] = "✗ Lỗi thêm created_at: " . $conn->error;
        }
    }
} catch (Exception $e) {
    $results[] = "✗ Exception: " . $e->getMessage();
}

// 2.5. Thêm cột avatar
try {
    $sql = "ALTER TABLE users ADD COLUMN avatar VARCHAR(500) DEFAULT NULL COMMENT 'Đường dẫn ảnh đại diện'";
    if ($conn->query($sql)) {
        $results[] = "✓ Đã thêm cột avatar";
    } else {
        if (strpos($conn->error, 'Duplicate column') !== false) {
            $results[] = "ℹ Cột avatar đã tồn tại";
        } else {
            $results[] = "✗ Lỗi thêm avatar: " . $conn->error;
        }
    }
} catch (Exception $e) {
    $results[] = "✗ Exception: " . $e->getMessage();
}

// 3. Cập nhật created_at cho user cũ
try {
    $sql = "UPDATE users SET created_at = CURRENT_TIMESTAMP WHERE created_at IS NULL OR created_at = '0000-00-00 00:00:00'";
    if ($conn->query($sql)) {
        $affected = $conn->affected_rows;
        $results[] = "✓ Đã cập nhật created_at cho $affected user";
    } else {
        $results[] = "✗ Lỗi cập nhật created_at: " . $conn->error;
    }
} catch (Exception $e) {
    $results[] = "✗ Exception: " . $e->getMessage();
}

// 4. Kiểm tra cấu trúc bảng
try {
    $sql = "DESCRIBE users";
    $result = $conn->query($sql);
    $columns = [];
    while ($row = $result->fetch_assoc()) {
        $columns[] = $row['Field'];
    }
    $results[] = "✓ Các cột hiện có: " . implode(', ', $columns);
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
