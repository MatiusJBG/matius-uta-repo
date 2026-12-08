$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$base = 'http://localhost:3000'
$today = Get-Date -Format 'yyyy-MM-dd'

$global:results = New-Object System.Collections.Generic.List[object]

function Call {
    param(
        [string]$Method,
        [string]$Path,
        [object]$Body = $null,
        [string]$Token = $null,
        [hashtable]$Extra = $null
    )
    $headers = @{ Accept = 'application/json' }
    if ($Token) { $headers['Authorization'] = "Bearer $Token" }
    if ($Extra) { foreach ($k in $Extra.Keys) { $headers[$k] = [string]$Extra[$k] } }

    $params = @{
        Uri = "$base$Path"
        Method = $Method
        Headers = $headers
        TimeoutSec = 30
        SkipHttpErrorCheck = $true
    }
    if ($null -ne $Body) {
        $json = $Body | ConvertTo-Json -Depth 10 -Compress
        $params['ContentType'] = 'application/json; charset=utf-8'
        $params['Body'] = [System.Text.Encoding]::UTF8.GetBytes($json)
    }

    $resp = Invoke-WebRequest @params
    $data = $null
    if ($resp.Content) {
        try { $data = $resp.Content | ConvertFrom-Json } catch { $data = $resp.Content }
    }
    return [pscustomobject]@{ Status = [int]$resp.StatusCode; Data = $data }
}

$script:num = 0
$script:failures = 0
function Step {
    param([string]$Endpoint, [int]$Expected, $Response, [string]$Note = '')
    $script:num++
    $ok = ($Response.Status -eq $Expected)
    if (-not $ok) { $script:failures++ }
    $flag = if ($ok) { 'OK  ' } else { 'FAIL' }
    $message = if ($Response.Data -is [string]) { $Response.Data } else { ($Response.Data | ConvertTo-Json -Compress -Depth 4) }
    if ($message.Length -gt 160) { $message = $message.Substring(0, 160) + '...' }
    Write-Output ("[{0}] {1,2}. {2,-58} esperado {3} -> {4}  {5}" -f $flag, $script:num, $Endpoint, $Expected, $Response.Status, $Note)
    if (-not $ok) { Write-Output ("       respuesta: {0}" -f $message) }
    $global:results.Add([pscustomobject]@{
            Endpoint = $Endpoint; Expected = $Expected; Actual = $Response.Status; Ok = $ok; Note = $Note
        })
}

function New-Key { [guid]::NewGuid().ToString() }

Write-Output "===== GPIS ULTIMA MILLA - PRUEBA E2E DE LOS 27 ENDPOINTS ($today) ====="
Write-Output ""

# ---------------------------------------------------------------- 1. Health
$health = Call GET '/health'
Step 'GET /health' 200 $health

# ---------------------------------------------------------------- 2-3. Auth
$adminLogin = Call POST '/auth/login' @{ email = 'admin@logistica.local'; password = 'Admin1234!' }
Step 'POST /auth/login (admin)' 200 $adminLogin
$adminToken = $adminLogin.Data.token
$adminUser = $adminLogin.Data.user

$badLogin = Call POST '/auth/login' @{ email = 'admin@logistica.local'; password = 'incorrecta123' }
Step 'POST /auth/login (credenciales invalidas -> 401)' 401 $badLogin

$me = Call GET '/auth/me' $null $adminToken
Step 'GET /auth/me (admin)' 200 $me

# ---------------------------------------------------------------- 4. POST /auth/users
$suffix = Get-Date -Format 'HHmmss'
$newUserEmail = "operador.$suffix@logistica.local"
$createdUser = Call POST '/auth/users' @{ email = $newUserEmail; password = 'Operador1234!'; role = 'cliente'; displayName = 'Operador de Prueba' } $adminToken
Step 'POST /auth/users (crear usuario)' 201 $createdUser

# ---------------------------------------------------------------- 7-9. Zones
$zones = Call GET '/zones' $null $adminToken
Step 'GET /zones' 200 $zones
$centroZoneId = '10000000-0000-4000-8000-000000000001'
$norteZoneId = '10000000-0000-4000-8000-000000000002'
$surZoneId = '10000000-0000-4000-8000-000000000003'
foreach ($z in $zones.Data.items) {
    if ($z.name -eq 'Centro') { $centroZoneId = $z.id }
    if ($z.name -eq 'Norte') { $norteZoneId = $z.id }
    if ($z.name -eq 'Sur') { $surZoneId = $z.id }
}

