<?php
include("../db.php");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');

$name = $_POST['name'] ?? '';
$price = $_POST['price'] ?? '';
$description = $_POST['description'] ?? '';
$category = $_POST['category'] ?? 'Khác';
$imageName = '';

if (isset($_FILES['image'])) {
    $uploadDir = "../images/";
    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0777, true);
    }

    $fileName = time() . "_" . basename($_FILES["image"]["name"]);
    $targetPath = $uploadDir . $fileName;

    if (move_uploaded_file($_FILES["image"]["tmp_name"], $targetPath)) {
        $imageName = $fileName;
    }
}

if (!empty($name) && !empty($price)) {
    $stock = isset($_POST['stock']) ? intval($_POST['stock']) : 0;
    
    $stmt = $conn->prepare("INSERT INTO products (name, price, description, image, category, stock) VALUES (?, ?, ?, ?, ?, ?)");
    $stmt->bind_param("sdsssi", $name, $price, $description, $imageName, $category, $stock);
    if ($stmt->execute()) {
        echo json_encode(["status" => "success", "message" => "Thêm sản phẩm thành công", "product_id" => $conn->insert_id]);
    } else {
        echo json_encode(["status" => "error", "message" => "Lỗi khi thêm sản phẩm: " . $stmt->error]);
    }
} else {
    echo json_encode(["status" => "error", "message" => "Thiếu dữ liệu (name và price bắt buộc)"]);
}
$conn->close();
?>