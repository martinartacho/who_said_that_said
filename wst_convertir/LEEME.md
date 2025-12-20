# Convertir frases desde csv a json

## Requisitos previos
Tener instalado Python. Si no tienes instalado:
Descarga Python: https://www.python.org/downloads/

Instálalo marcando "Add Python to PATH"

Reinicia PowerShell/CMD

## ¿Cómo usarlo?

### Paso 1: Prepara tu Excel
Tu Excel debe tener estas columnas (en cualquier orden):

text
´´´id          (opcional, si no pones, se genera automático)
text        (OBLIGATORIO - la frase)
correctSeries (OBLIGATORIO - nombre de la serie)
character   (OBLIGATORIO - personaje)
season      (opcional - número)
episode     (opcional - número)
´´´
Ejemplo de tu Excel:

text
id	text	correctSeries	character	season	episode
1	"I'm not superstitious..."	The Office	Michael Scott	7	9
2	"How you doin'?"	Friends	Joey Tribbiani	4	1
3	"Winter is coming"	Game of Thrones	Eddard Stark	1	1

### Paso 2: Guardar como CSV
En LibreOffice: Archivo → Guardar como

Tipo: CSV (Texto)

Nombre: frases.csv

Guardar en la misma carpeta que el script

## Crea un archivo frases_ejemplo.csv con este contenido:

csv
id,text,correctSeries,character,season,episode
1,"I'm not superstitious, but I am a little stitious.",The Office,Michael Scott,7,9
2,"How you doin'?",Friends,Joey Tribbiani,4,1
3,"Winter is coming.",Game of Thrones,Eddard Stark,1,1


## Verifica tu CSV actual
powershell

Get-Content frases.csv

## Si está vacío o mal, usa el de ejemplo
Copia el contenido de arriba en frases_ejemplo.csv

Renómbralo a frases.csv

## Ejecuta el script Python

python convertir_csv.py




