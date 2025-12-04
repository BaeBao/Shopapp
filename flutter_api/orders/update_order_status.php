<?php

header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');

include '../db.php';


$data = json_decode(file_get_contents('php://input'), true);

if (!isset($data['order_id']) || !isset($data['status'])) {
    echo json_encode([
        "status" => "error",
        "message" => "Thiếu thông tin cần thiết"
    ]);
    exit;
}

$orderId = $data['order_id'];
$status = $data['status'];

$sql = "UPDATE orders SET status = ? WHERE id = ?";
$stmt = $conn->prepare($sql);
$stmt->bind_param("si", $status, $orderId);

if ($stmt->execute()) {
    echo json_encode([
        "status" => "success",
        "message" => "Cập nhật trạng thái đơn hàng thành công"
    ]);
} else {
    echo json_encode([
        "status" => "error",
        "message" => "Lỗi khi cập nhật trạng thái đơn hàng"
    ]);
}

$conn->close();
?>