@echo off
setlocal
pushd "%~dp0.." || exit /b 1
set "OMNITRACE_LOCAL=1"
set "OMNITRACE_HOSTS=localhost,127.0.0.1"
set "OMNITRACE_PHP=php"
if exist "%SystemDrive%\xampp\php\php.exe" set "OMNITRACE_PHP=%SystemDrive%\xampp\php\php.exe"
"%OMNITRACE_PHP%" -d post_max_size=3M -d upload_max_filesize=2M -S 127.0.0.1:5000 -t public dev-router.php
set "OMNITRACE_EXIT=%ERRORLEVEL%"
popd
exit /b %OMNITRACE_EXIT%
