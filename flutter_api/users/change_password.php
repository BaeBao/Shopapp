<?php
header('Content-Type: application/json; charset=utf-8');
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

include '../db.php';

// Get JSON input
$input = json_decode(file_get_contents('php://input'), true);

$username = $input['username'] ?? '';
$oldPassword = $input['old_password'] ?? '';
$newPassword = $input['new_password'] ?? '';

// Validation
if (empty($username) || empty($oldPassword) || empty($newPassword)) {
    http_response_code(400);
    echo json_encode([
        'status' => 'error',
        'message' => 'Thiếu thông tin bắt buộc'
    ]);
    exit;
}

if (strlen($newPassword) < 4) {
    http_response_code(400);
    echo json_encode([
        'status' => 'error',
        'message' => 'Mật khẩu mới phải có ít nhất 4 ký tự'
    ]);
    exit;
}

try {
    // Get user
    $stmt = $conn->prepare("SELECT id, password_hash FROM users WHERE username = ?");
    $stmt->bind_param("s", $username);
    $stmt->execute();
    $result = $stmt->get_result();
    
    if ($result->num_rows === 0) {
        http_response_code(404);
        echo json_encode([
            'status' => 'error',
            'message' => 'Người dùng không tồn tại'
        ]);
        exit;
    }
    
    $user = $result->fetch_assoc();
    
    // Verify old password
    if (!password_verify($oldPassword, $user['password_hash'])) {
        http_response_code(401);
        echo json_encode([
            'status' => 'error',
            'message' => 'Mật khẩu cũ không đúng'
        ]);
        exit;
    }
    
    // Hash new password
    $newPasswordHash = password_hash($newPassword, PASSWORD_BCRYPT);
    
    // Update password
    $updateStmt = $conn->prepare("UPDATE users SET password_hash = ? WHERE id = ?");
    $updateStmt->bind_param("si", $newPasswordHash, $user['id']);
    
    if ($updateStmt->execute()) {
        // Also update password_plain if column exists
        $checkPlain = $conn->query("SHOW COLUMNS FROM users LIKE 'password_plain'");
        if ($checkPlain && $checkPlain->num_rows > 0) {
            $plainStmt = $conn->prepare("UPDATE users SET password_plain = ? WHERE id = ?");
            $plainStmt->bind_param("si", $newPassword, $user['id']);
            $plainStmt->execute();
        }
        
        echo json_encode([
            'status' => 'success',
            'message' => 'Đổi mật khẩu thành công'
        ]);
    } else {
        http_response_code(500);
        echo json_encode([
            'status' => 'error',
            'message' => 'Lỗi khi cập nhật mật khẩu'
        ]);
    }
    
} catch (Exception $e) {
    http_response_code(500);
    echo json_encode([
        'status' => 'error',
        'message' => 'Lỗi server: ' . $e->getMessage()
    ]);
}

$conn->close();
?>
