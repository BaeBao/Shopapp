<?php

header("Access-Control-Allow-Origin: *");
header('Content-Type: application/json');

include '../db.php';

if (!isset($_GET['id'])) {
    echo json_encode(["status" => "error", "message" => "Thiếu ID"]);
    exit;
}

$id = intval($_GET['id']);

// Kiểm tra xem có phải admin cuối cùng không
$checkAdmin = $conn->prepare("SELECT COUNT(*) as admin_count FROM users WHERE role = 'admin'");
$checkAdmin->execute();
$adminResult = $checkAdmin->get_result()->fetch_assoc();

$checkUser = $conn->prepare("SELECT role FROM users WHERE id = ?");
$checkUser->bind_param("i", $id);
$checkUser->execute();
$userResult = $checkUser->get_result()->fetch_assoc();

if ($userResult['role'] == 'admin' && $adminResult['admin_count'] <= 1) {
    echo json_encode(["status" => "error", "message" => "Không thể xóa admin cuối cùng"]);
    exit;
}

$sql = "DELETE FROM users WHERE id = ?";
$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $id);

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Xóa thành công"]);
} else {
    echo json_encode(["status" => "error", "message" => "Xóa thất bại"]);
}

$conn->close();
?>