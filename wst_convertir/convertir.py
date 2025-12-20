import csv
import json
import random
import pandas as pd
from pathlib import Path

def detectar_delimitador(archivo, n_lines=5):
    """Detecta automáticamente el delimitador del CSV"""
    delimitadores = [',', ';', '\t', '|']
    with open(archivo, 'r', encoding='utf-8') as f:
        muestra = ''.join([f.readline() for _ in range(n_lines)])
    
    conteos = {delim: muestra.count(delim) for delim in delimitadores}
    # Elegir el delimitador que aparece más veces
    delim_elegido = max(conteos.items(), key=lambda x: x[1])[0]
    
    # Verificar que no sea cero
    if conteos[delim_elegido] == 0:
        return ','  # Valor por defecto
    
    return delim_elegido

def leer_datos_csv(archivo):
    """Lee datos CSV detectando delimitador automáticamente"""
    print(f"📂 Detectando formato de {archivo}...")
    
    # Detectar delimitador
    delimiter = detectar_delimitador(archivo)
    print(f"   Delimitador detectado: {repr(delimiter)}")
    
    # Leer con el delimitador detectado
    with open(archivo, 'r', encoding='utf-8') as file:
        # Leer primera línea para ver si tiene encabezado
        primera_linea = file.readline().strip()
        file.seek(0)  # Volver al inicio
        
        # Verificar si la primera línea parece ser encabezado
        has_header = csv.Sniffer().has_header(primera_linea)
        
        reader = csv.DictReader(file, delimiter=delimiter)
        datos = list(reader)
    
    print(f"✅ CSV leído: {len(datos)} filas, {len(datos[0].keys()) if datos else 0} columnas")
    
    # Mostrar estructura
    if datos:
        print("\n📋 Estructura detectada:")
        print(f"   Columnas: {', '.join(datos[0].keys())}")
        print(f"   Primer registro: {datos[0]}")
    
    return datos

def leer_datos_excel(archivo):
    """Lee datos desde archivo Excel"""
    print(f"📂 Leyendo {archivo} como Excel...")
    
    try:
        # Intentar leer Excel (xls, xlsx)
        if str(archivo).endswith('.xls') or str(archivo).endswith('.xlsx'):
            df = pd.read_excel(archivo)
        # Intentar leer ODS
        elif str(archivo).endswith('.ods'):
            df = pd.read_excel(archivo, engine='odf')
        else:
            raise ValueError("Formato de Excel no soportado")
        
        print(f"✅ Excel leído: {len(df)} filas, {len(df.columns)} columnas")
        print(f"📋 Columnas: {', '.join(df.columns)}")
        
        # Convertir a lista de diccionarios
        datos = df.to_dict('records')
        return datos
    
    except Exception as e:
        print(f"❌ Error leyendo Excel: {e}")
        return None

