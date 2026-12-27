import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

const firebaseOptions = FirebaseOptions(
  apiKey: "AIzaSyAVIsUW4SHlD5GXPiZ89EMkM2ZWJVJKcrM",
  authDomain: "orion-express-5728b.firebaseapp.com",
  projectId: "orion-express-5728b",
  storageBucket: "orion-express-5728b.firebasestorage.app",
  messagingSenderId: "567953995014",
  appId: "1:567953995014:web:b5ed519a541fb5ffadda87",
);

const correoAdmin = 'alterrox700@gmail.com';

const colorFondo = Color(0xFF0B1437);
const colorNaranja = Color(0xFFFF8A00);
const colorVioleta = Color(0xFF7C4DFF);

const estiloTitulo = TextStyle(
    color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold);
const estiloError = TextStyle(color: Colors.redAccent);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  runApp(const OrionAdminApp());
}

class OrionAdminApp extends StatelessWidget {
  const OrionAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Orión Admin',
      debugShowCheckedModeBanner: false,
      home: AdminLoginScreen(),
    );
  }
}

bool _esAdmin(User? user) => user?.email == correoAdmin;

// Web: ventana emergente de Google. Android: paquete google_sign_in.
Future<User?> _iniciarSesion() async {
  if (kIsWeb) {
    final cred =
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
    return cred.user;
  }
  final googleUser = await GoogleSignIn().signIn();
  if (googleUser == null) return null;
  final auth = await googleUser.authentication;
  final credential = GoogleAuthProvider.credential(
    accessToken: auth.accessToken,
    idToken: auth.idToken,
  );
  final cred = await FirebaseAuth.instance.signInWithCredential(credential);
  return cred.user;
}

Future<void> _cerrarSesion() async {
  await FirebaseAuth.instance.signOut();
  if (!kIsWeb) await GoogleSignIn().signOut();
}

// ---------- ACCESO ----------

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  User? _user = FirebaseAuth.instance.currentUser;
  String? _error;
  bool _loading = false;

  Future<void> _signIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await _iniciarSesion();
      setState(() => _user = user);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signOut() async {
    await _cerrarSesion();
    setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_user != null && !_esAdmin(_user)) {
      return Scaffold(
        backgroundColor: colorFondo,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Esta cuenta no tiene acceso.',
                    textAlign: TextAlign.center, style: estiloTitulo),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _signOut,
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_user != null) {
      return AdminHomeScreen(onSignOut: _signOut);
    }

    return Scaffold(
      backgroundColor: colorFondo,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Orión Admin',
                  textAlign: TextAlign.center, style: estiloTitulo),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loading ? null : _signIn,
                icon: const Icon(Icons.login),
                label:
                    Text(_loading ? 'Entrando...' : 'Continuar con Google'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, textAlign: TextAlign.center, style: estiloError),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- PANEL ----------

class AdminHomeScreen extends StatelessWidget {
  final Future<void> Function() onSignOut;

  const AdminHomeScreen({super.key, required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: colorFondo,
        appBar: AppBar(
          backgroundColor: colorFondo,
          foregroundColor: Colors.white,
          title: const Text('Administración'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: onSignOut,
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: colorNaranja,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'Pendientes'),
              Tab(text: 'Activos'),
              Tab(text: 'Suspendidos'),
              Tab(text: 'Pedidos'),
              Tab(text: 'Resumen'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _NegociosLista(status: 'pending'),
            _NegociosLista(status: 'active'),
            _NegociosLista(status: 'suspended'),
            _PedidosLista(),
            _ResumenAdmin(),
          ],
        ),
      ),
    );
  }
}

class _NegociosLista extends StatelessWidget {
  final String status;

  const _NegociosLista({required this.status});

  Future<void> _cambiarEstado(String id, String nuevo) async {
    await FirebaseFirestore.instance
        .collection('businesses')
        .doc(id)
        .update({'status': nuevo});
  }

  Future<void> _registrarPago(String id) async {
    final ahora = DateTime.now();
    await FirebaseFirestore.instance
        .collection('businesses')
        .doc(id)
        .update({
      'lastPaymentDate': Timestamp.fromDate(ahora),
      'nextDueDate':
          Timestamp.fromDate(ahora.add(const Duration(days: 30))),
    });
  }

