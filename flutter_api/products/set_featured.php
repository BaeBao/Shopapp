<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header('Content-Type: application/json; charset=utf-8');

include '../db.php';

$id = isset($_REQUEST['id']) ? intval($_REQUEST['id']) : 0;
$featured = isset($_REQUEST['featured']) ? $_REQUEST['featured'] : null;

if ($id <= 0 || $featured === null) {
    echo json_encode(["status"=>"error","message"=>"Thiếu id hoặc featured"]);
    exit;
}

$featVal = ($featured === '1' || $featured === 1 || $featured === 'true' || $featured === true) ? 1 : 0;

try {
    // Check which column exists: 'featured' or 'is_featured'
    $checkFeatured = $conn->query("SHOW COLUMNS FROM `products` LIKE 'featured'");
    $checkIsFeatured = $conn->query("SHOW COLUMNS FROM `products` LIKE 'is_featured'");
    
    $columnName = null;
    if ($checkIsFeatured && $checkIsFeatured->num_rows > 0) {
        $columnName = 'is_featured';
    } elseif ($checkFeatured && $checkFeatured->num_rows > 0) {
        $columnName = 'featured';
    } else {
        // Try to add is_featured column
        $conn->query("ALTER TABLE `products` ADD COLUMN `is_featured` TINYINT(1) DEFAULT 0");
        $columnName = 'is_featured';
    }

    $stmt = $conn->prepare("UPDATE products SET $columnName = ? WHERE id = ?");
    if (!$stmt) throw new Exception('Prepare failed: ' . $conn->error);
    $stmt->bind_param('ii', $featVal, $id);
    if (!$stmt->execute()) throw new Exception('Execute failed: ' . $stmt->error);

    echo json_encode(["status"=>"success","message"=>"Cập nhật trạng thái nổi bật thành công","featured"=> $featVal, "id"=> $id]);
} catch (Exception $e) {
    echo json_encode(["status"=>"error","message"=>"Lỗi: " . $e->getMessage()]);
}

$conn->close();
?>
