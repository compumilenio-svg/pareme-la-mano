// Los casos de Lana, la oveja detective.
import 'model.dart';

final List<CaseData> detectiveCases = [_collar(), _casaTenebrosa(), _museo(), _expreso()];

// ---------------------------------------------------------------------
// Caso 1 (fácil): el collar de la Mansión Lanosa
// ---------------------------------------------------------------------
CaseData _collar() => CaseData(
      id: 'collar',
      title: 'El collar de la Mansión Lanosa',
      emoji: '💎',
      level: 1,
      par: 9,
      intro:
          'Es el cumpleaños de Lady Merina y la mansión está llena de invitados. Entre las 9:00 y las 9:20 de la noche, el famoso Collar de Perlas Lunares desapareció de la caja fuerte del estudio.\n\nLana, la oveja detective, llega con su lupa y su bufanda de lana. Hay cuatro sospechosos. Descubre quién fue, cómo lo hizo y por qué.',
      clues: [
        Clue('caja', '🔐', 'Caja sin forzar',
            'La caja fuerte no tiene golpes ni rayones: se abrió con la combinación correcta.'),
        Clue('ventana', '🪟', 'Ventana cerrada',
            'La ventana del estudio tiene el seguro puesto por dentro. Nadie entró por ahí.'),
        Clue('huella', '👞', 'Huella de charol',
            'Junto a la caja hay una huella de zapato de charol con barro del jardín.'),
        Clue('combi', '🔢', 'Quién sabe la combinación',
            'Solo conocen la combinación Lady Merina, el mayordomo Bernardo y el sobrino Álvaro.'),
        Clue('zapatos', '🥿', 'Zapatos de Álvaro',
            'Álvaro lleva zapatos de charol y tienen barro en la suela.'),
        Clue('deuda', '📩', 'Carta de cobro',
            'Carta del Casino Luna: «Debe 5.000 monedas antes del lunes». Está a nombre de Álvaro.'),
        Clue('boleto', '🧾', 'Boleto de empeño',
            'Boleto de una casa de empeños con fecha de hoy. Álvaro buscaba dinero rápido.'),
        Clue('barro', '🟤', 'Barro en la puerta',
            'Hay un charco de barro en la puerta del jardín: quien pase se llena los zapatos.'),
        Clue('prestamo', '💸', 'Pide dinero',
            'Rosita cuenta que Álvaro pidió dinero prestado a todos en la casa.'),
        Clue('alibi_bernardo', '🔪', 'Bernardo en la cocina',
            'Bernardo estuvo en la cocina cortando 40 porciones de pastel hasta las 9:20, con el ayudante.'),
        Clue('alibi_rosita', '📸', 'Fotos del pastel',
            'Dos fotos (9:05 y 9:20) muestran a Rosita con el pastel entre los invitados, sin salir del salón.'),
        Clue('alibi_teodoro', '🎆', 'Fuegos artificiales',
            'Todos vieron a Teodoro encender los fuegos artificiales en el jardín entre las 9:00 y las 9:20.'),
      ],
      locs: [
        Loc('salon', '🎉', 'Salón de fiestas', 'Globos, música y un pastel enorme.', [
          Find('alibi_rosita',
              'En la pared hay fotos de la fiesta. En la de las 9:05 y en la de las 9:20 aparece Rosita sirviendo pastel entre los invitados.'),
          Find('alibi_teodoro',
              'Por el ventanal se ve el jardín: los invitados cuentan que Teodoro encendió los fuegos artificiales justo a las 9:00.'),
        ]),
        Loc('estudio', '📚', 'Estudio de Lady Merina', 'Libros, una caja fuerte abierta y un escritorio grande.', [
          Find('caja', 'Lana examina la caja fuerte con la lupa: no hay golpes ni marcas. Quien la abrió conocía la combinación.'),
          Find('ventana', 'La ventana está cerrada con seguro por dentro. Por ahí no entró nadie.'),
          Find('huella', 'Con la lupa, bajo el escritorio, hay una huella de zapato de charol con barro.', needs: 'caja'),
        ]),
        Loc('cocina', '🍳', 'Cocina', 'Huele a canela. Hay bandejas por todas partes.', [
          Find('alibi_bernardo',
              'El ayudante de cocina confirma que Bernardo estuvo cortando 40 porciones de pastel hasta las 9:20.'),
        ]),
        Loc('jardin', '🌳', 'Jardín', 'Rosales, un cobertizo y la puerta que da a la calle.', [
          Find('barro', 'Junto a la puerta del jardín hay un charco de barro fresco. Alguien lo pisó hace poco.'),
        ]),
        Loc('cuarto', '🛏️', 'Cuarto de Álvaro', 'Pinturas, caballetes y un armario cerrado.', [
          Find('deuda', 'Debajo de un cuadro hay una carta del Casino Luna: ¡una deuda de 5.000 monedas!'),
          Find('boleto', 'Dentro del armario encuentras un boleto de empeño con la fecha de hoy.', needs: 'deuda'),
        ],
            needs: 'zapatos',
            lockedMsg: 'La puerta del cuarto está con llave. Necesitas una buena razón para sospechar de su dueño.'),
      ],
      suspects: [
        Suspect('bernardo', '🤵', 'Bernardo', 'Mayordomo',
            'Serio y puntual. Lleva 20 años sirviendo a Lady Merina.', [
          Topic('¿Dónde estaba a las 9:00?', 'Cortando pastel en la cocina. Pregúntele a mi ayudante, señorita Lana.'),
          Topic('¿Quién conoce la combinación de la caja?',
              'Solo Lady Merina, mi humilde persona y el joven Álvaro. Nadie más, se lo aseguro.',
              aLocked: '¿Combinación? ¿De qué caja me habla? Primero cuénteme qué pasó con la caja.',
              needs: 'caja',
              gives: 'combi'),
        ]),
        Suspect('rosita', '👩‍🍳', 'Rosita', 'Cocinera',
            'Alegre y chismosa. Hizo el pastel de tres pisos.', [
          Topic('¿Qué hiciste durante la fiesta?', 'Hice el pastel y lo saqué a las 9:05. ¡Hasta me tomaron fotos!'),
          Topic('¿Has visto a alguien nervioso?',
              'El joven Álvaro anda raro desde hace días: pidió dinero prestado hasta a la lavandera.',
              gives: 'prestamo'),
        ]),
        Suspect('alvaro', '🎨', 'Álvaro', 'Sobrino de Lady Merina',
            'Pintor soñador. Siempre anda con prisa y con zapatos elegantes.', [
          Topic('¿Dónde estabas a las 9:00?', 'Pintando en mi cuarto, solo. ¿Nadie me vio? Pues así fue.'),
          Topic('¿Qué zapatos llevas puestos?',
              'Estos zapatos de charol, ¿te gustan? Bueno… tienen un poco de barro. ¿Y qué?',
              aLocked: 'Mis zapatos son asunto mío, Lana.',
              needs: 'huella',
              gives: 'zapatos'),
        ]),
        Suspect('teodoro', '🧑‍🌾', 'Teodoro', 'Jardinero',
            'Callado y de manos grandes. Ama sus rosales.', [
          Topic('¿Qué hacías a las 9:00?', 'Preparando los fuegos artificiales en el jardín. ¡Salieron preciosos!'),
          Topic('¿Qué botas usas?', 'Estas botas de goma. Con ellas no entro a la casa, la señora se enoja.'),
        ]),
      ],
      culprit: 'alvaro',
      how: 'combinacion',
      why: 'deuda',
      hows: [
        Opt('combinacion', '🔢', 'Abrió la caja con la combinación'),
        Opt('ganzua', '🗝️', 'Forzó la caja con una ganzúa'),
        Opt('ventana', '🪟', 'Entró por la ventana'),
        Opt('llave', '🔑', 'Usó una llave robada'),
      ],
      whys: [
        Opt('deuda', '💰', 'Para pagar una deuda'),
        Opt('venganza', '😠', 'Por venganza contra Lady Merina'),
        Opt('broma', '🤡', 'Era una broma'),
        Opt('regalo', '🎁', 'Quería regalarlo a alguien'),
      ],
      proofCulprit: ['huella', 'zapatos'],
      proofHow: ['caja', 'combi', 'ventana'],
      proofWhy: ['deuda'],
      alibis: {
        'bernardo': 'alibi_bernardo',
        'rosita': 'alibi_rosita',
        'teodoro': 'alibi_teodoro',
      },
      solution:
          'Álvaro debía 5.000 monedas al casino. Como conocía la combinación, abrió la caja sin forzarla y se llevó el collar. Pero sus zapatos de charol dejaron una huella con barro del jardín. ¡Lana, la oveja detective, lo descubrió!',
    );

