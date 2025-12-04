<?php

header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, OPTIONS");
header("Access-Control-Allow-Headers: *");
header('Content-Type: application/json');

include("../db.php");

$sql = "SELECT * FROM products ORDER BY id DESC";
$result = $conn->query($sql);

$products = [];
while ($row = $result->fetch_assoc()) {
    // Sửa lại đường dẫn ảnh để sử dụng đường dẫn tương đối
    $image_url = "/flutter_api/images/" . $row["image"];
    $products[] = [
        "id" => $row["id"],
        "name" => $row["name"], 
        "price" => $row["price"],
        "description" => $row["description"],
        "image" => $image_url,
        // return category if available (fallback to 'Khác')
        "category" => isset($row["category"]) && $row["category"] !== '' ? $row["category"] : 'Khác',
        // return featured status - check both columns
        "featured" => isset($row["is_featured"]) ? (int)$row["is_featured"] : (isset($row["featured"]) ? (int)$row["featured"] : 0)
    ];
}

echo json_encode($products);
$conn->close();
?>