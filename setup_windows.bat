@echo off
echo Generando carpetas de plataforma...
call flutter create --org com.mari --project-name gestor_libros --platforms=windows,android,ios,macos,linux .
if errorlevel 1 goto error
echo Descargando paquetes...
call flutter pub get
if errorlevel 1 goto error
echo Abriendo la app...
call flutter run -d windows
goto end
:error
echo.
echo Algo fallo. Copia el mensaje de arriba y pasaselo a Claude.
pause
:end
