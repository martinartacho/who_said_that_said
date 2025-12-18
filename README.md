# who_said_that_said

# "Who Said That?"
## Descripción General
"Who Said That?" es una aplicación móvil desarrollada en Flutter que consiste en un juego de preguntas donde los jugadores deben adivinar qué personaje de series de televisión dijo ciertas frases.

## Características Principales
Selección de Series: Los jugadores pueden elegir entre varias series de televisión para jugar.
Modo de Juego: El juego presenta citas y los jugadores deben adivinar qué personaje de las series seleccionadas dijo cada frase.
Personalización: Incluye una pantalla de configuración para ajustar las preferencias del juego.

## Estructura del Proyecto
/lib: Contiene el código fuente principal de la aplicación.
main.dart: Punto de entrada de la aplicación.
/screens: Pantallas de la aplicación.
home_screen.dart: Pantalla principal para seleccionar series.
config_screen.dart: Pantalla de configuración.
/services: Lógica de negocio.
quote_service.dart: Servicio para gestionar las citas.
## Dependencias
Flutter SDK (versión >=3.0.0 <4.0.0)
Paquetes Flutter estándar
flutter_lints para el análisis de código

## Datos
Las citas y personajes se cargan desde un archivo JSON (assets/data/quotes.json).
Incluye una lista de series populares como "The Office", "Friends", "Brooklyn 99", entre otras.
## Estado Actual
La aplicación está en desarrollo, con una interfaz de usuario básica y funcionalidades principales implementadas, incluyendo la selección de series y la navegación entre pantallas.