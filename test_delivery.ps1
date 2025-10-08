Param(
    [string]$Email = 'test@example.com'
)

$items = @(
    @{ name = 'Autumn Leaves Shawl Pattern' }
)

$body = @{ email = $Email; items = $items } | ConvertTo-Json -Depth 3

Write-Host "Posting delivery request for $Email"
$response = Invoke-WebRequest -Uri 'http://localhost:8085/api/send-digital-delivery' -Method Post -ContentType 'application/json' -Body $body -UseBasicParsing
Write-Output $response.Content