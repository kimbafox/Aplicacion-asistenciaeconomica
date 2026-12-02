# Finanzas IA

Aplicación Flutter para registrar ingresos y gastos en bolivianos, consultar análisis y establecer presupuestos por categoría. Los movimientos y límites se guardan localmente con SQLite; los límites se aplican cada mes. El saldo mostrado corresponde a ingresos menos gastos del mes actual.

## Ejecutar

Ejecuta `flutter pub get` y luego `flutter run` en Android o iOS. Para web, ejecuta `flutter run -d chrome --web-port 8080`. SQLite web almacena los datos en IndexedDB, separados por navegador y puerto; borrar los datos del navegador también elimina los registros. Los archivos `web/sqlite3.wasm` y `web/sqflite_sw.js` son necesarios para web y pueden regenerarse con `dart run sqflite_common_ffi_web:setup` tras actualizar sus dependencias. Los recursos de la pantalla de bienvenida están en `assets/`.

Los períodos de análisis y recomendaciones corresponden a la semana actual (de lunes a domingo) o al mes calendario actual. La recomendación se basa en la categoría con mayor gasto del período. No hay un modelo de predicción conectado: la aplicación muestra «Predicción no disponible» en lugar de generar una estimación.

Para comprobar el proyecto, ejecuta `flutter analyze` y `flutter test`.
