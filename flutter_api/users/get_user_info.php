<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");
header('Content-Type: application/json');

include '../db.php';

if (!isset($_GET['username'])) {
    echo json_encode(["status"=>"error","message"=>"Thiếu username"]);
    exit;
}

$username = $_GET['username'];

$stmt = $conn->prepare("SELECT * FROM users WHERE username=? OR email=? LIMIT 1");
if (!$stmt) { echo json_encode(["status"=>"error","message"=>"Prepare error: " . $conn->error]); exit; }
$stmt->bind_param("ss", $username, $username);
$stmt->execute();
$res = $stmt->get_result();
if ($row = $res->fetch_assoc()) {
    echo json_encode(["status"=>"success","data"=>$row]);
} else {
    echo json_encode(["status"=>"error","message"=>"Không tìm thấy user"]);
}

$conn->close();
?>
