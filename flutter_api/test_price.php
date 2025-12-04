<?php
header('Content-Type: application/json; charset=utf-8');
include 'db.php';

// Lấy 5 sản phẩm đầu tiên để kiểm tra giá
$sql = "SELECT id, name, price FROM products LIMIT 5";
$result = $conn->query($sql);

$products = [];
while ($row = $result->fetch_assoc()) {
    $products[] = [
        'id' => $row['id'],
        'name' => $row['name'],
        'price_raw' => $row['price'],
        'price_type' => gettype($row['price'])
    ];
}

echo json_encode([
    'message' => 'Kiểm tra giá sản phẩm trong database',
    'products' => $products
], JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);

$conn->close();
?>
