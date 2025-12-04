<?php
// register.php - debug-friendly version (dev only)
header('Content-Type: application/json; charset=utf-8');

// -- Dev: show errors for debugging (turn off in production) --
ini_set('display_errors', 1);
ini_set('display_startup_errors', 1);
error_reporting(E_ALL);

// CORS (cho dev)
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    header("Access-Control-Allow-Origin: *");
    header("Access-Control-Allow-Methods: GET, POST, OPTIONS");
    header("Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With");
    http_response_code(200);
    exit;
}
header("Access-Control-Allow-Origin: *");

// include DB connection (your db.php must set $conn = new mysqli(...))
include 'db.php';
if (!isset($conn)) {
    http_response_code(500);
    echo json_encode(['status' => 'error', 'message' => 'Không có kết nối DB', 'debug' => 'Variable $conn is not set by db.php']);
    exit;
}

// Read inputs
$username = isset($_POST['username']) ? trim($_POST['username']) : '';
$email = isset($_POST['email']) ? trim($_POST['email']) : '';
$password = isset($_POST['password']) ? $_POST['password'] : '';

if ($username === '' || $email === '' || $password === '') {
    http_response_code(400);
    echo json_encode(['status' => 'error', 'message' => 'Thiếu thông tin', 'fields' => [
        'username' => $username !== '' ? true : false,
        'email' => $email !== '' ? true : false,
        'password' => $password !== '' ? true : false,
    ]]);
    exit;
}

if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    http_response_code(400);
    echo json_encode(['status' => 'error', 'message' => 'Email không hợp lệ']);
    exit;
}

// Optional: check password length
if (strlen($password) < 4) {
    http_response_code(400);
    echo json_encode(['status' => 'error', 'message' => 'Mật khẩu quá ngắn (>=4 ký tự)']);
    exit;
}

// Check duplicates
try {
    $sqlCheck = "SELECT id FROM users WHERE username = ? OR email = ? LIMIT 1";
    $stmtCheck = $conn->prepare($sqlCheck);
    if (!$stmtCheck) {
        throw new Exception('Prepare check failed: ' . $conn->error);
    }
    $stmtCheck->bind_param("ss", $username, $email);
    $stmtCheck->execute();
    $res = $stmtCheck->get_result();
    if ($res && $res->num_rows > 0) {
        http_response_code(409);
        echo json_encode(['status' => 'error', 'message' => 'Tên đăng nhập hoặc email đã tồn tại']);
        exit;
    }
} catch (Exception $e) {
    http_response_code(500);
    echo json_encode(['status' => 'error', 'message' => 'Lỗi khi kiểm tra tài khoản', 'debug' => $e->getMessage()]);
    exit;
}

// Hash password
$password_hashed = password_hash($password, PASSWORD_BCRYPT);

// Handle avatar upload
$avatar_path = null;
if (isset($_FILES['avatar']) && $_FILES['avatar']['error'] === UPLOAD_ERR_OK) {
    $upload_dir = __DIR__ . '/uploads/avatars/';
    
    // Tạo thư mục nếu chưa có
    if (!is_dir($upload_dir)) {
        mkdir($upload_dir, 0755, true);
    }
    
    $file_tmp = $_FILES['avatar']['tmp_name'];
    $file_name = $_FILES['avatar']['name'];
    $file_size = $_FILES['avatar']['size'];
    $file_ext = strtolower(pathinfo($file_name, PATHINFO_EXTENSION));
    
    // Kiểm tra định dạng file
    $allowed_exts = ['jpg', 'jpeg', 'png', 'gif', 'webp'];
    if (!in_array($file_ext, $allowed_exts)) {
        http_response_code(400);
        echo json_encode(['status' => 'error', 'message' => 'Chỉ chấp nhận file ảnh (jpg, png, gif, webp)']);
        exit;
    }
    
    // Kiểm tra kích thước (max 5MB)
    if ($file_size > 5 * 1024 * 1024) {
        http_response_code(400);
        echo json_encode(['status' => 'error', 'message' => 'File ảnh quá lớn (tối đa 5MB)']);
        exit;
    }
    
    // Tạo tên file unique
    $new_filename = 'avatar_' . $username . '_' . time() . '.' . $file_ext;
    $upload_path = $upload_dir . $new_filename;
    
    if (move_uploaded_file($file_tmp, $upload_path)) {
        $avatar_path = '/flutter_api/uploads/avatars/' . $new_filename;
    } else {
        http_response_code(500);
        echo json_encode(['status' => 'error', 'message' => 'Lỗi khi upload ảnh']);
        exit;
    }
}

// Insert
try {
    // Check which columns exist
    $has_plain = false;
    $has_avatar = false;
    
    $check = $conn->query("SHOW COLUMNS FROM `users` LIKE 'password_plain'");
    if ($check && $check->num_rows > 0) $has_plain = true;
    
    $check = $conn->query("SHOW COLUMNS FROM `users` LIKE 'avatar'");
    if ($check && $check->num_rows > 0) $has_avatar = true;

    // Build SQL based on available columns
    if ($has_plain && $has_avatar) {
        $sql = "INSERT INTO users (username, email, password_hash, password_plain, avatar) VALUES (?, ?, ?, ?, ?)";
        $stmt = $conn->prepare($sql);
        if (!$stmt) {
            throw new Exception('Prepare insert failed: ' . $conn->error);
        }
        $stmt->bind_param("sssss", $username, $email, $password_hashed, $password, $avatar_path);
    } elseif ($has_plain) {
        $sql = "INSERT INTO users (username, email, password_hash, password_plain) VALUES (?, ?, ?, ?)";
        $stmt = $conn->prepare($sql);
        if (!$stmt) {
            throw new Exception('Prepare insert failed: ' . $conn->error);
        }
        $stmt->bind_param("ssss", $username, $email, $password_hashed, $password);
    } elseif ($has_avatar) {
        $sql = "INSERT INTO users (username, email, password_hash, avatar) VALUES (?, ?, ?, ?)";
        $stmt = $conn->prepare($sql);
        if (!$stmt) {
            throw new Exception('Prepare insert failed: ' . $conn->error);
        }
        $stmt->bind_param("ssss", $username, $email, $password_hashed, $avatar_path);
    } else {
        $sql = "INSERT INTO users (username, email, password_hash) VALUES (?, ?, ?)";
        $stmt = $conn->prepare($sql);
        if (!$stmt) {
            throw new Exception('Prepare insert failed: ' . $conn->error);
        }
        $stmt->bind_param("sss", $username, $email, $password_hashed);
    }

    if (!$stmt->execute()) {
        throw new Exception('Execute failed: ' . $stmt->error);
    }
    $user_id = $conn->insert_id;

    echo json_encode([
        'status' => 'success', 
        'message' => 'Đăng ký thành công', 
        'user_id' => $user_id,
        'avatar' => $avatar_path
    ]);
    exit;
} catch (Exception $e) {
    http_response_code(500);
    echo json_encode(['status' => 'error', 'message' => 'Lỗi khi tạo tài khoản', 'debug' => $e->getMessage()]);
    exit;
}