$newZone = Call POST '/zones' @{ name = "Zona E2E $suffix" } $adminToken
Step 'POST /zones' 201 $newZone
$newZoneId = $newZone.Data.id

$zoneDetail = Call GET "/zones/$newZoneId" $null $adminToken
Step 'GET /zones/:id' 200 $zoneDetail

$zoneMissing = Call GET ("/zones/" + (New-Key)) $null $adminToken
Step 'GET /zones/:id (inexistente -> 404)' 404 $zoneMissing

# ---------------------------------------------------------------- 10-12. Orders
$orderBody = @{
    zoneId = $newZoneId
    deliveryAddress = 'Av. Amazonas N24-102 y Colón, piso 3'
    deliveryDate = $today
    deliveryTime = '10:30'
}
$order1 = Call POST '/orders' $orderBody $adminToken
Step 'POST /orders' 201 $order1
$order1Id = $order1.Data.id

$order2 = Call POST '/orders' (@{ zoneId = $newZoneId; deliveryAddress = 'Calle Guayaquil 123 y Sucre'; deliveryDate = $today; deliveryTime = '11:15' }) $adminToken
Step 'POST /orders (segundo pedido)' 201 $order2

$ordersList = Call GET "/orders?deliveryDate=$today" $null $adminToken
Step 'GET /orders?deliveryDate' 200 $ordersList
$orderDetail = Call GET "/orders/$order1Id" $null $adminToken
Step 'GET /orders/:id' 200 $orderDetail

# Pedidos extra en Centro para forzar una segunda ruta de la misma zona/fecha.
for ($i = 1; $i -le 3; $i++) {
    $extra = Call POST '/orders' (@{ zoneId = $centroZoneId; deliveryAddress = "Pasaje E2E $i, sector Centro"; deliveryDate = $today; deliveryTime = "1$i`:00" }) $adminToken
    if ($extra.Status -ne 201) { Write-Output "       aviso: pedido extra $i -> $($extra.Status)" }
}

# ---------------------------------------------------------------- 13. POST /route-plans
$planKey = New-Key
$plan = Call POST '/route-plans' @{ serviceDate = $today; capacityLimit = 4 } $adminToken @{ 'Idempotency-Key' = $planKey }
Step 'POST /route-plans (Idempotency-Key)' 200 $plan
$routeIds = @($plan.Data.routeIds)

$planReplay = Call POST '/route-plans' @{ serviceDate = $today; capacityLimit = 4 } $adminToken @{ 'Idempotency-Key' = $planKey }
Step 'POST /route-plans (replay idempotente)' 200 $planReplay

# ---------------------------------------------------------------- 14-15. GET /routes
$routes = Call GET "/routes?serviceDate=$today&limit=100" $null $adminToken
Step 'GET /routes?serviceDate&limit' 200 $routes
$routeItems = @($routes.Data.items)

$centroRoutes = @($routeItems | Where-Object { $_.zoneId -eq $centroZoneId })
$norteRoutes = @($routeItems | Where-Object { $_.zoneId -eq $norteZoneId })
$surRoutes = @($routeItems | Where-Object { $_.zoneId -eq $surZoneId })
Write-Output ("       rutas: total={0} centro={1} norte={2} sur={3}" -f $routeItems.Count, $centroRoutes.Count, $norteRoutes.Count, $surRoutes.Count)

$firstRoute = $routeItems[0]
$routeDetail = Call GET "/routes/$($firstRoute.id)" $null $adminToken
Step 'GET /routes/:id (detalle con stops)' 200 $routeDetail

# ---------------------------------------------------------------- 16. PUT /routes/:id/stop-order
$centroA = $centroRoutes[0]
$centroB = $centroRoutes[1]
$detailA = Call GET "/routes/$($centroA.id)" $null $adminToken
$stopIdsA = @($detailA.Data.stops | ForEach-Object { $_.orderId })
$reversed = [System.Collections.ArrayList]::new()
foreach ($id in $stopIdsA) { [void]$reversed.Insert(0, $id) }
$reorder = Call PUT "/routes/$($centroA.id)/stop-order" @{ orderIds = @($reversed) } $adminToken
Step 'PUT /routes/:id/stop-order' 200 $reorder