def procesar_datos(datos):
    """Procesa los datos para crear la estructura JSON"""
    if not datos:
        return None
    
    quotes = []
    series_info = {}
    # Diccionario para mapear series -> personajes
    serie_a_personajes = {}
    
    # PRIMERA PASADA: Recolectar toda la información
    for i, fila in enumerate(datos):
        # Normalizar nombres de campos
        campo_id = next((k for k in fila.keys() if 'id' in k.lower()), 'id')
        campo_texto = next((k for k in fila.keys() if 'text' in k.lower() or 'frase' in k.lower()), 'text')
        campo_serie = next((k for k in fila.keys() if 'series' in k.lower() or 'serie' in k.lower()), 'correctSeries')
        campo_personaje = next((k for k in fila.keys() if 'character' in k.lower() or 'personaje' in k.lower()), 'character')
        campo_temporada = next((k for k in fila.keys() if 'season' in k.lower() or 'temporada' in k.lower()), 'season')
        campo_episodio = next((k for k in fila.keys() if 'episode' in k.lower() or 'episodio' in k.lower()), 'episode')
        
        # Obtener valores
        serie = fila.get(campo_serie, "").strip()
        personaje = fila.get(campo_personaje, "").strip()
        
        # Crear quote
        quote = {
            "id": i + 1,
            "text": fila.get(campo_texto, "").strip(),
            "correctSeries": serie,
            "character": personaje,
            "options": []  # Para las opciones de serie (no de personaje)
        }
        
        # Campos opcionales
        if campo_temporada in fila and fila[campo_temporada]:
            try:
                quote["season"] = int(fila[campo_temporada])
            except:
                quote["season"] = None
        
        if campo_episodio in fila and fila[campo_episodio]:
            try:
                quote["episode"] = int(fila[campo_episodio])
            except:
                quote["episode"] = None
        
        quotes.append(quote)
        
        # Estadísticas para el array de series
        if serie and serie.strip():
            if serie not in series_info:
                series_info[serie] = {
                    "count": 0, 
                    "characters": set(),
                    "seasons": set()
                }
            series_info[serie]["count"] += 1
            if personaje:
                series_info[serie]["characters"].add(personaje)
            if "season" in quote and quote["season"]:
                series_info[serie]["seasons"].add(quote["season"])
        
        # Mapeo serie -> personajes (para seleccionar personajes de otras series)
        if serie and personaje:
            if serie not in serie_a_personajes:
                serie_a_personajes[serie] = set()
            serie_a_personajes[serie].add(personaje)
    
    # Crear lista de TODOS los personajes únicos (para cuando no hay suficientes)
    todos_los_personajes = []
    for serie, personajes in serie_a_personajes.items():
        todos_los_personajes.extend(list(personajes))
    todos_los_personajes = list(set(todos_los_personajes))
    
    # SEGUNDA PASADA: Generar 4 opciones de personaje para cada quote
    for quote in quotes:
        personaje_correcto = quote["character"]
        serie_actual = quote["correctSeries"]
        
        # Lista de personajes de OTRAS series (excluyendo la serie actual)
        personajes_otras_series = []
        for serie, personajes in serie_a_personajes.items():
            if serie != serie_actual:
                personajes_otras_series.extend(list(personajes))
        
        # Si no hay suficientes en otras series, usar TODOS los personajes
        if len(personajes_otras_series) < 3:
            fuente_personajes = todos_los_personajes.copy()
            # Asegurarnos de excluir al personaje correcto
            if personaje_correcto in fuente_personajes:
                fuente_personajes.remove(personaje_correcto)
        else:
            fuente_personajes = personajes_otras_series
        
        # Seleccionar 3 personajes aleatorios (sin duplicados)
        try:
            random.seed(quote["id"] + 1000)  # Semilla diferente a las series
            opciones_personajes = random.sample(fuente_personajes, 3)
        except ValueError:
            # Si no hay suficientes, completar con "Personaje X"
            opciones_personajes = []
            for i in range(3):
                opciones_personajes.append(f"Personaje {i+1}")
        
        # Crear la lista final de 4 personajes (correcto + 3 otros)
        opciones_finales = [personaje_correcto] + opciones_personajes
        random.shuffle(opciones_finales)
        
        # Añadir al quote como "characterOptions" (distinto de "character")
        #  quote["characterOptions"] = opciones_finales
        quote["options"] = opciones_finales

    
    # Crear lista de series (para la sección "series" del JSON)
    series_list = []
    for nombre, info in series_info.items():
        series_list.append({
            "name": nombre,
            "totalQuotes": info["count"],
            "characters": sorted(list(info["characters"])),
            "seasons": sorted(list(info["seasons"])) if info["seasons"] else []
        })
    
    # Ordenar series por nombre
    series_list.sort(key=lambda x: x["name"])
    
    return {
        "quotes": quotes,
        "series": series_list,
        "metadata": {
            "totalQuotes": len(quotes),
            "totalSeries": len(series_list),
            "totalCharacters": sum(len(s["characters"]) for s in series_list)
        }
    }

def main():
    archivo = input("📝 Introduce el nombre del archivo (frases.csv, frases.xlsx, etc.): ").strip()
    
    if not Path(archivo).exists():
        print(f"❌ El archivo '{archivo}' no existe.")
        return
    
    # Detectar tipo de archivo
    extension = Path(archivo).suffix.lower()
    
    if extension in ['.csv', '.txt']:
        datos = leer_datos_csv(archivo)
    elif extension in ['.xls', '.xlsx', '.ods']:
        datos = leer_datos_excel(archivo)
    else:
        print(f"❌ Formato no soportado: {extension}")
        print("   Formatos soportados: CSV, TXT, XLS, XLSX, ODS")
        return
    
    if not datos:
        print("❌ No se pudieron leer datos del archivo.")
        return
    
    # Procesar datos
    print("\n🔄 Procesando datos...")
    resultado = procesar_datos(datos)
    
    if not resultado:
        print("❌ Error procesando los datos.")
        return
    
    # Guardar archivo
    archivo_salida = 'quotes.json'
    with open(archivo_salida, 'w', encoding='utf-8') as f:
        json.dump(resultado, f, indent=2, ensure_ascii=False)
    
    # Mostrar resumen
    print(f"\n🎉 {archivo_salida} generado con éxito!")
    print("📊 Resumen:")
    print(f"   • Frases procesadas: {resultado['metadata']['totalQuotes']}")
    print(f"   • Series únicas: {resultado['metadata']['totalSeries']}")
    print(f"   • Personajes distintos: {resultado['metadata']['totalCharacters']}")
    print(f"   • Series: {', '.join([s['name'] for s in resultado['series'][:5]])}" + 
          (f" y {len(resultado['series']) - 5} más..." if len(resultado['series']) > 5 else ""))
    
    # Mostrar ejemplo
    if resultado['quotes']:
        print(f"\n📄 Ejemplo de frase procesada:")
        ejemplo = resultado['quotes'][0]
        print(f"   ID: {ejemplo['id']}")
        print(f"   Texto: {ejemplo['text'][:50]}..." if len(ejemplo['text']) > 50 else f"   Texto: {ejemplo['text']}")
        print(f"   Serie correcta: {ejemplo['correctSeries']}")
        print(f"   Opciones: {', '.join(ejemplo['options'])}")

if __name__ == "__main__":
    print("=" * 50)
    print("CONVERSOR DE FRASES A JSON")
    print("=" * 50)
    main()