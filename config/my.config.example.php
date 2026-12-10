<?php

return array (
  'ui' =>
  array (
    'skip_welcome' => true,
    'show_fork' => false,
  ),
  'logo' =>
  array (
    'enabled' => false,
  ),
  'adminpanel' =>
  array (
    'view' => 'expert',
  ),
  'preview' =>
  array (
    'mode' => 'device_cam',
    'camTakesPic' => true,
    'asBackground' => true,
    'videoWidth' => 1920,
    'videoHeight' => 1080,
    'videoWidth_collage' => 1920,
    'videoHeight_collage' => 1080,
  ),
  'picture' =>
  array (
    'enabled' => false,
    'allow_delete' => false,
  ),
  'video' =>
  array (
    'enabled' => false,
  ),
  'custom' =>
  array (
    'enabled' => false,
  ),
  'chromaCapture' =>
  array (
    'enabled' => false,
  ),
  'keying' =>
  array (
    'enabled' => false,
  ),
  'qr' =>
  array (
    'enabled' => false,
  ),
  'filters' =>
  array (
    'enabled' => false,
    'process_size' => 1200,
  ),
  'collage' =>
  array (
    'enabled' => true,
    'orientation' => 'landscape',
    'layout' => '2x3-dyd2026',
    'allow_selection' => true,
    'layouts_enabled' =>
    array (
      0 => '2x3-dyd2026',
      1 => '1+3-dyd2026',
    ),
    'limit' => 3,
    'dashedline_color' => '#C4A265',
  ),
  'textoncollage' =>
  array (
    'enabled' => false,
  ),
  'mail' =>
  array (
    'enabled' => true,
    'send_all_later' => false,
    'virtualKeyboard' => true,
    'keyboardLayout' => 'qwerty',
    'host' => 'smtp.gmail.com',
    'port' => 587,
    'secure' => 'tls',
    'username' => 'yourname@gmail.com',
    'password' => '',
    'fromAddress' => 'yourname@gmail.com',
    'fromName' => 'Photobooth',
    'subject' => 'Here is your Photobooth picture!',
    'text' => 'Thanks for taking a photo with us! Your picture is attached.',
    'is_html' => false,
  ),
  'print' =>
  array (
    'from_result' => true,
    'from_gallery' => true,
    'auto' => false,
    'max_multi' => 1,
    'no_rotate' => false,
  ),
  'commands' =>
  array (
    'print' => 'curl -fsS -X POST --data-binary @%s -H "Content-Type: image/jpeg" http://host.docker.internal:9123/print',
  ),
);
