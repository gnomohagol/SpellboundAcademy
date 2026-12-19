# Deletreo opcional por micrófono

El ejercicio sigue evaluando ortografía. El aprendiz escucha la palabra y puede decir las letras en inglés, por ejemplo «w, e, i, g, h, t». Reconocer una palabra completa revelaría su escritura y resolvería el ejercicio. El teclado sigue disponible en todo momento.

## Flujo propuesto

1. Cada sesión comienza con el micrófono apagado. Sin activación explícita no se solicita permiso, se abre el dispositivo ni se carga el modelo. Al elegir «Deletrear por voz», explicar que el audio se procesa en el equipo y se descarta. Pedir permiso solo al confirmar. Si falta el modelo local o se deniega el acceso, explicar el motivo una vez y mantener el teclado.
2. Esperar al final de la locución. Mientras se mantiene pulsado «Hablar» con ratón, pantalla o tecla asignada, mostrar «Escuchando», un indicador de nivel y el tiempo restante. Al soltar o alcanzar 15 segundos, cerrar la entrada y procesar. Escape, pérdida de foco, cambio de aprendiz, repetición del audio o salida cancelan y descartan el intento.
3. Mostrar la propuesta editable separada del texto previo. «Usar» inserta las letras en la selección actual. «Descartar» conserva la respuesta anterior. Ante silencio, ruido o baja confianza, ofrecer repetir o escribir sin contar fallo. Nunca completar letras a partir de la solución.
4. Solo la comprobación habitual con Intro evalúa la respuesta. Mantener el segundo Intro para avanzar. El reconocimiento por sí mismo nunca concede XP, monedas ni registra errores.

## Procesamiento local y privacidad

Evaluar un reconocedor local con gramática restringida a nombres de letras inglesas, incluida «zed», y repeticiones explícitas como «double l». Conservar letras consecutivas iguales. Probar especialmente b/d/p/t y m/n. Calibrar el umbral de rechazo con voces y acentos variados antes de habilitar la función. La solución y el curso quedan fuera del reconocedor.

Capturar en un búfer limitado en memoria, sin monitorización por altavoces. Para PCM mono a 16 kHz y 16 bits, 15 segundos ocupan 480 000 bytes. Procesar fuera del hilo de interfaz y vincular cada resultado al intento activo. Ignorar resultados tardíos. Cerrar el dispositivo incluso ante errores y vaciar los búferes y propuestas temporales al terminar o cancelar. Sin archivos de audio, transcripciones en registros, telemetría, servicios remotos ni descargas automáticas. No añadir claves a los perfiles.

## Criterios de aceptación

- Con la red desactivada, completar una ronda por teclado sin permiso ni acceso al micrófono y otra por voz con modelo instalado.
- Simular permiso revocado, dispositivo desconectado, silencio y tiempo agotado. Comprobar que se libera el micrófono y se conserva el texto previo.
- Cancelar durante captura y procesamiento, cambiar de perfil y verificar que no llega texto al siguiente aprendiz.
- Probar «double l», «l, l» y «zed». Corregir manualmente una letra y confirmar que solo se puntúa una vez.
- Revisar registros, archivos y tráfico al cerrar. No debe quedar audio ni texto reconocido persistente.

## Primer experimento técnico propuesto

En Godot 4.4, conectar AudioStreamMicrophone a un bus dedicado con [AudioEffectCapture](https://docs.godotengine.org/en/4.4/classes/class_audioeffectcapture.html). Leer frames regularmente, comprobar desbordamientos y convertir de estéreo flotante a mono con remuestreo desde la frecuencia real. El límite de 480 kB corresponde solo al PCM final. Detener el reproductor y liberar el dispositivo al salir de captura.

Comparar [Vosk pequeño en inglés](https://alphacephei.com/vosk/models) con vocabulario de letras y [whisper.cpp](https://github.com/ggml-org/whisper.cpp) en CPU. El modelo pequeño estadounidense requiere comprobar «zed» y acentos británicos. Medir errores por letra, cadenas exactas, rechazos y latencia tras soltar el botón en el mismo equipo. Incluir secuencias inventadas para detectar autocorrecciones. Si hay dudas, volver al teclado sin penalización. Esta propuesta aún no activa el micrófono.
