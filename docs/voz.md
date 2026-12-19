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

## Petición

Autorizar una prueba de Piper en entorno aislado con los [archivos de Alba](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_GB/alba/medium) en_GB-alba-medium.onnx (unos 63 MB) y su .onnx.json. No se descargaron. Revisar por separado las condiciones del motor, la voz y los clips antes de distribuirlos. La ficha atribuye CC BY 4.0 al conjunto de entrenamiento. Conservar fuente, versión y atribución.