# ---------------------------------------------------------------- 18. POST /route-moves
$detailA2 = Call GET "/routes/$($centroA.id)" $null $adminToken
$movableStop = @($detailA2.Data.stops | Where-Object { $_.status -eq 'asignado_a_ruta' })[0]
$move = Call POST '/route-moves' @{ orderId = $movableStop.orderId; destinationRouteId = $centroB.id } $adminToken
Step 'POST /route-moves' 200 $move

# ---------------------------------------------------------------- 19. POST /late-order-placements
$lateOrder = Call POST '/orders' (@{ zoneId = $centroZoneId; deliveryAddress = 'Pedido tardío E2E 999'; deliveryDate = $today; deliveryTime = '18:45' }) $adminToken
$lateOrderId = $lateOrder.Data.id
$latePlacement = Call POST '/late-order-placements' @{ orderId = $lateOrderId; capacityLimit = 4 } $adminToken @{ 'Idempotency-Key' = (New-Key) }
Step 'POST /late-order-placements' 200 $latePlacement ("status=" + $latePlacement.Data.status)

# ---------------------------------------------------------------- 17. POST /routes/:id/cancel
$surRoute = $surRoutes[0]
$cancel = Call POST "/routes/$($surRoute.id)/cancel" $null $adminToken
Step 'POST /routes/:id/cancel' 200 $cancel

# ---------------------------------------------------------------- 20-24. Couriers
$newCourier = Call POST '/couriers' @{ displayName = "Repartidor E2E $suffix"; maxOrdersPerTrip = 5 } $adminToken
Step 'POST /couriers' 201 $newCourier
$newCourierId = $newCourier.Data.id

$couriers = Call GET '/couriers?available=true&limit=50' $null $adminToken
Step 'GET /couriers?available=true&limit' 200 $couriers

$toggle = Call PATCH "/couriers/$newCourierId/availability" @{ isAvailable = $true } $adminToken
Step 'PATCH /couriers/:id/availability' 200 $toggle

$couriersOff = Call GET '/couriers?available=false' $null $adminToken
Step 'GET /couriers?available=false' 200 $couriersOff

# Asignar la ruta Norte al Repartidor Demo 1 (vinculado al usuario repartidor1).
$courier1Id = '40000000-0000-4000-8000-000000000001'
$norteRoute = $norteRoutes[0]
$assignment = Call POST '/courier-assignments' @{ routeId = $norteRoute.id; courierId = $courier1Id } $adminToken
Step 'POST /courier-assignments' 200 $assignment

$activeRouteAdmin = Call GET "/couriers/$courier1Id/route" $null $adminToken
Step 'GET /couriers/:id/route (admin)' 200 $activeRouteAdmin
$activeRoute = $activeRouteAdmin.Data.item

$newCourierActive = Call GET "/couriers/$newCourierId/route" $null $adminToken
Step 'GET /couriers/:id/route (sin ruta -> item null)' 200 $newCourierActive

# ---------------------------------------------------------------- 25-27. Repartidor flow
$driverLogin = Call POST '/auth/login' @{ email = 'repartidor1@logistica.local'; password = 'Repartidor1234!' }
Step 'POST /auth/login (repartidor)' 200 $driverLogin
$driverToken = $driverLogin.Data.token
$driverUser = $driverLogin.Data.user
Write-Output ("       repartidor1 courierId={0} role={1}" -f $driverUser.courierId, $driverUser.role)

$driverMe = Call GET '/auth/me' $null $driverToken
Step 'GET /auth/me (repartidor)' 200 $driverMe

$driverRoute = Call GET "/couriers/$($driverUser.courierId)/route" $null $driverToken
Step 'GET /couriers/:id/route (repartidor, su propia hoja)' 200 $driverRoute

$stops = @($driverRoute.Data.item.stops)
Write-Output ("       paradas de la ruta activa: {0}" -f $stops.Count)

foreach ($stop in $stops) {
    $orderId = $stop.orderId
    $delivery = Call GET "/delivery-orders/$orderId" $null $driverToken
    Step 'GET /delivery-orders/:id (repartidor)' 200 $delivery

    $version = $delivery.Data.version
    foreach ($target in @('recogido', 'en_camino', 'entregado')) {
        $change = Call POST '/delivery-status-changes' @{ orderId = $orderId; newStatus = $target; expectedVersion = $version } $driverToken @{ 'Idempotency-Key' = (New-Key) }
        Step "POST /delivery-status-changes ($target)" 200 $change
        if ($change.Status -eq 200) { $version = $change.Data.version }
    }
}

