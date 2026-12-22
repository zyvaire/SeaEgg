# Makes the three palette textures that recolour a reef-kit creature for its mutation.
# They follow the 4 x 4 layout of Models/ReefSwatches.png. SunnyPuff's face uses the third row; its body,
# fins, belly and spines use the fourth. Run from the repository root.
Add-Type -AssemblyName System.Drawing
function Save-Swatches($name, $default, $cells) {
	$image = New-Object Drawing.Bitmap 256, 256, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
	for ($y = 0; $y -lt 256; $y++) { for ($x = 0; $x -lt 256; $x++) {
		$c = $cells["$([math]::Floor($y / 64)),$([math]::Floor($x / 64))"]
		if (-not $c) { $c = $default }
		$image.SetPixel($x, $y, [Drawing.Color]::FromArgb($c[0], $c[1], $c[2], $c[3]))
	} }
	$image.Save((Join-Path (Get-Location) "Models/Mutations/$name.png"), [Drawing.Imaging.ImageFormat]::Png)
}
# Alpha, red, green, blue. Where alpha is low the part's own colour shows through.
Save-Swatches 'Overlay' @(0, 255, 255, 255) @{
	'2,0' = @(130, 0, 0, 0); '2,1' = @(255, 21, 32, 53); '2,2' = @(255, 255, 255, 255); '2,3' = @(255, 255, 113, 91)
	'3,0' = @(26, 255, 255, 255); '3,1' = @(120, 255, 255, 255); '3,2' = @(45, 0, 0, 0); '3,3' = @(145, 255, 255, 255)
}
# White is metal. The face stays matte.
Save-Swatches 'Metal' @(255, 0, 0, 0) @{
	'2,0' = @(255, 190, 190, 190); '3,0' = @(255, 190, 190, 190); '3,1' = @(255, 220, 220, 220); '3,2' = @(255, 190, 190, 190); '3,3' = @(255, 130, 130, 130)
}
# White glows: the back markings, and the spines a little.
Save-Swatches 'Glow' @(255, 0, 0, 0) @{ '2,0' = @(255, 255, 255, 255); '3,1' = @(255, 120, 120, 120) }