// ---------------------------------------------------------------------
// Caso 2 (medio): la Casa Tenebrosa de la Colina
// ---------------------------------------------------------------------
CaseData _casaTenebrosa() => CaseData(
      id: 'tenebrosa',
      title: 'La Casa Tenebrosa de la Colina',
      emoji: '🏚️',
      level: 2,
      par: 11,
      howLabel: '¿Cómo asustaba a todos?',
      whyLabel: '¿Por qué lo hacía?',
      intro:
          'En la vieja casa de la colina, cada noche se oyen cadenas y lamentos. Los vecinos juran que es un fantasma… pero Lana, la oveja detective, no cree en fantasmas.\n\nHay cuatro personas en la casa esta noche. ¿Quién está asustando a todos, cómo lo hace y por qué?',
      clues: [
        Clue('cadenas', '⛓️', 'Cadenas repetidas',
            'El sonido de las «cadenas» es siempre exactamente igual: parece una grabación.'),
        Clue('parlante', '🔊', 'Parlante escondido',
            'Detrás del retrato del vestíbulo hay un parlante pequeño con un cable muy fino.'),
        Clue('cable', '🧵', 'El cable baja',
            'El cable del parlante baja por la pared y se mete detrás del librero de la biblioteca.'),
        Clue('grabadora', '📼', 'Grabadora y pilas',
            'Tras el librero hay un pasadizo con una grabadora y pilas nuevas. ¡Un fantasma de verdad no usa pilas!'),
        Clue('polvo', '✨', 'Polvo luminoso',
            'El picaporte del librero brilla en la oscuridad: alguien lo tocó con un polvo luminoso.'),
        Clue('guantes', '🧤', 'Guantes brillantes',
            'Los guantes del Profesor Búho brillan con el mismo polvo luminoso del picaporte.'),
        Clue('contrato', '📺', 'Contrato de TV',
            'Contrato con «Cazafantasmas TV»: un gran premio y fama si el Profesor prueba que la casa está embrujada.'),
        Clue('sabana', '🛏️', 'Sábana limpia',
            'La sábana «de fantasma» del ático está cubierta de telarañas: nadie la ha usado en años.'),
        Clue('galletas', '🍪', 'Noche de galletas',
            'Nico y la Sra. Cuervo estuvieron horneando galletas juntos toda la noche, con harina por todos lados.'),
        Clue('tejado', '🏠', 'Silvestre en el tejado',
            'Los vecinos vieron a Silvestre arreglando el tejado de 11 a 12:30, justo mientras sonaban las cadenas.'),
      ],
      locs: [
        Loc('vestibulo', '🚪', 'Vestíbulo', 'Un retrato enorme y una escalera que cruje.', [
          Find('cadenas', 'Lana escucha con atención: el ruido de cadenas se repite idéntico cada minuto. ¡Qué raro!'),
          Find('parlante', 'Detrás del retrato, un parlantito con un cable finísimo.', needs: 'cadenas'),
        ]),
        Loc('biblioteca', '📚', 'Biblioteca', 'Miles de libros polvorientos y un librero enorme.', [
          Find('polvo', 'El picaporte del librero brilla en la oscuridad. ¡Hay polvo luminoso!'),
          Find('cable', 'El cable baja por la pared y desaparece detrás del librero.', needs: 'parlante'),
          Find('grabadora', 'Empujas el librero: ¡un pasadizo secreto! Dentro hay una grabadora con pilas nuevas.', needs: 'cable'),
        ]),
        Loc('atico', '🕸️', 'Ático', 'Baúles, telarañas y una sábana blanca colgada.', [
          Find('sabana', 'La sábana está llena de telarañas gruesas. Nadie se disfrazó con ella.'),
        ]),
        Loc('jardin', '🪦', 'Jardín y tejado', 'Lápidas viejas y un tejado en reparación.', [
          Find('tejado', 'Una vecina cuenta que vio a Silvestre en el tejado toda la noche, martillando.'),
        ]),
        Loc('sotano', '🕯️', 'Sótano', 'Frío y oscuro. Una puerta con candado.', [
          Find('contrato', 'En una caja del sótano hay un contrato de «Cazafantasmas TV» firmado por el Profesor Búho.'),
        ],
            needs: 'grabadora',
            lockedMsg: 'La puerta del sótano tiene un candado. La llave debe estar escondida en algún pasadizo.'),
      ],
      suspects: [
        Suspect('buho', '🦉', 'Profesor Búho', 'Cazafantasmas',
            'Elegante y misterioso. Dice estudiar fantasmas «científicamente».', [
          Topic('¿Qué opina del fantasma?', '¡Es real! Y yo lo demostraré ante las cámaras de televisión. Será histórico.'),
          Topic('¿Me deja ver sus guantes?', 'Sí, claro… ay, mira cómo brillan. Es… pintura. ¡Sí, pintura!',
              aLocked: '¿Mis guantes? No son de su incumbencia, señorita oveja.',
              needs: 'polvo',
              gives: 'guantes'),
        ]),
        Suspect('cuervo', '👵', 'Sra. Cuervo', 'Ama de llaves',
            'Cascarrabias pero amable. Conoce cada rincón de la casa.', [
          Topic('¿Dónde estaba anoche a las 12?', 'En la cocina, con el pequeño Nico. Hicimos galletas hasta la 1.'),
          Topic('¿Quién vive en la casa?', 'El Profesor, Silvestre, yo… y Nico viene de visita. Nadie más.'),
        ]),
        Suspect('nico', '👦', 'Nico', 'Niño del vecindario',
            'Curioso y travieso. Siempre anda con migas de galleta.', [
          Topic('¿Qué hiciste anoche a las 12?', 'Galletas con la Sra. Cuervo. ¡Mira cuánta harina tengo en el pelo!',
              gives: 'galletas'),
          Topic('¿Le tienes miedo al fantasma?', 'Un poquito. Pero el Profesor dice que no pasa nada.'),
        ]),
        Suspect('silvestre', '🧑‍🔧', 'Silvestre', 'Cuidador',
            'Grandote y gruñón. Arregla todo en la casa.', [
          Topic('¿Qué hacía anoche?', 'Reparando el tejado. Hay goteras. Pregunte a los vecinos.'),
          Topic('¿Conoce algún pasadizo en la casa?', 'Yo solo conozco el tejado y las tuberías. De pasadizos, nada.'),
        ]),
      ],
      culprit: 'buho',
      how: 'parlante',
      why: 'fama',
      hows: [
        Opt('parlante', '🔊', 'Un parlante con una grabación escondida'),
        Opt('fantasma', '👻', 'Un fantasma de verdad'),
        Opt('sabana', '🛏️', 'Alguien disfrazado con una sábana'),
        Opt('humo', '🌫️', 'Una máquina de humo'),
      ],
      whys: [
        Opt('fama', '📺', 'Quería hacerse famoso en la tele'),
        Opt('comprar', '🏠', 'Quería comprar la casa barata'),
        Opt('diversion', '🤭', 'Le divertía asustar a la gente'),
        Opt('venganza', '😠', 'Se vengaba de alguien'),
      ],
      proofCulprit: ['polvo', 'guantes'],
      proofHow: ['parlante', 'grabadora', 'sabana'],
      proofWhy: ['contrato'],
      alibis: {
        'cuervo': 'galletas',
        'nico': 'galletas',
        'silvestre': 'tejado',
      },
      solution:
          'El Profesor Búho escondió un parlante con una grabadora para «crear» un fantasma y salir famoso en «Cazafantasmas TV». Su polvo luminoso lo delató. ¡Caso resuelto, sin fantasmas!',
    );

