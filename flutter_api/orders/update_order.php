<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');

include '../db.php';

$data = json_decode(file_get_contents('php://input'), true);

if (!isset($data['order_id'])) {
    echo json_encode(["status"=>"error","message"=>"Thiếu order_id"]);
    exit;
}

$order_id = intval($data['order_id']);
if ($order_id <= 0) {
    echo json_encode(["status"=>"error","message"=>"order_id không hợp lệ"]);
    exit;
}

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

$customer_name = $data['name'];
$address = $data['address'];
$phone = $data['phone'];
$items = $data['items'];
$payload_username = isset($data['username']) && !empty($data['username']) ? $data['username'] : null;

// Kiểm tra trạng thái đơn
$stmtCheck = $conn->prepare("SELECT status, user_id FROM orders WHERE id=? LIMIT 1");
if (!$stmtCheck) { echo json_encode(["status"=>"error","message"=>"Prepare error: " . $conn->error]); exit; }
$stmtCheck->bind_param("i", $order_id);
$stmtCheck->execute();
$res = $stmtCheck->get_result();
if (!$row = $res->fetch_assoc()) {
    echo json_encode(["status"=>"error","message"=>"Đơn không tồn tại"]);
    exit;
}
$status = $row['status'];
$current_user_id = isset($row['user_id']) && $row['user_id'] !== null ? intval($row['user_id']) : null;
if ($status !== 'pending') {
    echo json_encode(["status"=>"error","message"=>"Chỉ có thể sửa đơn đang ở trạng thái pending"]);
    exit;
}

