# Get the ip address
$ip_address = (Get-NetIPaddress -AddressFamily IPv4 | Select-Object -ExpandProperty IPAddress)[0]
Write-Host $ip_address