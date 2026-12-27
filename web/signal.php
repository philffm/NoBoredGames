<?php
// Only introduces two browsers to each other: it keeps a connection offer or answer for a few minutes, nothing else.
header('Cache-Control: no-store');
header('Content-Type: application/json');
$room = $_GET['room'] ?? '';
$box = $_GET['box'] ?? '';   // "host", or a guest's id
if (!preg_match('/^[a-z0-9]{6,20}$/', $room) || !preg_match('/^(host|[a-z0-9]{6,20})$/', $box)) { http_response_code(400); exit('[]'); }
$dir = sys_get_temp_dir() . '/pumpkin-signal';
@mkdir($dir, 0700);
foreach (glob("$dir/*") as $f) if (@filemtime($f) < time() - 600) @unlink($f);
$file = "$dir/$room-$box";
$h = fopen($file, 'c+');
flock($h, LOCK_EX);
$list = json_decode(stream_get_contents($h), true) ?: [];
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $body = file_get_contents('php://input', false, null, 0, 20001);
    if (strlen($body) <= 20000 && count($list) < 16 && count(glob("$dir/*")) < 2000 && json_decode($body) !== null) $list[] = json_decode($body);
    $out = [];
} else {
    $out = $list;
    $list = [];
}
ftruncate($h, 0);
rewind($h);
fwrite($h, json_encode($list));
flock($h, LOCK_UN);
echo json_encode($out);
