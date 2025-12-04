<?php
header('Content-Type: application/json; charset=utf-8');

// Accepts GET or POST with 'user_id' or 'username' parameter
$input = $_SERVER['REQUEST_METHOD'] === 'POST' ? json_decode(file_get_contents('php://input'), true) : $_GET;
$user_id_param = isset($input['user_id']) ? intval($input['user_id']) : null;
$username = isset($input['username']) ? trim($input['username']) : null;

if (!$user_id_param && !$username) {
    echo json_encode(["status" => "error", "message" => "Thiếu user_id hoặc username"]);
    exit;
}

include("../db.php");
if (!isset($conn) || !$conn) {
    echo json_encode(["status" => "error", "message" => "Không thể kết nối DB"]);
    exit;
}

try {
    $user_id = null;
    
    // Nếu có user_id từ request, dùng luôn
    if ($user_id_param) {
        $user_id = $user_id_param;
    } else {
        // Không có user_id → tìm user bằng username/email
        $stmt = $conn->prepare("SELECT id, email, username FROM users WHERE username = ? OR email = ? LIMIT 1");
        if ($stmt) {
            $stmt->bind_param('ss', $username, $username);
            $stmt->execute();
            $res = $stmt->get_result();
            if ($row = $res->fetch_assoc()) {
                $user_id = intval($row['id']);
                $user_info = $row;
            }
            $stmt->close();
        }
    }

    // Tìm orders theo user_id
    if ($user_id !== null) {
        $stmt = $conn->prepare("SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC");
        $stmt->bind_param('i', $user_id);
    } else {
        // Không tìm thấy user_id → trả về rỗng
        echo json_encode(["status" => "success", "data" => [], "message" => "Không tìm thấy user"]);
        exit;
    }
    if (!$stmt) throw new Exception('Prepare failed (orders): ' . $conn->error);
    $stmt->execute();
    $res = $stmt->get_result();
    $orders = [];
    while ($o = $res->fetch_assoc()) {
        $order_id = intval($o['id']);
        // fetch items
        $itst = $conn->prepare("SELECT oi.*, p.name as product_name FROM order_items oi LEFT JOIN products p ON p.id = oi.product_id WHERE oi.order_id = ?");
        $itst->bind_param('i', $order_id);
        $itst->execute();
        $rit = $itst->get_result();
        $items = [];
        while ($it = $rit->fetch_assoc()) {
            $items[] = $it;
        }
        $itst->close();

        $o['items'] = $items;
        $orders[] = $o;
    }
    $stmt->close();

    echo json_encode(["status" => "success", "data" => $orders, "user" => (isset($user_info) ? $user_info : null)]);
} catch (Exception $ex) {
    echo json_encode(["status" => "error", "message" => "Lỗi: " . $ex->getMessage()]);
}
