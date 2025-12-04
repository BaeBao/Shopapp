<?php
include("../db.php");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');
$id = $_GET['id'] ?? '';

if (!empty($id)) {
    $conn->query("DELETE FROM products WHERE id='$id'");
    echo json_encode(["status" => "success", "message" => "Đã xóa sản phẩm"]);
} else {
    echo json_encode(["status" => "error", "message" => "Thiếu ID"]);
}
?>