// ---------------------------------------------------------------------
// Caso 3 (medio): la corona del Museo de Cera
// ---------------------------------------------------------------------
CaseData _museo() => CaseData(
      id: 'museo',
      title: 'La corona del Museo de Cera',
      emoji: '👑',
      level: 2,
      par: 10,
      intro:
          'Esta mañana, la Corona Dorada de la Reina de Cera ya no estaba en su vitrina. Las alarmas no sonaron y las puertas estaban cerradas.\n\nLana, la oveja detective, recorre el museo entre estatuas que parecen mirarla. Cuatro personas tenían acceso. ¿Quién se llevó la corona?',
      clues: [
        Clue('vitrina', '🔍', 'Vitrina intacta',
            'El vidrio de la vitrina no está roto ni tiene marcas: la abrieron con la llave.'),
        Clue('liviana', '🪶', 'Corona liviana',
            'La corona que quedó en la vitrina pesa muy poco y deja dorado en los dedos: es una copia de plástico.'),
        Clue('alarma', '🚨', 'Alarma apagada',
            'La alarma se apagó a las 11:40 de la noche con un código de usuario válido.'),
        Clue('codigo', '🔢', 'Quién sabe el código',
            'Solo los guardias y los restauradores conocen el código de la alarma.'),
        Clue('salida', '🚪', 'Última en salir',
            'El registro de la puerta de servicio muestra que Camila salió última a las 11:55, con una bolsa grande.'),
        Clue('pintura', '🎨', 'Pintura dorada',
            'En el taller hay frascos de pintura dorada, plástico y un molde igual a la corona.'),
        Clue('mensaje', '📱', 'Mensaje al coleccionista',
            'En un papel del taller: «Tengo la verdadera corona. ¿Cuánto paga por ella?». Está firmado por Camila.'),
        Clue('camaras', '📹', 'Cámaras de Gonzalo',
            'Las cámaras muestran al guardia Gonzalo haciendo su ronda en el pasillo norte toda la noche.'),
        Clue('tarjeta', '🪪', 'Tarjeta de Ignacio',
            'La tarjeta de Ignacio marcó su salida a las 6 pm y no volvió a entrar.'),
        Clue('visita', '🎟️', 'Visita del Sr. Vidal',
            'El Sr. Vidal visitó el museo a las 5 pm y se fue con los demás visitantes.'),
      ],
      locs: [
        Loc('reina', '👑', 'Sala de la Reina', 'Estatuas de cera y una vitrina vacía.', [
          Find('vitrina', 'Lana revisa el vidrio con la lupa: sin marcas. La vitrina se abrió con su llave.'),
          Find('liviana', 'En la vitrina hay una corona… pero pesa como una pluma y te mancha los dedos de dorado. ¡Es falsa!',
              needs: 'vitrina'),
        ]),
        Loc('seguridad', '📹', 'Sala de seguridad', 'Pantallas, cables y un registro de alarma.', [
          Find('alarma', 'El registro dice que la alarma fue apagada a las 11:40 con un código válido.'),
          Find('camaras', 'Las cámaras del pasillo norte muestran a Gonzalo haciendo su ronda toda la noche.'),
        ]),
        Loc('entrada', '🎟️', 'Entrada y registro', 'Un mostrador y un libro de visitas.', [
          Find('visita', 'El libro de visitas muestra que el Sr. Vidal vino a las 5 pm y se fue con los demás visitantes.'),
          Find('tarjeta', 'El lector de tarjetas muestra que Ignacio salió a las 6 pm y no regresó.'),
          Find('salida', 'La puerta de servicio registró a Camila saliendo a las 11:55, con una bolsa grande.', needs: 'alarma'),
        ]),
        Loc('taller', '🎨', 'Taller de restauración', 'Pinceles, moldes y olor a pintura.', [
          Find('pintura', 'Hay frascos de pintura dorada, plástico y un molde con la forma de la corona.'),
          Find('mensaje', 'Entre los papeles hay una nota: «Tengo la verdadera corona…» firmada por Camila.', needs: 'pintura'),
        ],
            needs: 'liviana',
            lockedMsg: 'El taller está cerrado con llave. Antes debes saber qué le pasó a la corona.'),
      ],
      suspects: [
        Suspect('camila', '👩‍🎨', 'Camila', 'Restauradora',
            'Talentosa y reservada. Repara las estatuas desde hace años.', [
          Topic('¿Qué hiciste anoche?', 'Restauré la capa de la Reina hasta tarde. Luego me fui a casa.'),
          Topic('¿Por qué saliste con una bolsa grande?', 'Eran mis herramientas de trabajo. ¿Algún problema?',
              aLocked: '¿Mi bolsa? Todos llevamos cosas. No sé de qué habla.',
              needs: 'salida'),
        ]),
        Suspect('ignacio', '🧑‍🏫', 'Ignacio', 'Guía del museo',
            'Habla mucho y sabe todo de la Reina de Cera.', [
          Topic('¿Quién sabe el código de la alarma?', 'Solo los guardias y los restauradores. Los guías no tenemos acceso.',
              aLocked: '¿Código? ¿Qué alarma? Pregunta cuando sepas algo de ella.',
              needs: 'alarma',
              gives: 'codigo'),
          Topic('¿A qué hora saliste ayer?', 'A las 6 de la tarde, como siempre. ¡Estaba cansadísimo!'),
        ]),
        Suspect('gonzalo', '💂', 'Gonzalo', 'Guardia nocturno',
            'Fuerte y callado. Conoce cada pasillo.', [
          Topic('¿Qué viste esta noche?', 'Todo tranquilo. Hice mi ronda y no vi a nadie.'),
          Topic('¿Dónde estabas a las 11:40?', 'En el pasillo norte, como todas las noches.'),
        ]),
        Suspect('vidal', '🧐', 'Sr. Vidal', 'Coleccionista de joyas',
            'Elegante y curioso. Siempre pregunta por las joyas.', [
          Topic('¿Por qué le interesa la corona?', 'Es una pieza histórica. La compraría, pero legalmente. ¡No soy un ladrón!'),
          Topic('¿Estuvo anoche en el museo?', 'No. Vine por la tarde y me fui con la salida de visitantes.'),
        ]),
      ],
      culprit: 'camila',
      how: 'copia',
      why: 'vender',
      hows: [
        Opt('copia', '👑', 'Cambió la corona por una copia'),
        Opt('rompio', '🔨', 'Rompió la vitrina'),
        Opt('techo', '🧗', 'Entró por el techo'),
        Opt('tunel', '⛏️', 'Cavó un túnel'),
      ],
      whys: [
        Opt('vender', '💰', 'Venderla a un coleccionista'),
        Opt('estudiar', '🔬', 'Quería estudiarla'),
        Opt('enojo', '😠', 'Estaba enojada con el museo'),
        Opt('broma', '🤡', 'Era una broma'),
      ],
      proofCulprit: ['alarma', 'salida'],
      proofHow: ['vitrina', 'liviana'],
      proofWhy: ['mensaje'],
      alibis: {
        'ignacio': 'tarjeta',
        'gonzalo': 'camaras',
        'vidal': 'visita',
      },
      solution:
          'Camila usó su código de restauradora para apagar la alarma, hizo una copia dorada de plástico en su taller y la cambió por la corona verdadera para vendérsela a un coleccionista. Su mensaje y su salida tardía la delataron.',
    );

