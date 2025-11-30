:: ==================================================
::  Windows-MAC-Address-Spoofer v9.0 - Auto Random
:: ==================================================
::  Developer: Scrut1ny
::  Contributors: Mathieu, Sintrode, Mustafachyi
::  https://github.com/Scrut1ny/Windows-MAC-Address-Spoofer
:: ==================================================

@echo off
title Matrix Ethernet Mac Changer ^| v9.0 ^| Auto-Random
setlocal EnableDelayedExpansion
mode con:cols=66 lines=20

:: Check for admin rights
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo( && echo   [33m# Administrator privileges are required. && echo([0m
    runas /user:Administrator "%~0" %*
    exit /b
)

:: Variable(s)
set "reg_path=HKLM\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}"

:: Automatically find first available NIC and spoof it
set "NetworkAdapter="
set "count=0"

:FindFirstNIC
for /f "skip=2 tokens=2 delims=," %%A in ('wmic nic get NetConnectionId /format:csv 2^>nul') do (
    for /f "delims=" %%B in ("%%~A") do (
        if not defined NetworkAdapter (
            set "NetworkAdapter=%%B"
            set /a "count+=1"
            goto :SpoofMAC
        )
    )
)

if not defined NetworkAdapter (
    cls && echo( && echo   [31m[!] No network adapters found.[0m
    echo( && echo   [35m# Press any key to exit...[0m && >nul pause
    exit /b
)

:SpoofMAC
cls && echo( && echo   [35m[i] Auto-spoofing MAC address...[0m && echo(
echo   [36m^> Selected NIC :[0m !NetworkAdapter!

:: Get current MAC and Index
call :MAC_RECIEVE
call :GEN_MAC

echo   [36m^> Previous MAC :[0m !MAC!
echo   [36m^> New MAC      :[0m !mac_address_print!
echo(

:: Perform the spoof
>nul 2>&1 (
    netsh interface set interface "!NetworkAdapter!" admin=disable
    reg add "!reg_path!\!Index!" /v "NetworkAddress" /t REG_SZ /d "!mac_address!" /f
    netsh interface set interface "!NetworkAdapter!" admin=enable
)

echo   [32m[+] MAC address successfully randomized![0m
echo( && echo   [35m[i] Refreshing network configuration...[0m

:: Refresh network configuration
>nul 2>&1 (
    ipconfig /release 
    arp -d *
    ipconfig /renew
    powershell Restart-Service -Force -Name "winmgmt"
)

echo( && echo   [32m[+] Spoofing completed successfully![0m
echo( && echo   [35m# Press any key to exit...[0m && >nul pause
exit /b

:: Generating Random MAC Address
:GEN_MAC
set #hex_chars=0123456789ABCDEFAE26
set mac_address=
for /l %%A in (1,1,11) do (
    set /a "random_index=!random! %% 16"
    for %%B in (!random_index!) do (
        set mac_address=!mac_address!!#hex_chars:~%%B,1!
    )
)
set /a "random_index=!random! %% 4 + 17"
set mac_address=!mac_address:~0,1!!#hex_chars:~%random_index%,1!!mac_address:~1!

:: Add colons after every two characters for printing
set mac_address_print=!mac_address:~0,2!:!mac_address:~2,2!:!mac_address:~4,2!:!mac_address:~6,2!:!mac_address:~8,2!:!mac_address:~10,2!
exit /b

:: Retrieving Current MAC Address
:MAC_RECIEVE
call :NIC_INDEX

:: An unaltered MAC address will not be present in the registry. As a result, we retrieve it via WMIC.
for /f "tokens=2 delims==" %%A in ('wmic nic where "Index='!Index!'" get MacAddress /format:value ^| find "MACAddress"') do (
    set "MAC=%%A"
)
exit /b

:: Retrieving current caption & converting into a Index
:NIC_INDEX
for /f "tokens=2 delims=[]" %%A in ('wmic nic where "NetConnectionId='!NetworkAdapter!'" get Caption /format:value ^| find "Caption"') do (
    set "Index=%%A"
    set "Index=!Index:~-4!"
)
exit /b 0