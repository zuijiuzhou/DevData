Add-Type -AssemblyName System.Drawing

function ConvertPngToIco ($png_file, $ico_file) {
    $bitmap = [System.Drawing.Bitmap]::FromFile($png_file)

    $sizes = @(32, 48, 64, 96, 128, 256)
    $bitmaps = @()

    foreach ($size in $sizes) {
        if ($bitmap.Width -lt $size -or $bitmap.Height -lt $size) { continue }

        $bmp = New-Object System.Drawing.Bitmap $size, $size
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.DrawImage($bitmap, 0, 0, $size, $size)
        $g.Dispose()
        $bitmaps += $bmp
    }

    $bitmap.Dispose()

    $fs = New-Object System.IO.FileStream($ico_file, [System.IO.FileMode]::Create)
    $bw = New-Object System.IO.BinaryWriter($fs)

    # ICONDIR
    $bw.Write([Int16]0)          # reserved
    $bw.Write([Int16]1)          # type = 1 (icon)
    $bw.Write([Int16]$bitmaps.Count) # number of bitmaps

    $bitmap_data_list = @()
    $offset = 6 + 16 * $bitmaps.Count

    foreach ($bmp in $bitmaps) {
        $ms = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $data = $ms.ToArray()
        $ms.Dispose()

        $w = if ($bmp.Width -eq 256) { 0 } else { $bmp.Width }
        $h = if ($bmp.Height -eq 256) { 0 } else { $bmp.Height }

        # ICONDIRENTRY
        $bw.Write([byte]$w)        # width
        $bw.Write([byte]$h)        # height
        $bw.Write([byte]0)         # colors
        $bw.Write([byte]0)         # reserved
        $bw.Write([Int16]1)        # planes
        $bw.Write([Int16]32)       # bit count
        $bw.Write([Int32]$data.Length) # image size
        $bw.Write([Int32]$offset)      # image offset

        $offset += $data.Length
        $bitmap_data_list += , $data
    }

    foreach ($data in $bitmap_data_list) {
        $bw.Write($data)
    }

    $bw.Close()
    $fs.Close()

    foreach ($bmp in $bitmaps) { $bmp.Dispose() }
}