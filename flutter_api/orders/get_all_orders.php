<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');

include '../db.php';

try {
    $sql = "SELECT o.*, u.username as customer_username 
            FROM orders o 
            LEFT JOIN users u ON o.user_id = u.id 
            ORDER BY o.created_at DESC";
    $result = $conn->query($sql);

    $orders = [];
    while($row = $result->fetch_assoc()) {
        // Fetch order items
        $itemsSql = "SELECT oi.*, p.name as product_name 
                     FROM order_items oi 
                     LEFT JOIN products p ON oi.product_id = p.id 
                     WHERE oi.order_id = ?";
        $stmt = $conn->prepare($itemsSql);
        $stmt->bind_param("i", $row['id']);
        $stmt->execute();
        $itemsResult = $stmt->get_result();
        
        $items = [];
        while($item = $itemsResult->fetch_assoc()) {
            $items[] = $item;
        }
        
        $row['items'] = $items;
        $orders[] = $row;
    }

    echo json_encode([
        "status" => "success",
        "data" => $orders
    ]);
} catch (Exception $e) {
    echo json_encode([
        "status" => "error",
        "message" => $e->getMessage()
    ]);
}

$conn->close();
?>
