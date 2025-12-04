<?php
header('Content-Type: application/json; charset=utf-8');

$input = json_decode(file_get_contents('php://input'), true);
if (!$input || !isset($input['order_id'])) {
    echo json_encode(["status" => "error", "message" => "Thiếu order_id"]);
    exit;
}

$order_id = intval($input['order_id']);

include("../db.php");

// Expect db.php to provide a mysqli instance in $conn
if (!isset($conn) || !$conn) {
    echo json_encode(["status" => "error", "message" => "Không kết nối được tới database"]);
    exit;
}

try {
    $conn->begin_transaction();

    // Delete items
    $stmt = $conn->prepare("DELETE FROM order_items WHERE order_id = ?");
    if (!$stmt) throw new Exception('Prepare failed (order_items): ' . $conn->error);
    $stmt->bind_param('i', $order_id);
    if (!$stmt->execute()) throw new Exception('Execute failed (order_items): ' . $stmt->error);
    $stmt->close();

    // Delete order
    $stmt2 = $conn->prepare("DELETE FROM orders WHERE id = ?");
    if (!$stmt2) throw new Exception('Prepare failed (orders): ' . $conn->error);
    $stmt2->bind_param('i', $order_id);
    if (!$stmt2->execute()) throw new Exception('Execute failed (orders): ' . $stmt2->error);
    $affected = $stmt2->affected_rows;
    $stmt2->close();

    if ($affected === 0) {
        // nothing deleted
        $conn->rollback();
        echo json_encode(["status" => "error", "message" => "Không tìm thấy đơn hàng để xóa"]);
        exit;
    }

    $conn->commit();
    echo json_encode(["status" => "success", "message" => "Xóa đơn hàng thành công"]);
} catch (Exception $ex) {
    $conn->rollback();
    echo json_encode(["status" => "error", "message" => "Lỗi khi xóa đơn: " . $ex->getMessage()]);
}

$conn->close();
