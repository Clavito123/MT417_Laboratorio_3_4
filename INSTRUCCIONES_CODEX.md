# Carga del repositorio con Codex (Windows)

1. Descomprimir el ZIP y abrir la carpeta `MT417_GitHub_Entrega` como proyecto local en Codex (o VS Code con Codex).
2. En GitHub, cambiar el repositorio a privado antes de publicar el contenido y añadir al profesor como colaborador. Confirmar permisos para compartir los datos. Verificar que Git está instalado y que tu sesión GitHub está autenticada; no entregar tokens por chat.
3. Copiar a Codex el siguiente encargo:

> Trabaja en la carpeta local MT417_GitHub_Entrega. Lee README.md, ESTADO_ENTREGA.md y .gitignore. Verifica que están las cinco carpetas exigidas, los archivos del informe y el PDF. No modifiques los resultados, no inventes evidencias ni commits de otros integrantes. Comprueba `git status`, la exclusión de respaldo_local y la ausencia de secretos. Este proyecto contiene voz y datos personales: verifica que el remoto sea privado y que yo autorice la publicación. Usa la URL HTTPS copiada de mi repositorio GitHub (en la captura aparece `https://github.com/Clavito123/MT417_Laboratorio_3_4..git`, con dos puntos antes de git; confírmala). Si está vacío, inicializa Git en main, configura el remoto, prepara un commit con los archivos de entrega usando mi identidad Git real y muéstrame el resumen antes de hacer push. Solicita autorización cuando sea necesaria. No uses force push, no borres archivos ni subas respaldo_local. Tras mi aprobación, ejecuta git push -u origin main y verifica que el commit aparece en GitHub. Devuélveme el enlace y el hash del commit. Si falta autenticación, detente y dime cómo iniciarla.

Comandos equivalentes, después de revisar privacidad y autenticar GitHub:

```powershell
git init -b main
git remote add origin https://github.com/Clavito123/MT417_Laboratorio_3_4..git
git add .
git status --short
git commit -m "Integra informe y archivos del laboratorio MT417"
git push -u origin main
```

No ejecutar `git init` ni `git remote add` si ya existen, ni publicar hasta confirmar el remoto y la privacidad. Cada compañero debe hacer sus propios aportes reales mediante commits desde su cuenta. No se ha hecho ningún push desde este entorno.
