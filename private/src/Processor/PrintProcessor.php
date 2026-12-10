<?php

declare(strict_types=1);

namespace Photobooth\Processor;

use GdImage;
use Photobooth\Image;
use Photobooth\Logger\NamedLogger;
use Photobooth\Service\PrintManagerService;

/**
 * Composes any Photobooth print image into 2 exact 4R (6" x 4" = 1800x1200 px @ 300 DPI)
 * copies stacked top & bottom on an A4 photo paper canvas (2480x3508 px @ 300 DPI),
 * with safe Epson margins, corner crop marks, and a center cut line.
 */
class PrintProcessor
{
    private const A4_WIDTH = 2480;   // 210 mm @ 300 DPI
    private const A4_HEIGHT = 3508;  // 297 mm @ 300 DPI
    private const SLOT_WIDTH = 1800; // 6 inches @ 300 DPI
    private const SLOT_HEIGHT = 1200; // 4 inches @ 300 DPI
    private const SLOT_X = 340;      // (2480 - 1800) / 2  (~28.8 mm left/right margin)
    private const SLOT1_Y = 444;     // Top 4R: y = 444..1644 (~37.6 mm top margin)
    private const SLOT2_Y = 1864;    // Bottom 4R: y = 1864..3064 (~37.6 mm bottom margin)
    private const MID_Y = 1754;      // Exact A4 vertical midpoint (3508 / 2)

    public function __construct(
        protected Image $imageHandler,
        protected NamedLogger $logger,
        protected PrintManagerService $printManager,
        protected array $vars,
        protected array $config
    ) {
    }

    /**
     * @return array{0: Image, 1: array, 2: array, 3: GdImage}
     */
    public function postProcessing(Image $imageHandler, array $vars, array $config, GdImage $source): array
    {
        $srcW = imagesx($source);
        $srcH = imagesy($source);

        // Ensure landscape orientation (6" x 4") for stacking 2x 4R on A4 portrait
        if ($srcH > $srcW) {
            $rotated = imagerotate($source, 90, 0);
            if ($rotated instanceof GdImage) {
                unset($source);
                $source = $rotated;
                $srcW = imagesx($source);
                $srcH = imagesy($source);
            }
        }

        $a4 = imagecreatetruecolor(self::A4_WIDTH, self::A4_HEIGHT);
        if (!$a4 instanceof GdImage) {
            throw new \RuntimeException('Failed to create A4 print canvas.');
        }

        // Pure white photo paper background
        $white = (int) imagecolorallocate($a4, 255, 255, 255);
        imagefill($a4, 0, 0, $white);

        // Fit source proportionally inside exact 4R slot (1800x1200) without cropping frames
        $scale = min(self::SLOT_WIDTH / $srcW, self::SLOT_HEIGHT / $srcH);
        $drawW = (int) round($srcW * $scale);
        $drawH = (int) round($srcH * $scale);
        $offsetX = (int) round((self::SLOT_WIDTH - $drawW) / 2);
        $offsetY = (int) round((self::SLOT_HEIGHT - $drawH) / 2);

        foreach ([self::SLOT1_Y, self::SLOT2_Y] as $slotY) {
            imagecopyresampled(
                $a4,
                $source,
                self::SLOT_X + $offsetX,
                $slotY + $offsetY,
                0,
                0,
                $drawW,
                $drawH,
                $srcW,
                $srcH
            );

            $this->drawCropMarks(
                $a4,
                self::SLOT_X + $offsetX,
                $slotY + $offsetY,
                $drawW,
                $drawH
            );
        }

        // Subtle dashed horizontal cut line at exact A4 midpoint
        $this->drawHorizontalDashedLine($a4, 180, self::A4_WIDTH - 180, self::MID_Y);

        unset($source);
        $this->logger->debug('PrintProcessor: composed 2x 4R onto A4 canvas (2480x3508)');

        return [$imageHandler, $vars, $config, $a4];
    }

    private function drawCropMarks(GdImage $img, int $x, int $y, int $w, int $h): void
    {
        $markColor = (int) imagecolorallocate($img, 175, 175, 175);
        $gap = 10;
        $len = 28;
        $x2 = $x + $w - 1;
        $y2 = $y + $h - 1;

        imagesetthickness($img, 2);

        // Top-left
        imageline($img, $x - $gap - $len, $y, $x - $gap, $y, $markColor);
        imageline($img, $x, $y - $gap - $len, $x, $y - $gap, $markColor);
        // Top-right
        imageline($img, $x2 + $gap, $y, $x2 + $gap + $len, $y, $markColor);
        imageline($img, $x2, $y - $gap - $len, $x2, $y - $gap, $markColor);
        // Bottom-left
        imageline($img, $x - $gap - $len, $y2, $x - $gap, $y2, $markColor);
        imageline($img, $x, $y2 + $gap, $x, $y2 + $gap + $len, $markColor);
        // Bottom-right
        imageline($img, $x2 + $gap, $y2, $x2 + $gap + $len, $y2, $markColor);
        imageline($img, $x2, $y2 + $gap, $x2, $y2 + $gap + $len, $markColor);

        imagesetthickness($img, 1);
    }

    private function drawHorizontalDashedLine(GdImage $img, int $x1, int $x2, int $y): void
    {
        $dashColor = (int) imagecolorallocate($img, 195, 195, 195);
        $dashLen = 18;
        $gapLen = 14;

        imagesetthickness($img, 2);
        for ($cx = $x1; $cx < $x2; $cx += ($dashLen + $gapLen)) {
            $endX = min($cx + $dashLen, $x2);
            imageline($img, $cx, $y, $endX, $y, $dashColor);
        }
        imagesetthickness($img, 1);
    }
}