  List<Widget> _botones(String id) {
    switch (status) {
      case 'pending':
        return [
          TextButton(
            onPressed: () => _cambiarEstado(id, 'rejected'),
            child: const Text('Rechazar',
                style: TextStyle(color: Colors.redAccent)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _cambiarEstado(id, 'active'),
            child: const Text('Aprobar'),
          ),
        ];
      case 'active':
        return [
          OutlinedButton(
            onPressed: () => _registrarPago(id),
            child: const Text('Registrar pago de mensualidad'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => _cambiarEstado(id, 'suspended'),
            child: const Text('Suspender'),
          ),
        ];
      case 'suspended':
        return [
          ElevatedButton(
            onPressed: () => _cambiarEstado(id, 'active'),
            child: const Text('Reactivar'),
          ),
        ];
      default:
        return [];
    }
  }

  String _textoMensualidad(Map<String, dynamic> data) {
    final vence = data['nextDueDate'];
    if (vence is! Timestamp) return 'Sin pago registrado';
    final fecha = vence.toDate();
    final vencido = fecha.isBefore(DateTime.now());
    final dia = '${fecha.day}/${fecha.month}/${fecha.year}';
    return vencido ? 'Vencida el $dia' : 'Al corriente, vence el $dia';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('businesses')
          .where('status', isEqualTo: status)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
              child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error: ${snapshot.error}',
                textAlign: TextAlign.center, style: estiloError),
          ));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(
            child: Text('No hay negocios aquí.',
                style: TextStyle(color: Colors.white70)),
          );
        }
        return ListView(
          children: [
            for (final doc in docs)
              Card(
                color: const Color(0xFF13204A),
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doc.data()['businessName'] ?? '',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      Text(
                          '${doc.data()['category']} · ${doc.data()['phone']}',
                          style: const TextStyle(color: Colors.white70)),
                      Text(
                          'Plan: ${doc.data()['plan']} (\$${doc.data()['planPrice']} al mes)',
                          style: const TextStyle(color: colorNaranja)),
                      Text('Dirección: ${doc.data()['address']}',
                          style: const TextStyle(color: Colors.white70)),
                      if (status == 'active')
                        Text(_textoMensualidad(doc.data()),
                            style: const TextStyle(color: Colors.white)),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        children: _botones(doc.id),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PedidosLista extends StatelessWidget {
  const _PedidosLista();

  String _estado(Map<String, dynamic> pedido) {
    switch (pedido['status']) {
      case 'pending':
        return 'Pendiente de aceptar';
      case 'accepted':
        return pedido['paymentStatus'] == 'paid'
            ? 'Entregado y cobrado'
            : 'Aceptado, por cobrar';
      case 'rejected':
        return 'Rechazado';
      default:
        return pedido['status'] ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
              child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error: ${snapshot.error}',
                textAlign: TextAlign.center, style: estiloError),
          ));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(
            child: Text('Todavía no hay pedidos.',
                style: TextStyle(color: Colors.white70)),
          );
        }
        return ListView(
          children: [
            for (final doc in docs)
              Card(
                color: const Color(0xFF13204A),
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doc.data()['businessName'] ?? '',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      Text('Cliente: ${doc.data()['customerName'] ?? ''}',
                          style: const TextStyle(color: Colors.white70)),
                      Text(
                          'Entregar en: ${doc.data()['deliveryAddress'] ?? 'Sin dirección'}',
                          style: const TextStyle(color: Colors.white70)),
                      Text('Subtotal: \$${doc.data()['subtotal']} MXN',
                          style: const TextStyle(color: Colors.white70)),
                      Text(
                          'Envío: ${doc.data()['deliveryFee'] ?? '-'} · Total: ${doc.data()['total'] ?? '-'} MXN',
                          style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 4),
                      Text(_estado(doc.data()),
                          style: const TextStyle(
                              color: colorNaranja,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ResumenAdmin extends StatelessWidget {
  const _ResumenAdmin();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('businesses').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        final ahora = DateTime.now();
        final activos =
            docs.where((d) => d.data()['status'] == 'active').toList();
        final pendientes =
            docs.where((d) => d.data()['status'] == 'pending').length;
        final suspendidos =
            docs.where((d) => d.data()['status'] == 'suspended').length;

        int alCorriente = 0;
        int vencidos = 0;
        for (final d in activos) {
          final vence = d.data()['nextDueDate'];
          if (vence is Timestamp && vence.toDate().isAfter(ahora)) {
            alCorriente++;
          } else {
            vencidos++;
          }
        }

        final ingresoMensual = activos.fold<int>(
            0,
            (suma, d) =>
                suma + ((d.data()['planPrice'] as num?)?.toInt() ?? 0));

        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Negocios registrados: ${docs.length}',
                  style: estiloTitulo.copyWith(fontSize: 20)),
              const SizedBox(height: 12),
              Text('Activos: ${activos.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 8),
              Text('Al corriente: $alCorriente · Vencidos: $vencidos',
                  style: const TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 8),
              Text('Pendientes de aprobar: $pendientes',
                  style: const TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 8),
              Text('Suspendidos: $suspendidos',
                  style: const TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 16),
              Text('Ingreso mensual por planes: \$$ingresoMensual MXN',
                  style: const TextStyle(color: colorNaranja, fontSize: 18)),
            ],
          ),
        );
      },
    );
  }
}