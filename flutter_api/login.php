<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');

include 'db.php';

$email = $_POST['email'] ?? '';
$password = $_POST['password'] ?? '';

if (empty($email) || empty($password)) {
    $json = file_get_contents("php://input");
    $data = json_decode($json, true);
    $email = $data['email'] ?? $email;
    $password = $data['password'] ?? $password;
}

// Debug kiểm tra dữ liệu nhận được
file_put_contents("debug_login.txt", "Email: $email - Pass: $password" . PHP_EOL);

if (empty($email) || empty($password)) {
    echo json_encode(["status" => "error", "message" => "Thiếu dữ liệu"]);
    exit;
}

$sql = "SELECT * FROM users WHERE email=? LIMIT 1";
$stmt = $conn->prepare($sql);
$stmt->bind_param("s", $email);
$stmt->execute();
$result = $stmt->get_result();

if ($result->num_rows > 0) {
    $user = $result->fetch_assoc();
    
    if (password_verify($password, $user['password_hash'])) {
        echo json_encode([
            "status" => "success",
            "message" => "Đăng nhập thành công",
            "data" => [
                "id" => $user['id'],
                "username" => $user['username'],
                "email" => $user['email'],
                "role" => $user['role'],
                "created_at" => $user['created_at'] ?? null,
                "password_plain" => $user['password_plain'] ?? null,
            ]
        ]);
    } else {
        echo json_encode(["status" => "error", "message" => "Sai mật khẩu"]);
    }
} else {
    echo json_encode(["status" => "error", "message" => "Email không tồn tại"]);
}

$conn->close();
