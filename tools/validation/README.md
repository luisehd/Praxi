# Validación BrighterScript

La versión del compilador está fijada en `package.json`. El workflow usa Node LTS y ejecuta `npx bsc` sin generar paquete ni staging. La validación estructural comprueba todos los XML de `components/` y las claves/tipos enteros requeridos de `manifest`.

## Línea base de build 567

La primera ejecución sin filtros produjo 115 errores y una advertencia. Los códigos fueron:

- BS1001: 5
- BS1013: 1 (advertencia)
- BS1019: 9
- BS1039: 16
- BS1066: 41
- BS1075: 2
- BS1080: 4
- BS1081: 17
- BS1096: 9
- BS1109: 9
- BS1140: 3

BS1019 y los errores BS1039/BS1066/BS1075/BS1080/BS1081/BS1096/BS1109 asociados aparecen en tres archivos donde el identificador BrightScript `eNum` es interpretado por el parser de BrighterScript como la palabra reservada `enum`, aunque el archivo tiene extensión `.brs`. Los filtros son deliberadamente limitados a esos archivos y a esos códigos de diagnóstico; no se filtran archivos completos ni errores globales. Referencia: documentación oficial de BrighterScript sobre filtros de diagnósticos y el diagnóstico BS1019.

Tras aplicar esos filtros, quedan documentados ocho errores semánticos preexistentes (cinco BS1001 y tres BS1140) y una advertencia BS1013. No se modifican porque pertenecen a componentes fuera del alcance de esta tarea. El script compara cada diagnóstico por archivo, línea, columna, severidad, código y mensaje. Cualquier diagnóstico nuevo falla la validación. Si un diagnóstico de línea base desaparece, se informa como mejora y no bloquea. La línea base no incluye errores sintácticos.

## Empaquetado Roku

`roku-package.yml` excluye `.github/`, `node_modules/`, `bsconfig.json`, `package.json` y `package-lock.json` del ZIP instalable.