// ---------------------------------------------------------------------
// Caso 4 (difícil): el Expreso de Medianoche
// ---------------------------------------------------------------------
CaseData _expreso() => CaseData(
      id: 'expreso',
      title: 'Misterio en el Expreso de Medianoche',
      emoji: '🚂',
      level: 3,
      par: 14,
      intro:
          'El Expreso de Medianoche corre por la montaña bajo la luna. En el compartimento del Maestro Cordero, el famoso violinista, había un Violín Dorado… y ahora ya no está. La puerta estaba cerrada con llave por dentro.\n\nLana, la oveja detective, sube al tren. Hay cinco sospechosos y poco tiempo antes de la próxima estación.',
      clues: [
        Clue('puerta', '🚪', 'Puerta cerrada por dentro',
            'La puerta del compartimento estaba cerrada con llave por dentro, sin forzar: no entraron por ahí.'),
        Clue('ventanilla', '🪟', 'Ventanilla rayada',
            'La ventanilla tiene rasguños de un gancho y un hilo de seda roja enredado en el marco.'),
        Clue('bufanda', '🧣', 'Bufanda de Octavia',
            'La bufanda de Octavia es de seda roja y le falta un hilo en una esquina. Es el mismo hilo.'),
        Clue('maleta', '🧳', 'Maleta con gancho',
            'En la maleta de Octavia hay una cuerda larga y un gancho de metal con restos de dorado.'),
        Clue('carta', '✉️', 'Carta de celos',
            'Carta de Octavia: «Cordero me quitó mi solo en el concierto de mañana. No se lo perdonaré».'),
        Clue('alibi_fermin', '🚂', 'Fermín al volante',
            'El registro de la locomotora muestra que Fermín manejó con su ayudante sin parar hasta la medianoche.'),
        Clue('alibi_lucho', '🍽️', 'Lucho en el comedor',
            'Treinta pasajeros vieron a Lucho servir la cena sin parar hasta las 11:30.'),
        Clue('alibi_nandu', '😴', 'Sra. Ñandú dormía',
            'El vecino de compartimento oyó roncar a la Sra. Ñandú toda la noche y su cortina estaba echada.'),
        Clue('alibi_gris', '🎫', 'Boleto del Sr. Gris',
            'El boleto del Sr. Gris está sellado en la estación Norte a las 12:10: subió después del robo.'),
        Clue('estuche', '🎻', 'Estuche abierto',
            'El estuche del violín está vacío y abierto, sin ninguna señal de fuerza.'),
      ],
      locs: [
        Loc('compartimento', '🎻', 'Compartimento del Maestro', 'Un estuche abierto, cortinas de terciopelo y una ventanilla.', [
          Find('puerta', 'Lana revisa la cerradura: sin marcas. La puerta fue cerrada por dentro, nadie la forzó.'),
          Find('estuche', 'El estuche de violín está vacío y abierto, pero no tiene golpes.'),
          Find('ventanilla', 'En el marco de la ventanilla hay rasguños de un gancho y un hilo de seda roja.', needs: 'puerta'),
        ]),
        Loc('comedor', '🍽️', 'Vagón comedor', 'Mesas con mantel blanco y copas brillantes.', [
          Find('alibi_lucho', 'Varios pasajeros recuerdan a Lucho sirviendo la cena sin parar hasta las 11:30.'),
        ]),
        Loc('locomotora', '🚂', 'Locomotora', 'Calor, carbón y mil palancas.', [
          Find('alibi_fermin', 'El libro de registro muestra que Fermín condujo con su ayudante sin parar hasta medianoche.'),
        ]),
        Loc('salon', '🎹', 'Salón de música', 'Un piano de cola y partituras sueltas.', [
          Find('carta', 'Bajo una partitura aparece una carta de Octavia quejándose de que Cordero le quitó su solo.',
              needs: 'bufanda'),
        ],
            needs: 'bufanda',
            lockedMsg: 'El salón está cerrado con llave por el conductor. Necesitas un motivo muy fuerte para pedirla.'),
        Loc('equipaje', '🧳', 'Vagón de equipaje', 'Maletas, baúles y olor a cuero.', [
          Find('maleta', 'Entre las maletas aparece la de Octavia: dentro hay una cuerda y un gancho con restos de dorado.'),
        ],
            needs: 'ventanilla',
            lockedMsg: 'El vagón de equipaje está cerrado. Necesitas una pista fuerte para que te dejen entrar.'),
      ],
      suspects: [
        Suspect('fermin', '🎩', 'Fermín', 'Conductor',
            'Rígido y puntual. Tiene la llave maestra del tren.', [
          Topic('¿Dónde estuvo esta noche?', 'En la locomotora, manejando. Revise el registro, señorita.'),
          Topic('¿Quién subió en la última estación?', 'Solo el Sr. Gris, en la estación Norte a las 12:10. Mire su boleto.',
              gives: 'alibi_gris'),
        ]),
        Suspect('octavia', '🎹', 'Octavia', 'Pianista',
            'Elegante y callada. Toca en el concierto del Maestro.', [
          Topic('¿Dónde estaba a las 11?', 'Practicando en el salón de música. Nadie me vio, estoy acostumbrada.'),
          Topic('¿Es suya esta bufanda roja?', 'Sí, es mía… de seda, ¿por qué? ¿Qué tiene?',
              aLocked: '¿Mi bufanda? Es solo una bufanda, Lana.',
              needs: 'ventanilla',
              gives: 'bufanda'),
        ]),
        Suspect('lucho', '🍷', 'Lucho', 'Camarero',
            'Rápido y simpático. Conoce a todos los pasajeros.', [
          Topic('¿Cómo es el Maestro Cordero?', 'Muy exigente, pero buena gente. Pide siempre té con miel.'),
          Topic('¿Quién estaba en el comedor?', 'Casi todos los pasajeros. Estuve sirviendo hasta las 11:30.'),
        ]),
        Suspect('nandu', '👵', 'Sra. Ñandú', 'Pasajera',
            'Tejiendo siempre. Cuenta chismes y no se pierde nada.', [
          Topic('¿Oyó algo raro?', 'Yo duermo como un tronco, querida. Pregunte al vecino de al lado.'),
          Topic('¿Qué hizo anoche?', 'Tejí un poco y me acosté temprano. Cerré la cortina como siempre.'),
        ]),
        Suspect('gris', '🕶️', 'Sr. Gris', 'Pasajero misterioso',
            'Siempre con sombrero y gafas oscuras. Casi no habla.', [
          Topic('¿Qué hacía anoche?', 'Viajaba. Subí tarde, en la estación Norte.'),
          Topic('¿Qué sabe de la Sra. Ñandú?', 'Que ronca como una locomotora. Se oye desde mi vagón.',
              gives: 'alibi_nandu'),
        ]),
      ],
      culprit: 'octavia',
      how: 'ventanilla',
      why: 'celos',
      howLabel: '¿Cómo sacó el violín?',
      whyLabel: '¿Por qué lo robó?',
      hows: [
        Opt('ventanilla', '🪝', 'Con una cuerda y un gancho por la ventanilla'),
        Opt('llave', '🗝️', 'Con la llave maestra del conductor'),
        Opt('puerta', '🚪', 'Forzó la puerta'),
        Opt('doble', '🧰', 'Estaba en un doble fondo del compartimento'),
      ],
      whys: [
        Opt('celos', '😤', 'Celos: quería ser la estrella'),
        Opt('dinero', '💰', 'Quería venderlo'),
        Opt('broma', '🤡', 'Era una broma'),
        Opt('coleccion', '🏺', 'Lo quería para su colección'),
      ],
      proofCulprit: ['ventanilla', 'bufanda', 'maleta'],
      proofHow: ['puerta', 'ventanilla', 'maleta'],
      proofWhy: ['carta'],
      alibis: {
        'fermin': 'alibi_fermin',
        'lucho': 'alibi_lucho',
        'nandu': 'alibi_nandu',
        'gris': 'alibi_gris',
      },
      solution:
          'Octavia, celosa porque el Maestro le quitó su solo, sacó el Violín Dorado por la ventanilla con una cuerda y un gancho. Su bufanda de seda roja dejó un hilo en el marco. ¡Lana resolvió el misterio antes de la próxima estación!',
    );