$completion = Call POST '/route-completions' @{ routeId = $activeRoute.routeId } $driverToken
Step 'POST /route-completions' 200 $completion

# RBAC del repartidor: acciones exclusivas de personal deben ser 403.
$rbac1 = Call POST '/zones' @{ name = 'Zona prohibida' } $driverToken
Step 'RBAC repartidor: POST /zones -> 403' 403 $rbac1
$rbac2 = Call POST '/couriers' @{ displayName = 'Prohibido'; maxOrdersPerTrip = 2 } $driverToken
Step 'RBAC repartidor: POST /couriers -> 403' 403 $rbac2
$rbac3 = Call POST '/route-plans' @{ serviceDate = $today; capacityLimit = 2 } $driverToken @{ 'Idempotency-Key' = (New-Key) }
Step 'RBAC repartidor: POST /route-plans -> 403' 403 $rbac3
$rbac4 = Call GET '/couriers' $null $driverToken
Step 'RBAC repartidor: GET /couriers -> 403' 403 $rbac4
$rbac5 = Call PATCH "/couriers/$newCourierId/availability" @{ isAvailable = $false } $driverToken
Step 'RBAC repartidor: PATCH availability de otro -> 403' 403 $rbac5

# ---------------------------------------------------------------- Cliente flow
$clientLogin = Call POST '/auth/login' @{ email = 'cliente@logistica.local'; password = 'Cliente1234!' }
Step 'POST /auth/login (cliente)' 200 $clientLogin
$clientToken = $clientLogin.Data.token

$clientZones = Call GET '/zones' $null $clientToken
Step 'GET /zones (cliente)' 200 $clientZones

$clientOrderBody = @{
    zoneId = $norteZoneId
    deliveryAddress = 'Mi casa E2E, Calle Los Cedros 456'
    deliveryDate = $today
    deliveryTime = '15:00'
}
$clientOrder = Call POST '/orders' $clientOrderBody $clientToken
Step 'POST /orders (cliente)' 201 $clientOrder
$clientOrderId = $clientOrder.Data.id

$clientOrders = Call GET '/orders' $null $clientToken
Step 'GET /orders (cliente, solo los suyos)' 200 $clientOrders
$clientOrderDetail = Call GET "/orders/$clientOrderId" $null $clientToken
Step 'GET /orders/:id (cliente)' 200 $clientOrderDetail

$clientRbac1 = Call Post '/couriers' @{ displayName = 'Nope'; maxOrdersPerTrip = 1 } $clientToken
Step 'RBAC cliente: POST /couriers -> 403' 403 $clientRbac1
$clientRbac2 = Call GET '/routes' $null $clientToken
Step 'RBAC cliente: GET /routes -> 403' 403 $clientRbac2
$clientRbac3 = Call Get '/delivery-orders/00000000-0000-4000-8000-000000000000' $null $clientToken
Step 'RBAC cliente: GET /delivery-orders -> 403' 403 $clientRbac3

# Registro publico de cliente (endpoint 2).
$registerEmail = "cliente.registro.$suffix@logistica.local"
$registered = Call POST '/auth/register' @{ email = $registerEmail; password = 'Registro1234!'; displayName = 'Cliente Registrado' }
Step 'POST /auth/register (público)' 201 $registered

# ---------------------------------------------------------------- 6. POST /auth/logout
$logout = Call POST '/auth/logout' $null $clientToken
Step 'POST /auth/logout' 200 $logout
$afterLogout = Call GET '/auth/me' $null $clientToken
Step 'GET /auth/me tras logout (token revocado -> 401)' 401 $afterLogout

# ---------------------------------------------------------------- Resumen
Write-Output ""
Write-Output "==================== RESUMEN ===================="
$passed = $global:results.Count - $script:failures
Write-Output ("Pruebas ejecutadas: {0}   OK: {1}   FALLOS: {2}" -f $global:results.Count, $passed, $script:failures)
if ($script:failures -gt 0) {
    Write-Output "--- Fallos ---"
    $global:results | Where-Object { -not $_.Ok } | ForEach-Object {
        Write-Output ("  {0}: esperado {1}, recibido {2}" -f $_.Endpoint, $_.Expected, $_.Actual)
    }
    exit 1
}
exit 0
