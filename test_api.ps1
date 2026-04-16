# =====================================================================
# Script Test API Perpustakaan - PowerShell
# Menguji semua endpoint dan memastikan response JSON valid
# =====================================================================

$BaseUrl = "http://127.0.0.1:8000"
$Headers = @{ "Accept" = "application/json"; "Content-Type" = "application/json" }
$Token = ""

function Test-Endpoint {
    param(
        [string]$Name,
        [string]$Method,
        [string]$Url,
        [string]$Body = "",
        [hashtable]$ExtraHeaders = @{}
    )

    Write-Host "`n===== $Name =====" -ForegroundColor Cyan
    Write-Host "$Method $Url" -ForegroundColor Yellow

    $h = $Headers.Clone()
    foreach ($key in $ExtraHeaders.Keys) {
        $h[$key] = $ExtraHeaders[$key]
    }

    try {
        $params = @{
            Uri     = $Url
            Method  = $Method
            Headers = $h
        }
        if ($Body -ne "") {
            $params["Body"] = $Body
        }

        $response = Invoke-RestMethod @params -ErrorAction Stop
        $json = $response | ConvertTo-Json -Depth 10
        Write-Host "RESULT:" -ForegroundColor Green
        Write-Host $json
        return $response
    }
    catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        try {
            $reader = [System.IO.StreamReader]::new($_.Exception.Response.GetResponseStream())
            $errorBody = $reader.ReadToEnd()
            $reader.Close()
            Write-Host "STATUS: $statusCode" -ForegroundColor Red
            Write-Host "RESULT: $errorBody"
            return ($errorBody | ConvertFrom-Json)
        }
        catch {
            Write-Host "STATUS: $statusCode" -ForegroundColor Red
            Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
            return $null
        }
    }
}

Write-Host "============================================" -ForegroundColor Magenta
Write-Host "   TEST API PERPUSTAKAAN SEKOLAH" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta

# 1. Test root endpoint
Test-Endpoint -Name "ROOT /" -Method "GET" -Url "$BaseUrl/"

# 2. Test API health
Test-Endpoint -Name "API TEST" -Method "GET" -Url "$BaseUrl/api/test"

# 3. Test GET /api/login (harus return 405)
Test-Endpoint -Name "GET /api/login (expect 405)" -Method "GET" -Url "$BaseUrl/api/login"

# 4. Test POST /api/login
$loginBody = '{"email":"admin@sekolah.com","password":"smkws"}'
$loginResult = Test-Endpoint -Name "POST /api/login" -Method "POST" -Url "$BaseUrl/api/login" -Body $loginBody

if ($loginResult -and $loginResult.token) {
    $Token = $loginResult.token
    Write-Host "`nTOKEN: $Token" -ForegroundColor Green
} else {
    Write-Host "`nLOGIN GAGAL - tidak bisa melanjutkan test protected endpoints" -ForegroundColor Red
    exit 1
}

$AuthHeaders = @{ "Authorization" = "Bearer $Token" }

# 5. Test GET /api/buku (kosong)
Test-Endpoint -Name "GET /api/buku" -Method "GET" -Url "$BaseUrl/api/buku"

# 6. Test POST /api/buku (tambah buku)
$bukuBody = '{"judul":"Pemrograman Laravel","penulis":"John Doe","penerbit":"Erlangga","tahun_terbit":2024,"stok":10}'
$bukuResult = Test-Endpoint -Name "POST /api/buku (tambah)" -Method "POST" -Url "$BaseUrl/api/buku" -Body $bukuBody -ExtraHeaders $AuthHeaders

$bukuId = if ($bukuResult -and $bukuResult.data) { $bukuResult.data.id } else { 1 }

# 7. Test GET /api/buku/{id}
Test-Endpoint -Name "GET /api/buku/$bukuId" -Method "GET" -Url "$BaseUrl/api/buku/$bukuId"

# 8. Test GET /api/buku (sekarang ada data)
Test-Endpoint -Name "GET /api/buku (with data)" -Method "GET" -Url "$BaseUrl/api/buku"

# 9. Test POST /api/anggota (tambah anggota)
$anggotaBody = '{"nama":"Budi Santoso","kelas":"XII RPL 1","alamat":"Jl. Merdeka No. 10","no_hp":"081234567890"}'
$anggotaResult = Test-Endpoint -Name "POST /api/anggota (tambah)" -Method "POST" -Url "$BaseUrl/api/anggota" -Body $anggotaBody -ExtraHeaders $AuthHeaders

$anggotaId = if ($anggotaResult -and $anggotaResult.data) { $anggotaResult.data.id } else { 1 }

# 10. Test GET /api/anggota
Test-Endpoint -Name "GET /api/anggota" -Method "GET" -Url "$BaseUrl/api/anggota"

# 11. Test GET /api/anggota/{id}
Test-Endpoint -Name "GET /api/anggota/$anggotaId" -Method "GET" -Url "$BaseUrl/api/anggota/$anggotaId"

# 12. Test POST /api/transaksi/pinjam
$pinjamBody = "{`"anggota_id`":$anggotaId,`"buku_id`":$bukuId}"
$pinjamResult = Test-Endpoint -Name "POST /api/transaksi/pinjam" -Method "POST" -Url "$BaseUrl/api/transaksi/pinjam" -Body $pinjamBody -ExtraHeaders $AuthHeaders

$transaksiId = if ($pinjamResult -and $pinjamResult.data) { $pinjamResult.data.id } else { 1 }

# 13. Test GET /api/transaksi
Test-Endpoint -Name "GET /api/transaksi" -Method "GET" -Url "$BaseUrl/api/transaksi"

# 14. Test GET /api/transaksi/{id}
Test-Endpoint -Name "GET /api/transaksi/$transaksiId" -Method "GET" -Url "$BaseUrl/api/transaksi/$transaksiId"

# 15. Test POST /api/transaksi/kembali/{id}
Test-Endpoint -Name "POST /api/transaksi/kembali/$transaksiId" -Method "POST" -Url "$BaseUrl/api/transaksi/kembali/$transaksiId" -ExtraHeaders $AuthHeaders

# 16. Test akses endpoint tanpa token (expect 401)
Test-Endpoint -Name "POST /api/buku TANPA TOKEN (expect 401)" -Method "POST" -Url "$BaseUrl/api/buku" -Body $bukuBody

# 17. Test endpoint tidak ada (expect 404)
Test-Endpoint -Name "GET /api/xyz (expect 404)" -Method "GET" -Url "$BaseUrl/api/xyz"

# 18. Test POST /api/logout
Test-Endpoint -Name "POST /api/logout" -Method "POST" -Url "$BaseUrl/api/logout" -ExtraHeaders $AuthHeaders

Write-Host "`n============================================" -ForegroundColor Magenta
Write-Host "   SEMUA TEST SELESAI!" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta
