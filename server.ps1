# Simple PowerShell HTTP Server
$port = 8085
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Start()

Write-Host "Server started at http://localhost:$port/"
Write-Host 'Press Ctrl+C to stop'

try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response
        
        $url = $request.Url.LocalPath
        if ($url -eq '/') { $url = '/index.html' }

        # Simple API endpoint for digital delivery
        if ($request.HttpMethod -eq 'POST' -and $url -eq '/api/send-digital-delivery') {
            try {
                $reader = New-Object System.IO.StreamReader($request.InputStream, [System.Text.Encoding]::UTF8)
                $body = $reader.ReadToEnd()
                $reader.Close()
                $data = ConvertFrom-Json $body
            } catch {
                $response.StatusCode = 400
                $response.ContentType = 'application/json; charset=utf-8'
                $err = '{"error":"Invalid JSON"}'
                $bufferErr = [System.Text.Encoding]::UTF8.GetBytes($err)
                $response.ContentLength64 = $bufferErr.Length
                $response.OutputStream.Write($bufferErr, 0, $bufferErr.Length)
                $response.Close()
                continue
            }

            $email = $data.email
            $items = $data.items

            # Generate simple download links (demo)
            $links = @()
            foreach ($item in $items) {
                if ($item.name -match 'Pattern') {
                    $links += "http://localhost:$port/digital/autumn-leaves-shawl-pattern.txt"
                } else {
                    $links += "http://localhost:$port/digital/sample-download.txt"
                }
            }

            # Simulate email sending by logging the delivery message
            $logDir = Join-Path $PWD 'delivery_logs'
            if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
            $logPath = Join-Path $logDir ((Get-Date -Format 'yyyyMMdd-HHmmss') + '-delivery.txt')
            $logContent = "To: $email`nLinks:`n" + ($links -join "`n")
            Set-Content -Path $logPath -Value $logContent -Encoding UTF8

            $response.ContentType = 'application/json; charset=utf-8'
            $response.StatusCode = 200
            $json = @{ status = 'ok'; message = 'Delivery initiated'; links = $links } | ConvertTo-Json -Depth 3
            $buffer = [System.Text.Encoding]::UTF8.GetBytes($json)
            $response.ContentLength64 = $buffer.Length
            $response.OutputStream.Write($buffer, 0, $buffer.Length)
            $response.Close()
            continue
        }
        
        $filePath = Join-Path $PWD $url.TrimStart('/')
        
        if (Test-Path $filePath -PathType Leaf) {
            $ext = [System.IO.Path]::GetExtension($filePath).ToLower()
            $response.ContentType = switch ($ext) {
                '.html' { 'text/html; charset=utf-8' }
                '.css'  { 'text/css; charset=utf-8' }
                '.js'   { 'application/javascript; charset=utf-8' }
                '.jpg'  { 'image/jpeg' }
                '.jpeg' { 'image/jpeg' }
                '.png'  { 'image/png' }
                '.gif'  { 'image/gif' }
                '.svg'  { 'image/svg+xml' }
                '.webp' { 'image/webp' }
                '.ico'  { 'image/x-icon' }
                default { 'application/octet-stream' }
            }

            # Read file as raw bytes to correctly serve binary assets
            $buffer = [System.IO.File]::ReadAllBytes($filePath)
            $response.ContentLength64 = $buffer.Length
            $response.OutputStream.Write($buffer, 0, $buffer.Length)
        } else {
            $response.StatusCode = 404
            $response.StatusDescription = 'Not Found'
        }
        
        $response.Close()
    }
} finally {
    $listener.Stop()
}