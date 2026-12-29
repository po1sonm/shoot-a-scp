Add-Type -AssemblyName System.Drawing
$dir=Join-Path $PSScriptRoot 'icons'
New-Item -ItemType Directory $dir -Force | Out-Null
$sheet=[Drawing.Bitmap]::FromFile("$PSScriptRoot/Atlas.png")
$names='Shop','Index','Sell','Coins','XP','Dice','Camera','Pen','Quest'
$code="return {"+[Environment]::NewLine
for($k=0;$k -lt 9;$k++){
 $r=[Drawing.Rectangle]::new(($k%3)*418,[int][Math]::Floor($k/3)*418,418,418)
 $icon=$sheet.Clone($r,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
 $icon.Save("$dir/$($names[$k]).png",[Drawing.Imaging.ImageFormat]::Png)
 $small=[Drawing.Bitmap]::new(72,72)
 $g=[Drawing.Graphics]::FromImage($small)
 $g.InterpolationMode='HighQualityBicubic'
 $g.DrawImage($icon,0,0,72,72)
 $g.Dispose()
 $data=[byte[]]::new(72*72*2)
 $n=0
 for($y=0;$y -lt 72;$y++){for($x=0;$x -lt 72;$x++){
  $c=$small.GetPixel($x,$y)
  $data[$n++]=($c.R -band 240) + ($c.G -shr 4)
  $data[$n++]=($c.B -band 240) + ($c.A -shr 4)
 }}
 $code+=$names[$k]+'="'+[Convert]::ToBase64String($data)+'",'+[Environment]::NewLine
}
[IO.File]::WriteAllText("$PSScriptRoot/../src/Atlas.luau",$code+"}")
