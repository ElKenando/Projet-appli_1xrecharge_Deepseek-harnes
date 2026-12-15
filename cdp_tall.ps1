$chrome = "C:\Program Files\Google\Chrome\Application\chrome.exe"
$proc = Start-Process $chrome -ArgumentList @("--headless=new","--disable-gpu","--hide-scrollbars","--remote-debugging-port=9222","--window-size=1200,900","about:blank") -PassThru
try {
  Start-Sleep -Seconds 4
  $targets = Invoke-RestMethod "http://127.0.0.1:9222/json/list"
  $page = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1
  $ws = [System.Net.WebSockets.ClientWebSocket]::new()
  $ct = [System.Threading.CancellationToken]::None
  $ws.ConnectAsync([Uri]$page.webSocketDebuggerUrl, $ct).Wait()
  function Send-Cdp($obj) {
    $json = $obj | ConvertTo-Json -Depth 8 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    $seg = [ArraySegment[byte]]::new($bytes)
    $ws.SendAsync($seg, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, $ct).Wait()
  }
  function Recv-Cdp {
    $ms = [IO.MemoryStream]::new()
    do {
      $buf = New-Object byte[] 65536
      $seg = [ArraySegment[byte]]::new($buf)
      $r = $ws.ReceiveAsync($seg, $ct).Result
      if ($r.Count -gt 0) { $ms.Write($buf, 0, $r.Count) }
    } while (-not $r.EndOfMessage)
    $txt = [Text.Encoding]::UTF8.GetString($ms.ToArray())
    return $txt | ConvertFrom-Json
  }
  function Invoke-Cdp($id, $method, $params) {
    Send-Cdp @{ id = $id; method = $method; params = $params }
    do { $resp = Recv-Cdp } while ($resp.id -ne $id)
    return $resp
  }
  $null = Invoke-Cdp 1 "Page.enable" @{}
  $null = Invoke-Cdp 2 "Emulation.setDeviceMetricsOverride" @{ width = 412; height = 2100; deviceScaleFactor = 2; mobile = $true }
  $null = Invoke-Cdp 3 "Page.navigate" @{ url = "http://127.0.0.1:8765/#/referral" }
  Start-Sleep -Seconds 35
  $resp = Invoke-Cdp 4 "Page.captureScreenshot" @{ format = "png" }
  $bytes = [Convert]::FromBase64String($resp.result.data)
  [IO.File]::WriteAllBytes("$env:TEMP\apercu_pixel.png", $bytes)
  Write-Output "captured $($bytes.Length) bytes"
  $ws.Dispose()
} finally {
  cmd.exe /c "taskkill /PID $($proc.Id) /T /F" 2>$null | Out-Null
}
