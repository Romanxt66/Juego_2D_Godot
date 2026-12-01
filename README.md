# Pogo: El Ascenso

Juego de plataformas vertical en 2D hecho con **Godot 4.7** y GDScript. Un pequeño personaje
sobre un pogo debe subir hasta la cima de un bosque nocturno en pixel art, esquivando espinas,
aprovechando hongos que impulsan y encendiendo faroles como puntos de control.

## Cómo jugar

| Acción | Teclado | Mando |
|---|---|---|
| Inclinar el pogo | ← → / A D | Cruceta / stick izquierdo |
| Cargar salto alto (mantener) | Espacio / ↑ / W | A |
| Volver al último farol | R | Y |
| Pantalla completa | F11 / Alt+Enter | — |

El personaje rebota solo: tú controlas la **inclinación** (dirección) y la **carga** (altura).

- Las **espinas** matan y te devuelven al último farol.
- **Caer** no mata, pero pierdes altura.
- Los **hongos** te lanzan muy alto.
- Las **ramas** se atraviesan desde abajo.

## Descargar y jugar

En [Releases](https://github.com/Romanxt66/Juego_2D_Godot/releases/latest) tienes los ejecutables listos para jugar:

- **Windows**: descarga `PogoElAscenso-Windows-x64.zip`, descomprime y abre `PogoElAscenso.exe`.
  Windows puede mostrar un aviso de SmartScreen porque el ejecutable no está firmado: pulsa "Más información" y luego "Ejecutar de todas formas".
- **Linux**: descarga `PogoElAscenso-Linux-x64.zip`, descomprime y ejecuta:

  ```bash
  chmod +x PogoElAscenso.x86_64
  ./PogoElAscenso.x86_64
  ```

## Ejecutar desde el código

1. Descarga [Godot 4.7](https://godotengine.org/download).
2. Abre `project.godot` desde el editor, o lanza el juego desde la terminal:

```bash
godot --path .
```

## Estructura

- `scripts/pogo_body.gd`: física del pogo, sin nodos, determinista a 60 Hz.
- `scripts/level_data.gd`: diseño del nivel, en 5 secciones.
- `scripts/level_view.gd`: hornea el nivel en una textura de pixel art.
- `scripts/background.gd` y `scripts/foreground.gd`: capas de parallax.
- `scripts/fx.gd`: faroles, luces, luciérnagas y partículas.
- `scripts/hud.gd` y `scripts/pixel_font.gd`: interfaz con una fuente bitmap propia.
- `scripts/main.gd`: estados de la partida, cámara, puntos de control y récords.

## Exportar los ejecutables

Necesitas tener instaladas las plantillas de exportación de Godot 4.7.2.

```bash
godot --headless --path . --export-release "Windows" build/windows/PogoElAscenso.exe
godot --headless --path . --export-release "Linux" build/linux/PogoElAscenso.x86_64
```

## Tests

```bash
# física del pogo
godot --headless --path . --script res://tests/run_tests.gd
# comprueba que cada tramo del nivel se puede superar (simula los saltos posibles)
godot --headless --path . --script res://tests/solve_level.gd
```
