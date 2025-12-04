<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');

include '../db.php';

// Lấy dữ liệu JSON
$data = json_decode(file_get_contents('php://input'), true);

// Validate required fields (username optional for guest checkout)
$required = ['name', 'address', 'phone', 'items'];
foreach ($required as $r) {
    if (!isset($data[$r])) {
        echo json_encode(["status"=>"error","message"=>"Thiếu thông tin: $r"]);
        exit;
    }
}
if (!is_array($data['items'])) {
    echo json_encode(["status"=>"error","message"=>"items phải là mảng"]);
    exit;
}

$username = isset($data['username']) ? $data['username'] : null;
$customer_name = $data['name'];
$address = $data['address'];
$phone = $data['phone'];
$items = $data['items'];

// Lấy user_id nếu username được cung cấp
$user_id = null;
if (!empty($username)) {
    // Try to match by username OR email because client stores email as the "logged_in_user"
    $stmt = $conn->prepare("SELECT id FROM users WHERE username=? OR email=? LIMIT 1");
    if($stmt){
        $stmt->bind_param("ss", $username, $username);
        $stmt->execute();
        $res = $stmt->get_result();
        if($row = $res->fetch_assoc()) $user_id = intval($row['id']);
        $stmt->close();
    }
}

// Tính tổng tiền (sử dụng float để hỗ trợ số thập phân)
$total_amount = 0.0;
foreach($items as $item){
    $price = isset($item['price']) ? floatval($item['price']) : 0.0;
    $qty = isset($item['quantity']) ? intval($item['quantity']) : 0;
    $total_amount += $price * $qty;
}

// Bắt đầu transaction
$conn->begin_transaction();
try {
    // Tạo đơn (nếu cột customer_name có trong bảng thì chèn nó, nếu không thì bỏ)
    $status = 'pending';
    $has_customer_name = false;
    $check = $conn->query("SHOW COLUMNS FROM `orders` LIKE 'customer_name'");
    if ($check && $check->num_rows > 0) $has_customer_name = true;

    if ($has_customer_name) {
        $stmtIns = $conn->prepare("INSERT INTO orders(user_id,username,total_amount,status,customer_name,address,phone,created_at) VALUES(?,?,?,?,?,?,?, NOW())");
        if (!$stmtIns) throw new Exception('Lỗi prepare orders: ' . $conn->error);
        $stmtIns->bind_param("issssss", $user_id, $username, $total_amount, $status, $customer_name, $address, $phone);
    } else {
        $stmtIns = $conn->prepare("INSERT INTO orders(user_id,username,total_amount,status,address,phone,created_at) VALUES(?,?,?,?,?,?, NOW())");
        if (!$stmtIns) throw new Exception('Lỗi prepare orders: ' . $conn->error);
        $stmtIns->bind_param("isdsss", $user_id, $username, $total_amount, $status, $address, $phone);
    }

    if (!$stmtIns->execute()) throw new Exception('Lỗi tạo đơn: ' . $stmtIns->error);
    $order_id = $stmtIns->insert_id;

    // Thêm order_items
    $stmt_item = $conn->prepare("INSERT INTO order_items(order_id,product_id,product_name,quantity,price,subtotal) VALUES(?,?,?,?,?,?)");
    if(!$stmt_item) throw new Exception('Lỗi prepare order_items: ' . $conn->error);

    foreach($items as $item){
    
        $product_id = isset($item['product_id']) ? intval($item['product_id']) : (isset($item['id']) ? intval($item['id']) : 0);
        $product_name = isset($item['name']) ? $item['name'] : (isset($item['product_name']) ? $item['product_name'] : 'Unknown');
        $quantity = isset($item['quantity']) ? intval($item['quantity']) : 0;
        $price = isset($item['price']) ? floatval($item['price']) : 0.0;
        $subtotal = $price * $quantity;

        if ($product_id <= 0 || $quantity <= 0) {
            throw new Exception('Thiếu thông tin sản phẩm hoặc số lượng không hợp lệ');
        }

        $stmt_item->bind_param("iisidd", $order_id, $product_id, $product_name, $quantity, $price, $subtotal);
        if (!$stmt_item->execute()) throw new Exception('Lỗi thêm order_items: ' . $stmt_item->error);
    }

    $conn->commit();
    echo json_encode(["status"=>"success","message"=>"Đơn hàng đã được gửi","order_id"=>$order_id]);
} catch (Exception $e) {
    $conn->rollback();
    echo json_encode(["status"=>"error","message"=>$e->getMessage()]);
}

$conn->close();
?>
