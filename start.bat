@echo off
title Minecraft 1.21.11 Paper Server
cd /d "%~dp0"
java -Xms2G -Xmx4G -XX:+UseG1GC -jar paper-1.21.11-133.jar nogui
echo.
echo Server stopped. Press any key to close...
pause >nul
