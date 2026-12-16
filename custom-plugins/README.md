# Plugins personalizados

Poné acá los `.jar` que quieras agregar además de los de `scripts/plugins.tsv`.
El workflow los copia a `server/plugins/` en cada arranque.

Ejemplo:

```
custom-plugins/MiPlugin-1.0.jar
```

No hace falta tocar el workflow. Si el plugin necesita configuración, el
servidor la genera en `server/plugins/MiPlugin/` y el backup la guarda.