$conn->begin_transaction();
try {
    // Cập nhật bảng orders (có thể có customer_name column)
    $has_customer_name = false;
    $check = $conn->query("SHOW COLUMNS FROM `orders` LIKE 'customer_name'");
    if ($check && $check->num_rows > 0) $has_customer_name = true;

    // If the payload included a username, try to resolve it to a user id.
    // We will attach (or overwrite) the order.user_id with the resolved id so
    // the order becomes visible under that user when listing orders.
    $resolved_user_id = null;
    if ($payload_username !== null) {
        $uStmt = $conn->prepare("SELECT id FROM users WHERE username = ? OR email = ? LIMIT 1");
        if ($uStmt) {
            $uStmt->bind_param('ss', $payload_username, $payload_username);
            $uStmt->execute();
            $ures = $uStmt->get_result();
            if ($ur = $ures->fetch_assoc()) {
                $resolved_user_id = intval($ur['id']);
            }
            $uStmt->close();
        }
        // debug log
        file_put_contents(__DIR__ . '/update_order_debug.log', date('[Y-m-d H:i:s] ') . "Resolved username={$payload_username} to user_id=" . var_export($resolved_user_id, true) . PHP_EOL, FILE_APPEND);
    }

    if ($has_customer_name) {
        if ($resolved_user_id !== null) {
            $stmt = $conn->prepare("UPDATE orders SET customer_name=?, address=?, phone=?, user_id=? WHERE id=?");
            if (!$stmt) throw new Exception('Lỗi prepare update orders (with user_id): ' . $conn->error);
            $stmt->bind_param("sssii", $customer_name, $address, $phone, $resolved_user_id, $order_id);
        } else {
            $stmt = $conn->prepare("UPDATE orders SET customer_name=?, address=?, phone=? WHERE id=?");
            if (!$stmt) throw new Exception('Lỗi prepare update orders: ' . $conn->error);
            $stmt->bind_param("sssi", $customer_name, $address, $phone, $order_id);
        }
    } else {
        if ($resolved_user_id !== null) {
            $stmt = $conn->prepare("UPDATE orders SET address=?, phone=?, user_id=? WHERE id=?");
            if (!$stmt) throw new Exception('Lỗi prepare update orders (with user_id): ' . $conn->error);
            $stmt->bind_param("ssii", $address, $phone, $resolved_user_id, $order_id);
        } else {
            $stmt = $conn->prepare("UPDATE orders SET address=?, phone=? WHERE id=?");
            if (!$stmt) throw new Exception('Lỗi prepare update orders: ' . $conn->error);
            $stmt->bind_param("ssi", $address, $phone, $order_id);
        }
    }
    if (!$stmt->execute()) throw new Exception('Lỗi cập nhật orders: ' . $stmt->error);
    if ($resolved_user_id !== null) {
        file_put_contents(__DIR__ . '/update_order_debug.log', date('[Y-m-d H:i:s] ') . "Attached user_id={$resolved_user_id} to order_id={$order_id}\n", FILE_APPEND);
    }

    // Xóa các order_items cũ
    $del = $conn->prepare("DELETE FROM order_items WHERE order_id=?");
    if (!$del) throw new Exception('Lỗi prepare delete order_items: ' . $conn->error);
    $del->bind_param("i", $order_id);
    if (!$del->execute()) throw new Exception('Lỗi xóa order_items: ' . $del->error);

    // Thêm lại order_items từ payload
    $ins = $conn->prepare("INSERT INTO order_items(order_id,product_id,product_name,quantity,price,subtotal) VALUES(?,?,?,?,?,?)");
    if (!$ins) throw new Exception('Lỗi prepare insert order_items: ' . $conn->error);

    $total_amount = 0.0;
    foreach ($items as $it) {
        $product_id = isset($it['product_id']) ? intval($it['product_id']) : (isset($it['id']) ? intval($it['id']) : 0);
        $product_name = isset($it['name']) ? $it['name'] : (isset($it['product_name']) ? $it['product_name'] : 'Unknown');
        $quantity = isset($it['quantity']) ? intval($it['quantity']) : 0;
        $price = isset($it['price']) ? floatval($it['price']) : 0.0;
        $subtotal = $price * $quantity;
        
        if ($product_id <= 0 || $quantity <= 0) throw new Exception('Thiếu thông tin sản phẩm hoặc số lượng không hợp lệ');
        $ins->bind_param("iisidd", $order_id, $product_id, $product_name, $quantity, $price, $subtotal);
        if (!$ins->execute()) throw new Exception('Lỗi thêm order_items: ' . $ins->error);
        $total_amount += $price * $quantity;
    }

    // Cập nhật lại tổng tiền
    $up = $conn->prepare("UPDATE orders SET total_amount=? WHERE id=?");
    if (!$up) throw new Exception('Lỗi prepare update total: ' . $conn->error);
    $up->bind_param("di", $total_amount, $order_id);
    if (!$up->execute()) throw new Exception('Lỗi cập nhật tổng tiền: ' . $up->error);

    $conn->commit();

    // Return the updated order including items so the client can display it immediately
    $order_stmt = $conn->prepare("SELECT * FROM orders WHERE id = ? LIMIT 1");
    if ($order_stmt) {
        $order_stmt->bind_param('i', $order_id);
        $order_stmt->execute();
        $order_res = $order_stmt->get_result();
        $order_row = $order_res->fetch_assoc();

        // fetch items
        $itst = $conn->prepare("SELECT oi.*, p.name as product_name, p.image as image FROM order_items oi LEFT JOIN products p ON p.id = oi.product_id WHERE oi.order_id = ?");
        if ($itst) {
            $itst->bind_param('i', $order_id);
            $itst->execute();
            $rit = $itst->get_result();
            $items = [];
            while ($it = $rit->fetch_assoc()) {
                $items[] = $it;
            }
            $itst->close();
        } else {
            $items = [];
        }

        if ($order_row) {
            $order_row['items'] = $items;
            echo json_encode(["status"=>"success","message"=>"Đơn hàng đã được cập nhật","order_id"=>$order_id, "order"=>$order_row]);
        } else {
            echo json_encode(["status"=>"success","message"=>"Đơn hàng đã được cập nhật","order_id"=>$order_id]);
        }
        $order_stmt->close();
    } else {
        echo json_encode(["status"=>"success","message"=>"Đơn hàng đã được cập nhật","order_id"=>$order_id]);
    }
} catch (Exception $e) {
    $conn->rollback();
    echo json_encode(["status"=>"error","message"=>$e->getMessage()]);
}

$conn->close();
?>
