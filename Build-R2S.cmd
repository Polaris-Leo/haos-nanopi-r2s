@echo off
setlocal
title NanoPi R2S - HAOS 19.0.rc1 SD test build
echo This builds on local Docker Desktop using 16 jobs and a privileged Linux container.
echo Allow at least 50 GiB in Docker storage. No flashing. Output folder:
set "OUT=%USERPROFILE%\HAOS-R2S-9fd61ea"
echo "%OUT%"
echo Existing R2S build volumes are reused. Keep this window open.
docker --context desktop-linux info --format "{{.OSType}}/{{.Architecture}} CPU={{.NCPU}}" || goto fail
docker --context desktop-linux ps -a --format "{{.Names}}" | findstr /x "haos-r2s-build" >nul
if not errorlevel 1 (
  echo An R2S build container already exists. No new build started.
  goto fail
)
if exist "%OUT%\haos_nanopi-r2s-19.0.rc1.img.xz" (
  echo Image already present. To avoid overwriting, move it and its checksum before a new build.
  goto fail
)
if not exist "%OUT%" mkdir "%OUT%"
if not exist "%OUT%" goto fail
docker --context desktop-linux build -t local/haos-r2s-desktop:1 "https://github.com/Polaris-Leo/haos-nanopi-r2s.git#52b96a739b4974d1592cccceb1e90de2ed3436e6:desktop" || goto fail
docker --context desktop-linux run --rm --privileged --name haos-r2s-build -v r2s-9fd61ea-src:/repo -v r2s-9fd61ea-cache:/cache -v r2s-9fd61ea-output:/build/output -v "%OUT%:/export" local/haos-r2s-desktop:1 || goto fail
echo Finished. See the SHA256 result above.
start "" explorer.exe "%OUT%"
pause
exit /b 0

:fail
echo Build stopped. Please share the last lines if you need help.
pause
exit /b 1
