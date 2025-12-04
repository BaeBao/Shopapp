<?php

header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');

include '../db.php';

$data = json_decode(file_get_contents('php://input'), true);

if (!isset($data['id']) || !isset($data['username']) || !isset($data['email']) || !isset($data['role'])) {
    echo json_encode(["status" => "error", "message" => "Thiếu thông tin"]);
    exit;
}

$id = $data['id'];
$username = $data['username'];
$email = $data['email'];
$role = $data['role'];

// Kiểm tra xem có phải admin cuối cùng không nếu đang thay đổi role
if ($role !== 'admin') {
    $checkAdmin = $conn->prepare("SELECT COUNT(*) as admin_count FROM users WHERE role = 'admin' AND id != ?");
    $checkAdmin->bind_param("i", $id);
    $checkAdmin->execute();
    $adminResult = $checkAdmin->get_result()->fetch_assoc();

    $checkUser = $conn->prepare("SELECT role FROM users WHERE id = ?");
    $checkUser->bind_param("i", $id);
    $checkUser->execute();
    $userResult = $checkUser->get_result()->fetch_assoc();

    if ($userResult['role'] == 'admin' && $adminResult['admin_count'] == 0) {
        echo json_encode(["status" => "error", "message" => "Không thể thay đổi quyền admin cuối cùng"]);
        exit;
    }
}

$sql = "UPDATE users SET username = ?, email = ?, role = ? WHERE id = ?";
$stmt = $conn->prepare($sql);
$stmt->bind_param("sssi", $username, $email, $role, $id);

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Cập nhật thành công"]);
} else {
    echo json_encode(["status" => "error", "message" => "Cập nhật thất bại"]);
}

$conn->close();
?>