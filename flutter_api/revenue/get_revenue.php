<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json');

include '../db.php';

// Thống kê theo ngày
$dailySQL = "SELECT DATE(created_at) as date, COUNT(*) as order_count, 
             SUM(total_amount) as total_revenue 
             FROM orders 
             WHERE status = 'completed'
             GROUP BY DATE(created_at) 
             ORDER BY date DESC LIMIT 7";

$dailyResult = $conn->query($dailySQL);
$dailyStats = [];
while($row = $dailyResult->fetch_assoc()) {
    $dailyStats[] = $row;
}

// Thống kê theo tháng
$monthlySQL = "SELECT DATE_FORMAT(created_at, '%Y-%m') as month, 
               COUNT(*) as order_count, SUM(total_amount) as total_revenue 
               FROM orders 
               WHERE status = 'completed'
               GROUP BY month 
               ORDER BY month DESC LIMIT 12";

$monthlyResult = $conn->query($monthlySQL);
$monthlyStats = [];
while($row = $monthlyResult->fetch_assoc()) {
    $monthlyStats[] = $row;
}

// Tổng doanh thu
$totalSQL = "SELECT COUNT(*) as total_orders, 
             SUM(total_amount) as total_revenue 
             FROM orders 
             WHERE status = 'completed'";
$totalResult = $conn->query($totalSQL);
$total = $totalResult->fetch_assoc();

echo json_encode([
    "status" => "success",
    "data" => [
        "daily" => $dailyStats,
        "monthly" => $monthlyStats,
        "total" => $total
    ]
]);

$conn->close();
?>