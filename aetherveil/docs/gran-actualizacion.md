# La gran actualización: Ruinas del Eclipse y Pantanos de Éter Negro

Estado: **propuesta dibujada, sin aprobar y fuera del juego**. Dibujos en `tools/bocetos/` (`ekkarion`, `eclipse_y_pantano`).

Regla de las dos zonas: nada se recicla. Suelo, objetos, botín, enemigos, acertijos, sonido y jefe son propios, y todos cuentan la misma idea.
El acertijo enseña la regla; el jefe la examina.

| | Ruinas del Eclipse | Pantanos de Éter Negro |
| --- | --- | --- |
| Idea | El sol se paró: la luz y la sombra son cosas que se tocan | El agua recuerda lo que arriba ya no está |
| No soltar | Parar el día para que no acabe | Cargar con los muertos para que no se pierdan (culpa) |
| Se ve | Hierba vino, mármol, girasoles ciegos, sombras larguísimas | Agua negra que refleja, árboles ahogados, nombres colgados |
| Solo aquí | El eclipse, que se ve en el estanque | El reflejo, que enseña lo que falta |
| Enemigos | Can de Penumbra, Centinela del Gnomon, Farolero sin Alba, Astrónomo Ciego | Por dibujar; dos guardianes de élite escoltan al jefe |
| Jefe | Ekkarion, el sol que no quiso ponerse | Naerun, el que carga con todos |

Quiénes eran: el Can guardaba una puerta; el Centinela daba la hora; el Farolero encendía la calle; el Astrónomo miró el eclipse y no apartó la vista.

## El camino hasta Ekkarion
Hoy: de 5 a 7 tramos y dos monolitos. Aquí: **13 tramos y tres horas que encender**, casi el doble de recorrido (1,8 veces) que el Desierto de Cristal. Dibujado entero en
`recorrido.py`. Largo no es andar más: cada tramo pide algo distinto y ninguno se repite.

1. **Camino de Girasoles:** un respiro. 2. **Calle de la Última Hora:** emboscada. 3. **Plaza del Gnomon:** la sombra del reloj abre los barrios, en el orden que se quiera.
- **Oeste:** 4. Mercado sin Voces, faroleros en grupo. 5. Callejón Apagado, a oscuras con la jauría. 6. La Última Cena, oleadas: **primera hora**.
- **Este:** 7. Jardín de Sombras, las estatuas se empujan. 8. El Vacío, puente de sombras. 9. Observatorio, jefe menor: **segunda hora**.
- **Centro**, cerrado hasta tener las dos: 10. Escalinata del Ocaso, la luz quema y hay que correr de columna en columna. 11. Estanque del Eclipse, acertijo final:
  **tercera hora**. 12. Puente Partido, cruzar mientras atacan. 13. Antesala, los dos guardianes.

Reglas del camino:
- Sin atajos: la puerta tiene seis luces y cada hora enciende dos. Se ve de lejos cuánto falta, sin menú.
- Entre 15 y 20 minutos la primera vez (objetivo, por medir jugando). Para el celular hacen falta **descansos**: farol en la Plaza, en la Escalinata y en la Antesala.
  Quien cae vuelve al último encendido, y quien sale sigue desde ahí. Guardar a mitad de una incursión es nuevo: hoy no existe.
- Contra el jefe se reintenta desde la Antesala, con los guardianes ya vencidos.
- El premio crece por el camino: cofre en cada barrio y uno escondido que solo abre la sombra.
- Rendimiento: el mapa se carga por partes y solo viven los enemigos del tramo.
- Los Pantanos de Éter Negro siguen la misma medida: 13 tramos o más, con otra forma (un laberinto de orillas que cambia al bajar el agua).

## Acertijos
Hoy las pruebas de monolito son pelear, seguir una luz, perseguir o recoger. Estos se resuelven mirando y moviéndose: sin menús, sin texto y con el botón
de usar. Menos de un minuto cada uno, sin castigo por fallar, y se pueden hacer a solas.

1. **La sombra es la llave.** Se empuja el reloj de sol; la casa que toca la sombra se abre. Hay premio, atajo o pelea según la puerta.
2. **Puente de sombras.** Las sombras se pisan: unos se colocan y otro cruza. A solas, se empujan estatuas.
3. **El camino del reflejo.** El puente solo se ve en el agua. Hay que andar mirando el reflejo. Caerse moja y devuelve a la orilla.
4. **La campana.** Al golpearla el agua se aparta unos segundos: uno toca y los demás corren. A solas, el hueco dura más.

Red: el servidor guarda un solo estado por acertijo (ángulo, piezas puestas, segundos de campana) y quien llega tarde lo recibe entero.

## Dificultad de estos jefes
Son el final del juego: más duros que el Oráculo de Cristal, que pasa a ser la puerta de entrada. Difíciles porque exigen más, no porque tarden el doble ni
porque peguen sin avisar. Punto de partida, para ajustar con `revisar-balance` y con gente jugando:

| | Jefes de ahora | Ekkarion | Naerun |
| --- | --- | --- | --- |
| Fases | 2 | 3 | 3 |
| Ataques distintos | 5 a 7 | 9 | 10 |
| Vida, sobre la del Oráculo | – | +35 % | +50 % |
| Daño, sobre el del Oráculo | – | +25 % | +35 % |
| Respiro tras cada ataque | el normal | −15 % | −20 % |
| Objetivo: intentos hasta la primera victoria | – | 6 a 10 | 8 a 12 |

- **Se mantiene siempre:** el aviso mínimo de `BossRules.WINDUP_LEAST`, un hueco tras cada cadena y que ningún golpe mate con la vida llena en Normal.
- **Ekkarion:** el sol negro atrae hacia él; las sombras de las columnas son el único refugio de su gran ataque y se van rompiendo. En la segunda fase sale de las
  llamas y las sierpes atacan desde los lados. Tercera: se apaga todo menos la corona, y solo se le hiere dentro de su luz.
- **Naerun:** empieza de rodillas. Su reflejo avisa de golpes que arriba no se ven; la campana aparta el agua y corta su gran ataque. En la segunda fase vuela y
  suelta los nombres. Tercera: se rodea de ellos y hay que devolverlos a sus árboles para poder herirlo.
- **Para no frustrar:** se reintenta en la puerta del jefe, sin repetir el mapa. Morir enseña qué ataque fue.

## Autocrítica y lo que falta
- El cuerpo de Ekkarion aún recuerda a Vulcanor; tiene que moverse distinto (flotar, no pisar).
- De los Pantanos faltan enemigos, mapa completo y botín.
- Falta animar del todo a los cuatro enemigos y a los dos jefes, voces, música, los cuatro recuerdos de cada zona y la charla de la plaza.
