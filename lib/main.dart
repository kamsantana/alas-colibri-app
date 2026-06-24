import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // Requerido para enlazar Firebase
import 'package:cloud_functions/cloud_functions.dart'; // Requerido para llamar a index.js

void main() async {
  // Inicialización crítica de servicios antes de lanzar la interfaz gráfica
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // CORRECCIÓN CLAVE: Pasamos FirebaseOptions por defecto para que Chrome no rompa
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "local-emu-key-alas-colibri",
        authDomain: "alas-colibri-app.firebaseapp.com",
        projectId: "alas-colibri-app",
        storageBucket: "alas-colibri-app.appspot.com",
        messagingSenderId: "123456789",
        appId: "1:123456789:web:abcdefg123456",
      ),
    );

    // Como seleccionaste la opción 2 (Chrome), forzamos la comunicación a localhost
    FirebaseFunctions.instance.useFunctionsEmulator('localhost', 5001);
    print("✓ Firebase conectado con éxito al Emulador Local Web");
  } catch (e) {
    print("Nota sobre la inicialización de Firebase: $e");
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fundación Alas de Colibrí',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const FormularioSeguroPage(),
    );
  }
}

class FormularioSeguroPage extends StatefulWidget {
  const FormularioSeguroPage({super.key});

  @override
  State<FormularioSeguroPage> createState() => _FormularioSeguroPageState();
}

class _FormularioSeguroPageState extends State<FormularioSeguroPage> {
  final _formKey = GlobalKey<FormState>();

  String _rolActual = 'operador';

  // Inicializamos controladores de texto independientes
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _cedulaController = TextEditingController();
  final TextEditingController _codigoCasoController = TextEditingController();

  @override
  void dispose() {
    // Limpieza de controladores para optimizar memoria
    _nombreController.dispose();
    _cedulaController.dispose();
    _codigoCasoController.dispose();
    super.dispose();
  }

  // ENVÍO REAL AL BACKEND SEGURO LOCAL
  Future<void> _procesarEnvio() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Mostramos un indicador de carga para que la UI se vea profesional
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Procesando datos en el servidor seguro...'),
            duration: Duration(seconds: 1),
          ),
        );

        // LLAMADA AL BACKEND: Extraemos directamente el texto dinámico de los controladores (.text)
        final resultado = await FirebaseFunctions.instance
            .httpsCallable('registrarCasoSeguro')
            .call({
              'nombre': _nombreController.text,
              'cedula': _cedulaController.text,
              'codigo_caso': _codigoCasoController.text,
              'rol':
                  _rolActual, // Pasamos el rol para la auditoría y blindaje del backend
            });

        // RESPUESTA EXITOSA DEL SERVIDOR:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text('✓ Servidor: ${resultado.data['message']}'),
          ),
        );

        // Limpiamos los controladores y el formulario
        _nombreController.clear();
        _cedulaController.clear();
        _codigoCasoController.clear();
        _formKey.currentState!.reset();
      } catch (error) {
        // CAPTURA DE INTENTOS DE INYECCIÓN O FALLOS:
        _mostrarAlertaError('El servidor backend rechazó la petición:\n$error');
      }
    }
  }

  // ACCIÓN ELIMINAR CONECTADA (Simulada o para desarrollo)
  void _eliminarCasoSimulado() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Colors.red,
        content: Text(
          '⚠ Petición enviada: Registro eliminado por el Administrador.',
        ),
      ),
    );
  }

  void _mostrarAlertaError(String mensaje) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Error de Seguridad / Servidor'),
            content: Text(mensaje),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Entendido'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        title: const Text('Registro de Casos - Alas de Colibrí'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Theme.of(context).colorScheme.surfaceVariant,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    const Text(
                      'Simulador de Control de Accesos (Prueba de Roles)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ChoiceChip(
                          label: const Text('Rol: Operador'),
                          selected: _rolActual == 'operador',
                          onSelected:
                              (val) => setState(() => _rolActual = 'operador'),
                        ),
                        const SizedBox(width: 15),
                        ChoiceChip(
                          label: const Text('Rol: Administrador'),
                          selected: _rolActual == 'administrador',
                          onSelected:
                              (val) =>
                                  setState(() => _rolActual = 'administrador'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nombreController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre Completo de la Usuaria',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Por favor, introduce el nombre completo.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _cedulaController,
                    decoration: const InputDecoration(
                      labelText: 'Cédula de Identidad (10 dígitos)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.badge),
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    validator: (value) {
                      if (value == null || value.length != 10) {
                        return 'La cédula ecuatoriana debe tener exactamente 10 dígitos.';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Por favor, ingresa un formato numérico válido.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _codigoCasoController,
                    decoration: const InputDecoration(
                      labelText: 'Código de Caso (Ej: ACF-2026)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.folder_shared),
                    ),
                    validator: (value) {
                      if (value == null || !value.contains('-')) {
                        return 'Usa el formato requerido separando por guion.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton.icon(
                    onPressed: _procesarEnvio,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text(
                      'Validar y Enviar Registro',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                  if (_rolActual == 'administrador') ...[
                    const Divider(height: 30),
                    OutlinedButton.icon(
                      onPressed: _eliminarCasoSimulado,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: Colors.red),
                        foregroundColor: Colors.red,
                      ),
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('Eliminar Caso de la Base de Datos'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
