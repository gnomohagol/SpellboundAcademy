# Voz británica para los dos cursos

Mantendría los WAV actuales mientras se compara Flite con Piper Alba. Probaría primero Alba como candidata neuronal para mejorar la entonación. Generaría los 192 clips fuera del juego una sola vez tras elegir la voz. Así cada partida sigue funcionando sin red, sin instalar un sintetizador y sin esperas de síntesis.

| Opción | Ventaja | Limitación |
|---|---|---|
| eSpeak NG 1.52, variante británica RP | Ya instalado, permite ajustar el ritmo y sirve de referencia | Sigue usando síntesis por formantes, con timbre sintético |
| [Flite](https://github.com/festvox/flite), voz AWB | Disponible localmente, voz escocesa, genera PCM a 16 kHz | Conviene revisar el acento y la pronunciación del diccionario inglés antes de adoptarla |
| [Piper](https://github.com/OHF-Voice/piper1-gpl), [Alba medium](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_GB/alba/medium/MODEL_CARD) | Voz en_GB de un hablante, 22,05 kHz, inferencia local | Requiere preparar el motor y el modelo. Usa eSpeak NG para la fonetización. La ficha indica ajuste desde una voz estadounidense |

## Comparación reproducible

En voice_candidates/ están los pares awb y rp para «different» y «Each team wore a different colour.». La palabra dura 0,93 s en ambos casos y la frase 2,08 y 2,31 s respectivamente. Se verificaron formato, duración y presencia de señal. Falta la escucha comparativa. Para regenerar la palabra desde la raíz y repetir con la frase cambiando el texto y el sufijo a _sentence.wav se usan estos comandos.

```sh
flite -voice awb -t different -o voice_candidates/awb_word.wav
espeak-ng -v en-gb-x-rp -s 145 -w voice_candidates/rp_word.wav different
```

Escuchar a volumen equivalente y en orden aleatorio junto al par different de voice/. Pedir a un docente que transcriba primero sin ver la solución y después valore claridad, acento británico, ritmo y naturalidad. Ampliar a «answer», «weight» y «pronunciation» antes de decidir. Descartar voces que oculten finales o induzcan errores. Comprobar todas las frases y ejecutar `python3 tools/check_data.py` al integrar la voz elegida.

## Comparador local

Abrir [la prueba de escucha](../voice_candidates/index.html). El primer reto compara las cinco variantes con el mismo texto. Los otros seis comparan la voz actual con dos modelos Piper. La selección es provisional hasta probar la inteligibilidad con la familia. Los controles técnicos comprueban señal y formato, no la pronunciación. Las muestras quedan fuera de Godot mediante .gdignore.

Se generaron 28 clips de prueba en CPU con piper-tts 1.9.2 en un entorno virtual temporal. No se distribuyen modelos. Para repetir, descargar los archivos .onnx y .onnx.json de cada carpeta medium y guardarlos como alba.onnx, alba.onnx.json, northern_english_male.onnx y northern_english_male.onnx.json en una carpeta externa. Ejecutar con el intérprete del entorno virtual:

```sh
python -m pip install piper-tts==1.9.2
python -B tools/sample_voice.py /ruta/a/modelos
```

- [Alba](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_GB/alba/medium). Conjunto de [Edimburgo](https://datashare.ed.ac.uk/handle/10283/3270), CC BY 4.0 según la ficha. SHA-256 del modelo 1f9da809b6da1ef4190bb5dd6cce4f4af803274539e9cf9e0693085150bac3d7.
- [Northern English Male](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_GB/northern_english_male/medium). Alternativa masculina del norte de Inglaterra para el mago, 22,05 kHz. Conjunto [OpenSLR 83](https://www.openslr.org/83/), CC BY-SA 4.0 según la ficha. SHA-256 del modelo 41199d55776c142c151e018cf77bea80ca5f01b7b834f81cd781df5b751bf2fb.

Para uso interno. Revisar por separado las condiciones de cada motor, modelo y salida antes de publicar. No se incluyó Alan por las restricciones indicadas en su ficha.

## Voz elegida por Álvaro · Archimago

La prueba local se inicia con `./tools/archimago.sh` y se verifica con `./tools/archimago.sh --test`. Usa un escenario temporal y partidas independientes. Los audios de producción permanecen en voice/. Para regenerar los candidatos, instala praat-parselmouth junto a Piper y ejecuta `python -B tools/build_archimago.py /ruta/alba.onnx`. Conserva los 14 archivos de la audición original. Los demás usan la misma transformación de tono y resonancia con duración multiplicada por 1,18.
