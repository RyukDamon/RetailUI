@echo off
chcp 65001 >nul
rem Une lo que se colocó en el mapa (jefes, entradas, pasos) en todas las cuentas.
rem Antes: salir del personaje o /reload. Después: /reload en el juego.
where py >nul 2>nul
if %errorlevel%==0 (
    py -3 "%~dp0Herramientas\unir_jefes.py"
) else (
    python "%~dp0Herramientas\unir_jefes.py"
)
echo.
pause
