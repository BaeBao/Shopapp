<?php
// Export user info and orders as CSV attachment
include('../db.php');
header('Content-Type: text/csv; charset=utf-8');

$username = $_GET['username'] ?? null;
if (!$username) {
    header('HTTP/1.1 400 Bad Request');
    echo "Missing username";
    exit;
}

if (!isset($conn) || !$conn) {
    header('HTTP/1.1 500 Internal Server Error');
    echo "DB connection not available";
    exit;
}

// Try to fetch user
$stmt = $conn->prepare("SELECT id, username, email, role, created_at FROM users WHERE username = ? LIMIT 1");
$stmt->bind_param('s', $username);
$stmt->execute();
$res = $stmt->get_result();
$user = $res->fetch_assoc();
$stmt->close();

$filename = 'user_export_' . preg_replace('/[^a-z0-9_]/i','', $username) . '.csv';
header('Content-Disposition: attachment; filename="' . $filename . '"');

$out = fopen('php://output', 'w');
// User info
fputcsv($out, ['User information']);
if ($user) {
    fputcsv($out, ['id', 'username', 'email', 'role', 'created_at']);
    fputcsv($out, [$user['id'], $user['username'], $user['email'], $user['role'], $user['created_at']]);
} else {
    fputcsv($out, ['No user record found for: ' . $username]);
}

fputcsv($out, []);

// Orders
fputcsv($out, ['Orders']);
$stmt = null;
if ($user) {
    $stmt = $conn->prepare("SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC");
    $stmt->bind_param('i', $user['id']);
} else {
    $stmt = $conn->prepare("SELECT * FROM orders WHERE customer_name = ? ORDER BY created_at DESC");
    $stmt->bind_param('s', $username);
}
$stmt->execute();
$res = $stmt->get_result();
fputcsv($out, ['order_id','user_id','customer_name','total_amount','status','address','phone','created_at']);
while ($o = $res->fetch_assoc()) {
    fputcsv($out, [$o['id'],$o['user_id'],$o['customer_name'],$o['total_amount'],$o['status'],$o['address'],$o['phone'],$o['created_at']]);
    // items
    $itst = $conn->prepare("SELECT oi.*, p.name as product_name FROM order_items oi LEFT JOIN products p ON p.id = oi.product_id WHERE oi.order_id = ?");
    $itst->bind_param('i', $o['id']);
    $itst->execute();
    $rit = $itst->get_result();
    fputcsv($out, ['items: product_id','product_name','quantity','price']);
    while ($it = $rit->fetch_assoc()) {
        fputcsv($out, [$it['product_id'],$it['product_name'],$it['quantity'],$it['price']]);
    }
    $itst->close();
    fputcsv($out, []);
}
$stmt->close();

fclose($out);
$conn->close();
