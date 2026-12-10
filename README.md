# Apple Battery Hub 0.2.0

Widget nativo compacto SwiftUI y WidgetKit para iPhone, iPad, Mac y Apple Watch. Sin servidor propio. AirPods y estuche pendientes; no se inventan lecturas ni se usan APIs privadas.

## Widget primero
Iconos y porcentajes sin nombres visibles, con etiquetas accesibles para VoiceOver. Pequeño: hasta cuatro dispositivos en 2×2; mediano: hasta cuatro en línea; grande: hasta ocho; extra grande en iPad: hasta doce. En iOS se incluyen variantes de bloqueo circular, rectangular y en línea según disponibilidad del sistema. Los tamaños exteriores son los de WidgetKit; no se admiten dimensiones libres. La barra de menú del Mac es una alternativa compacta.
La app contenedora solo configura estilos circular, barra o minimalista, colores, fondo del sistema/claro/oscuro y tipos de dispositivos visibles. Las preferencias son locales y compartidas por los widgets de ese dispositivo; los datos de batería se sincronizan por iCloud. AirPods no muestra valores inventados. El sistema puede modificar el fondo y el color del widget según su modo de presentación.
 
## Xcode
En macOS: instala Xcode y XcodeGen (`brew install xcodegen`), ejecuta `xcodegen generate` y abre `AppleBatteryHub.xcodeproj`.
Selecciona tu equipo en Signing & Capabilities. Registra los bundle IDs y App Groups, y habilita iCloud Key-value storage con el mismo identificador en ambos targets de app. Si cambias los IDs, actualiza también los entitlements, el grupo en HubStore y BatteryWidget, y el identificador de la app compañera.
Schemes: Hub-iOS, Hub-macOS, Hub-watchOS.

## Validación
`swift test` prueba el núcleo portable. Para verificar los SDK de Apple, compila los schemes en Xcode (Mac, simulador iOS y simulador watchOS). La firma, las capacidades iCloud/App Group y las lecturas físicas requieren dispositivos reales.
El reloj entrega su estado al iPhone mediante WatchConnectivity. Los widgets usan una copia local y sus actualizaciones dependen del sistema. Los datos antiguos se marcan tras 30 minutos. La app consulta cada minuto mientras está activa; no promete tiempo real ni monitorización permanente.

## Pendientes
AirPods, historial, eliminación de dispositivos, purga explícita al cambiar de cuenta iCloud, validación SDK y física, firma y distribución. Las lecturas previamente sincronizadas pueden persistir localmente después de cerrar sesión: borra los datos de la app antes de compartir un equipo. No hay credenciales privadas incluidas.
