<?php
/**
 * Script kiểm tra cấu trúc database
 */

header('Content-Type: application/json; charset=utf-8');

include 'db.php';

$results = [];

// 1. Kiểm tra bảng users
try {
    $sql = "DESCRIBE users";
    $result = $conn->query($sql);
    
    $columns = [];
    $has_password_plain = false;
    $has_created_at = false;
    $has_avatar = false;
    
    while ($row = $result->fetch_assoc()) {
        $columns[] = $row['Field'];
        if ($row['Field'] === 'password_plain') $has_password_plain = true;
        if ($row['Field'] === 'created_at') $has_created_at = true;
        if ($row['Field'] === 'avatar') $has_avatar = true;
    }
    
    $results['users_table'] = [
        'exists' => true,
        'columns' => $columns,
        'has_password_plain' => $has_password_plain,
        'has_created_at' => $has_created_at,
        'has_avatar' => $has_avatar,
    ];
    
    // Kiểm tra dữ liệu mẫu
    $sql = "SELECT id, username, email, created_at, avatar FROM users LIMIT 3";
    $result = $conn->query($sql);
    $sample_data = [];
    while ($row = $result->fetch_assoc()) {
        $sample_data[] = $row;
    }
    $results['sample_users'] = $sample_data;
    
} catch (Exception $e) {
    $results['users_table'] = ['error' => $e->getMessage()];
}

// 2. Kiểm tra bảng products
try {
    $sql = "SELECT COUNT(*) as total FROM products";
    $result = $conn->query($sql);
    $row = $result->fetch_assoc();
    $results['products_count'] = $row['total'];
} catch (Exception $e) {
    $results['products_count'] = 'error: ' . $e->getMessage();
}

// 3. Kiểm tra bảng orders
try {
    $sql = "SELECT COUNT(*) as total FROM orders";
    $result = $conn->query($sql);
    $row = $result->fetch_assoc();
    $results['orders_count'] = $row['total'];
} catch (Exception $e) {
    $results['orders_count'] = 'error: ' . $e->getMessage();
}

// 4. Kiểm tra bảng order_items
try {
    $sql = "DESCRIBE order_items";
    $result = $conn->query($sql);
    
    $columns = [];
    $has_product_name = false;
    $has_subtotal = false;
    
    while ($row = $result->fetch_assoc()) {
        $columns[] = $row['Field'];
        if ($row['Field'] === 'product_name') $has_product_name = true;
        if ($row['Field'] === 'subtotal') $has_subtotal = true;
    }
    
    $results['order_items_table'] = [
        'exists' => true,
        'columns' => $columns,
        'has_product_name' => $has_product_name,
        'has_subtotal' => $has_subtotal,
    ];
} catch (Exception $e) {
    $results['order_items_table'] = ['error' => $e->getMessage()];
}

// 5. Đề xuất fix
$fixes_needed = [];

if (!$results['users_table']['has_password_plain']) {
    $fixes_needed[] = "Thiếu cột 'password_plain' trong bảng users";
}
if (!$results['users_table']['has_created_at']) {
    $fixes_needed[] = "Thiếu cột 'created_at' trong bảng users";
}
if (!$results['users_table']['has_avatar']) {
    $fixes_needed[] = "Thiếu cột 'avatar' trong bảng users";
}
if (!$results['order_items_table']['has_product_name']) {
    $fixes_needed[] = "Thiếu cột 'product_name' trong bảng order_items";
}
if (!$results['order_items_table']['has_subtotal']) {
    $fixes_needed[] = "Thiếu cột 'subtotal' trong bảng order_items";
}

$results['fixes_needed'] = $fixes_needed;
$results['status'] = empty($fixes_needed) ? 'OK' : 'NEEDS_FIX';

if ($results['status'] === 'OK') {
    $results['message'] = '✅ Database đã đầy đủ, không cần fix gì!';
} else {
    $results['message'] = '⚠️ Database thiếu một số cột, cần chạy update_database.php';
    $results['fix_url'] = 'http://10.0.2.2:8080/flutter_api/update_database.php';
}

$conn->close();

echo json_encode($results, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);
?>
