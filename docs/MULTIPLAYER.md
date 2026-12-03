# Multijugador R01

En el menú, el anfitrión selecciona `Alojar partida`. Si existe una bitácora local, el anfitrión continúa ese mundo. Los clientes seleccionan `Unirse por dirección` e indican IP y puerto. ENet utiliza UDP 24630 por defecto, con un anfitrión y siete plazas de cliente configuradas. La prueba automatizada usa una sola conexión.

En LAN se usa la dirección privada del anfitrión. Por Internet se necesita una ruta UDP al puerto del anfitrión. Puede ser una red privada como Tailscale o una publicación de UDP mediante el router. R01 carece de autenticación de aplicación, de modo que las sesiones de prueba deben mantenerse en una red privada de confianza.

```bash
./builds/server/MdfesticalServer.x86_64 --headless -- --dedicated --port=24630
```

El servidor comprueba entradas y aplica movimiento, recolección, ancla y construcción. Los clientes envían ejes y órdenes. La semilla llega por RPC fiable. El servidor emite instantáneas ordenadas de posiciones y estado compartido. El guardado está disponible en el anfitrión interactivo. El servidor dedicado R01 solo carga una ranura existente si se coloca en su directorio de datos.
