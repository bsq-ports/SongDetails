param (
    [Parameter(Mandatory=$false)]
    [Switch]$debug_so,
    [Parameter(Mandatory=$false)]
    [Switch]$log,
    [Parameter(Mandatory=$false)]
    [Switch]$release
)

& $PSScriptRoot/build.ps1 -release:$release
if (-not ($LastExitCode -eq 0)) {
    echo "build failed, not copying"
    exit $LASTEXITCODE
}

if ($debug_so.IsPresent) {
    & adb push build/debug/libsongdetails.so /sdcard/ModData/com.beatgames.beatsaber/Modloader/libs/libsongdetails.so
} else {
    & adb push build/libsongdetails.so /sdcard/ModData/com.beatgames.beatsaber/Modloader/libs/libsongdetails.so
}

& adb shell am force-stop com.beatgames.beatsaber
& adb shell am start com.beatgames.beatsaber/com.unity3d.player.UnityPlayerGameActivity
Start-Sleep -Seconds 1.0
& adb shell am start com.beatgames.beatsaber/com.unity3d.player.UnityPlayerGameActivity
if ($log.IsPresent) {
    & $PSScriptRoot/log.ps1
}